const {createServer} = require('node:http');
const {randomBytes} = require('node:crypto');
const {execFileSync} = require('node:child_process');
const fs = require('node:fs/promises');
const path = require('node:path');

const {candidate, languages, reviewCollections} = require('../functions/isim-sehir-words');

const root = path.resolve(__dirname, '..');
const port = Number(process.env.ISIM_SEHIR_REVIEW_PORT ?? 8765);
const secret = randomBytes(24).toString('hex');
const address = `http://127.0.0.1:${port}`;
const rejectedCollection = 'reddedilen_kelimeler';

let api;
let project;
let writeQueue = Promise.resolve();
const localDictCache = new Map();

function getLocalDictionary(language) {
  if (localDictCache.has(language)) return localDictCache.get(language);
  const raw = execFileSync(
    'python',
    [path.join(__dirname, 'load_local_dictionary.py'), language],
    {encoding: 'utf8', maxBuffer: 64 * 1024 * 1024},
  );
  const parsed = JSON.parse(raw);
  const sets = {
    exact: new Set(parsed.exact ?? []),
    compact: new Set(parsed.compact ?? []),
  };
  localDictCache.set(language, sets);
  return sets;
}

function isInLocalDictionary(language, category, word) {
  const c = candidate(language, Number(category), String(word ?? ''));
  if (!c) return false;
  const dict = getLocalDictionary(language);
  const exactKey = `${c.category}:${c.word}`;
  const compactKey = `${c.category}:${c.word.replace(/\s+/gu, '')}`;
  return dict.exact.has(exactKey) || dict.compact.has(compactKey);
}

function cliModule(name) {
  const globalRoot = process.platform === 'win32'
    ? path.join(process.env.APPDATA, 'npm', 'node_modules')
    : execFileSync('npm', ['root', '-g'], {encoding: 'utf8'}).trim();
  return require(path.join(globalRoot, 'firebase-tools', 'lib', name));
}

async function connect() {
  if (api) return api;
  const config = JSON.parse(await fs.readFile(path.join(root, '.firebaserc'), 'utf8'));
  project = config.projects.default;
  const account = cliModule('auth').getProjectDefaultAccount(root);
  await cliModule('requireAuth').requireAuth({project, nonInteractive: true, ...account});
  const {Client} = cliModule('apiv2');
  api = new Client({urlPrefix: 'https://firestore.googleapis.com', apiVersion: 'v1'});
  return api;
}

function decode(value) {
  if (!value) return undefined;
  if (value.stringValue !== undefined) return value.stringValue;
  if (value.integerValue !== undefined) return Number(value.integerValue);
  if (value.doubleValue !== undefined) return Number(value.doubleValue);
  if (value.booleanValue !== undefined) return Boolean(value.booleanValue);
  if (value.timestampValue !== undefined) return value.timestampValue;
  if (value.arrayValue) return (value.arrayValue.values ?? []).map(decode);
  if (value.mapValue) return decodeFields(value.mapValue.fields);
  return undefined;
}

function decodeFields(fields = {}) {
  return Object.fromEntries(Object.entries(fields).map(([key, value]) => [key, decode(value)]));
}

function encode(value) {
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'number') return {integerValue: String(Math.trunc(value))};
  if (typeof value === 'boolean') return {booleanValue: value};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encode)}};
  return {
    mapValue: {
      fields: Object.fromEntries(Object.entries(value).map(([key, item]) => [key, encode(item)])),
    },
  };
}

const documents = () => `/projects/${project}/databases/(default)/documents`;
const catalogPath = (language) => `${documents()}/${reviewCollections.catalog}/${language}`;
const rejectedDocPath = (docId) => `${documents()}/${rejectedCollection}/${encodeURIComponent(docId)}`;

async function readCatalog(client, language) {
  try {
    return (await client.get(catalogPath(language))).body;
  } catch (error) {
    if (error.status === 404 || error.context?.response?.statusCode === 404) return null;
    throw error;
  }
}

async function readQuery(client, parent, query) {
  const response = await client.post(`${parent}:runQuery`, {structuredQuery: query});
  return response.body.flatMap(({document}) => {
    if (!document) return [];
    const docId = document.name.split('/').pop();
    return [{docId, ...decodeFields(document.fields)}];
  });
}

async function loadState(language) {
  const client = await connect();
  const [rejectedDocs, catalogDoc] = await Promise.all([
    readQuery(client, documents(), {
      from: [{collectionId: rejectedCollection}],
      where: {
        fieldFilter: {
          field: {fieldPath: 'dil'},
          op: 'EQUAL',
          value: {stringValue: language},
        },
      },
      limit: 1000,
    }),
    readCatalog(client, language),
  ]);

  const rawApproved = decodeFields(catalogDoc?.fields).entries ?? [];
  const approvedMap = new Map();
  let duplicateInProjectCount = 0;
  for (const entry of rawApproved) {
    const c = candidate(language, entry.category, entry.word);
    if (!c || approvedMap.has(c.id)) continue;
    const inProject = isInLocalDictionary(language, c.category, c.word);
    if (inProject) duplicateInProjectCount++;
    approvedMap.set(c.id, {
      id: c.id,
      category: c.category,
      word: c.word,
      count: Number(entry.count ?? 0),
      inProject,
    });
  }

  const pending = [];
  const rejected = [];

  for (const row of rejectedDocs) {
    const c = candidate(language, row.kategoriId, row.kelime);
    if (!c) continue;
    const item = {
      id: c.id,
      docId: row.docId,
      category: c.category,
      word: String(row.kelime ?? c.word).trim(),
      count: Number(row.sayac ?? 1),
      status: row.durum ?? 'bekliyor',
      lastSeen: row.sonGorme ?? null,
    };
    if (approvedMap.has(c.id)) {
      continue;
    }
    if (item.status === 'reddedildi') {
      rejected.push(item);
    } else {
      pending.push(item);
    }
  }

  pending.sort((a, b) => b.count - a.count || a.word.localeCompare(b.word, language));
  rejected.sort((a, b) => b.count - a.count || a.word.localeCompare(b.word, language));
  const approved = [...approvedMap.values()].sort(
    (a, b) => b.count - a.count || a.word.localeCompare(b.word, language),
  );

  return {pending, approved, rejected, duplicateInProjectCount, project};
}

async function writeCatalogEntries(client, language, entries) {
  await client.patch(catalogPath(language), {
    fields: {entries: encode(entries)},
  });
}

async function updateRejectedStatus(client, docId, status) {
  if (!docId) return;
  try {
    await client.patch(
      rejectedDocPath(docId),
      {fields: {durum: encode(status)}},
      {queryParams: {'updateMask.fieldPaths': 'durum'}},
    );
  } catch (error) {
    if (error.status !== 404 && error.context?.response?.statusCode !== 404) {
      throw error;
    }
  }
}

async function approveWord(language, {category, word, count = 0, docId}) {
  const c = candidate(language, Number(category), String(word ?? ''));
  if (!c) throw Error('Geçersiz kelime veya kategori (en az 2 harfli geçerli kelime girin).');

  // Manuel eklenen (docId olmayan) kelimeler count: 0 olarak kaydedilir:
  // oyuncular yazınca kabul edilir, ancak botlar bilinmeyen kelimeleri seçmez.
  const effectiveCount = docId ? Math.max(0, Number(count ?? 0)) : 0;

  const client = await connect();
  const catalogDoc = await readCatalog(client, language);
  const existing = decodeFields(catalogDoc?.fields).entries ?? [];

  const entries = [];
  let alreadyExists = false;
  for (const item of existing) {
    const parsed = candidate(language, item.category, item.word);
    if (!parsed) continue;
    if (parsed.id === c.id) {
      alreadyExists = true;
      entries.push({
        category: c.category,
        word: c.word,
        count: Math.max(Number(item.count ?? 0), effectiveCount),
      });
    } else {
      entries.push({
        category: parsed.category,
        word: parsed.word,
        count: Number(item.count ?? 0),
      });
    }
  }

  if (!alreadyExists) {
    entries.push({
      category: c.category,
      word: c.word,
      count: effectiveCount,
    });
  }

  await writeCatalogEntries(client, language, entries);
  await updateRejectedStatus(client, docId, 'onaylandi');

  return {
    message: `"${c.word}" kabul edildi ve canlı kataloğa yayınlandı! (Tüm oyuncularda 30 sn içinde aktif olur.)`,
  };
}

async function approveBulkWords(language, {category, text}) {
  const catNum = Number(category);
  if (!Number.isInteger(catNum) || catNum < 1 || catNum > 6) {
    throw Error('Geçersiz kategori.');
  }
  const rawParts = String(text ?? '')
    .split(/[,;\r\n]+/)
    .map((s) => s.trim())
    .filter(Boolean);
  if (!rawParts.length) {
    throw Error('En az bir kelime yazın (birden fazla kelimeyi virgülle ayırabilirsiniz).');
  }

  const client = await connect();
  const catalogDoc = await readCatalog(client, language);
  const existing = decodeFields(catalogDoc?.fields).entries ?? [];

  const map = new Map();
  for (const item of existing) {
    const parsed = candidate(language, item.category, item.word);
    if (!parsed || map.has(parsed.id)) continue;
    map.set(parsed.id, {
      category: parsed.category,
      word: parsed.word,
      count: Number(item.count ?? 1),
    });
  }

  let added = 0;
  let alreadyInCatalog = 0;
  let alreadyInProject = 0;
  const invalid = [];

  for (const raw of rawParts) {
    const c = candidate(language, catNum, raw);
    if (!c) {
      invalid.push(raw);
      continue;
    }
    if (isInLocalDictionary(language, c.category, c.word)) {
      alreadyInProject++;
      continue;
    }
    if (map.has(c.id)) {
      alreadyInCatalog++;
      continue;
    }
    map.set(c.id, {category: c.category, word: c.word, count: 0});
    added++;
  }

  if (added > 0) {
    await writeCatalogEntries(client, language, [...map.values()]);
  }

  const details = [];
  if (alreadyInProject > 0) details.push(`${alreadyInProject} projede zaten vardı`);
  if (alreadyInCatalog > 0) details.push(`${alreadyInCatalog} katalogda zaten vardı`);
  if (invalid.length > 0) details.push(`${invalid.length} geçersiz atlandı`);
  const suffix = details.length ? ` (${details.join(', ')})` : '';

  return {
    added,
    alreadyInProject,
    alreadyInCatalog,
    invalid,
    message: added > 0
      ? `✅ ${added} yeni kelime canlı kataloğa eklendi${suffix}! (30 sn içinde tüm oyuncularda aktif olur.)`
      : `Yeni eklenecek kelime bulunamadı${suffix}.`,
  };
}

async function pruneProjectDuplicates(language) {
  const client = await connect();
  const catalogDoc = await readCatalog(client, language);
  const existing = decodeFields(catalogDoc?.fields).entries ?? [];

  const kept = [];
  const removed = [];
  const seen = new Set();

  for (const item of existing) {
    const c = candidate(language, item.category, item.word);
    if (!c || seen.has(c.id)) continue;
    seen.add(c.id);
    if (isInLocalDictionary(language, c.category, c.word)) {
      removed.push(c.word);
    } else {
      kept.push({
        category: c.category,
        word: c.word,
        count: Number(item.count ?? 1),
      });
    }
  }

  if (removed.length > 0) {
    await writeCatalogEntries(client, language, kept);
  }

  const preview = removed.slice(0, 8).join(', ');
  const more = removed.length > 8 ? ` (+${removed.length - 8} diğer)` : '';
  return {
    removedCount: removed.length,
    keptCount: kept.length,
    removed,
    message: removed.length > 0
      ? `🧹 ${removed.length} kelime projede zaten olduğu için katalogdan temizlendi (${preview}${more}). Kalan benzersiz kelime: ${kept.length}.`
      : `✨ Katalog zaten tertemiz! Projede tekrar eden kelime yok (${kept.length} benzersiz kelime).`,
  };
}

async function rejectWord(language, {docId, word}) {
  if (!docId || typeof docId !== 'string') throw Error('Kayıt kimliği eksik.');
  const client = await connect();
  await updateRejectedStatus(client, docId, 'reddedildi');
  return {message: `"${word ?? ''}" reddedildi ve bekleyen listeden kaldırıldı.`};
}

async function restorePending(language, {docId, word}) {
  if (!docId || typeof docId !== 'string') throw Error('Kayıt kimliği eksik.');
  const client = await connect();
  await updateRejectedStatus(client, docId, 'bekliyor');
  return {message: `"${word ?? ''}" tekrar bekleyenler listesine alındı.`};
}

async function removeApproved(language, {category, word}) {
  const c = candidate(language, Number(category), String(word ?? ''));
  if (!c) throw Error('Geçersiz kelime veya kategori.');
  const client = await connect();
  const catalogDoc = await readCatalog(client, language);
  const existing = decodeFields(catalogDoc?.fields).entries ?? [];
  const next = [];
  for (const item of existing) {
    const parsed = candidate(language, item.category, item.word);
    if (!parsed || parsed.id === c.id) continue;
    next.push({
      category: parsed.category,
      word: parsed.word,
      count: Number(item.count ?? 0),
    });
  }
  await writeCatalogEntries(client, language, next);
  return {message: `"${c.word}" onaylı katalogdan kaldırıldı.`};
}

async function body(request) {
  const parts = [];
  let size = 0;
  for await (const part of request) {
    size += part.length;
    if (size > 200000) throw Error('İstek çok büyük.');
    parts.push(part);
  }
  return JSON.parse(Buffer.concat(parts).toString('utf8'));
}

function send(response, value, status = 200) {
  response.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  response.end(JSON.stringify(value));
}

function enqueue(fn) {
  const op = writeQueue.then(fn);
  writeQueue = op.catch(() => {});
  return op;
}

const uiPromise = fs.readFile(path.join(__dirname, 'isim_sehir_word_review.html'), 'utf8');

createServer(async (request, response) => {
  try {
    if (
      request.headers.host !== `127.0.0.1:${port}` ||
      (request.headers.origin && request.headers.origin !== address)
    ) {
      return send(response, {error: 'Yerel erişim gerekli.'}, 403);
    }
    const url = new URL(request.url, address);
    if (request.method === 'GET' && url.pathname === '/') {
      response.writeHead(200, {
        'Content-Type': 'text/html; charset=utf-8',
        'Cache-Control': 'no-store',
        'X-Frame-Options': 'DENY',
      });
      return response.end((await uiPromise).replace('__LOCAL_REVIEW_TOKEN__', secret));
    }
    if (request.headers['x-review-token'] !== secret) {
      return send(response, {error: 'Oturum yenilendi, sayfayı yenileyin.'}, 403);
    }

    const language = url.searchParams.get('language');
    if (!languages.has(language)) {
      return send(response, {error: 'Geçersiz dil.'}, 400);
    }

    if (request.method === 'GET' && url.pathname === '/api/words') {
      return send(response, await loadState(language));
    }
    if (request.method === 'POST' && url.pathname === '/api/approve') {
      const payload = await body(request);
      return send(response, await enqueue(() => approveWord(language, payload)));
    }
    if (request.method === 'POST' && url.pathname === '/api/approve-bulk') {
      const payload = await body(request);
      return send(response, await enqueue(() => approveBulkWords(language, payload)));
    }
    if (request.method === 'POST' && url.pathname === '/api/prune-duplicates') {
      return send(response, await enqueue(() => pruneProjectDuplicates(language)));
    }
    if (request.method === 'POST' && url.pathname === '/api/reject') {
      const payload = await body(request);
      return send(response, await enqueue(() => rejectWord(language, payload)));
    }
    if (request.method === 'POST' && url.pathname === '/api/restore') {
      const payload = await body(request);
      return send(response, await enqueue(() => restorePending(language, payload)));
    }
    if (request.method === 'POST' && url.pathname === '/api/remove-approved') {
      const payload = await body(request);
      return send(response, await enqueue(() => removeApproved(language, payload)));
    }

    return send(response, {error: 'Adres bulunamadı.'}, 404);
  } catch (error) {
    send(response, {error: error.message || String(error)}, 400);
  }
}).listen(port, '127.0.0.1', () => {
  console.log(`\n✅ İsim Şehir Kelime İnceleme Paneli hazır: ${address}`);
  console.log('   Tarayıcınızda bu adresi açıp yanlış sayılan kelimeleri tek tıkla onaylayabilirsiniz.');
  console.log('   Kapatmak için Ctrl+C basın.\n');
});
