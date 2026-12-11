const {createServer} = require('node:http');
const {randomBytes} = require('node:crypto');
const {execFileSync} = require('node:child_process');
const fs = require('node:fs/promises');
const path = require('node:path');

const {candidate, languages, reviewCollections, scoredRoomRound} = require('../functions/isim-sehir-words');

const root = path.resolve(__dirname, '..');
const draftPath = path.join(root, 'build', 'isim-sehir-word-review.json');
const port = Number(process.env.ISIM_SEHIR_REVIEW_PORT ?? 8765);
const secret = randomBytes(24).toString('hex');
const address = `http://127.0.0.1:${port}`;
const publish = process.argv.includes('--publish');
const snapshots = new Map();
let api;
let project;
let saving = Promise.resolve();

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
  if (value.stringValue !== undefined) return value.stringValue;
  if (value.integerValue !== undefined) return Number(value.integerValue);
  if (value.arrayValue) return (value.arrayValue.values ?? []).map(decode);
  if (value.mapValue) return decodeFields(value.mapValue.fields);
  return undefined;
}

function decodeFields(fields = {}) {
  return Object.fromEntries(Object.entries(fields).map(([key, value]) => [key, decode(value)]));
}

function encode(value) {
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'number') return {integerValue: String(value)};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encode)}};
  return {mapValue: {fields: Object.fromEntries(Object.entries(value).map(([key, item]) => [key, encode(item)]))}};
}

const documents = () => `/projects/${project}/databases/(default)/documents`;
const catalogPath = (language) => `${documents()}/${reviewCollections.catalog}/${language}`;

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
  return response.body.flatMap(({document}) => document ? [decodeFields(document.fields)] : []);
}

async function drafts() {
  try {
    return JSON.parse(await fs.readFile(draftPath, 'utf8'));
  } catch (error) {
    if (error.code === 'ENOENT') return {};
    throw error;
  }
}

async function list(language) {
  const client = await connect();
  const [used, rooms, history, catalog, saved] = await Promise.all([
    readQuery(client, `${documents()}/${reviewCollections.usage}/${language}`, {
      from: [{collectionId: 'words'}], orderBy: [{field: {fieldPath: 'count'}, direction: 'DESCENDING'}], limit: 600,
    }),
    readQuery(client, documents(), {
      from: [{collectionId: 'odalar'}],
      select: {fields: ['durum', 'oyunTuru', 'odaDili', 'secilenHarf', 'mevcutTur',
        'puanlar', 'aktifOyuncular', 'oyuncular', 'cevaplar'].map((fieldPath) => ({fieldPath}))},
      orderBy: [{field: {fieldPath: 'turPuanlamaZamani'}, direction: 'DESCENDING'}],
      limit: 120,
    }),
    readQuery(client, documents(), {
      from: [{collectionId: 'kelime_hafizasi'}],
      select: {fields: [{fieldPath: 'kategoriId'}, {fieldPath: 'kelime'}]},
      where: {fieldFilter: {field: {fieldPath: 'dil'}, op: 'EQUAL', value: {stringValue: language}}},
      limit: 400,
    }),
    readCatalog(client, language),
    drafts(),
  ]);
  const rows = new Map();
  function add(category, value, count, source) {
    const word = candidate(language, category, value);
    if (word && !rows.has(word.id)) rows.set(word.id, {...word, count, source});
  }
  used.forEach((row) => add(row.category, row.word, row.count ?? 0, 'Oyun sayımı'));
  const roomCounts = new Map();
  for (const room of rooms) {
    if (room.odaDili !== language) continue;
    const scored = scoredRoomRound(null, room.durum === 'BITTI' ? {...room, durum: 'BASLADI'} : room);
    for (const word of scored?.counts ?? []) {
      roomCounts.set(word.id, {...word, count: word.count + (roomCounts.get(word.id)?.count ?? 0)});
    }
  }
  for (const word of roomCounts.values()) {
    add(word.category, word.word, word.count, 'Önceki oda kayıtları');
  }
  history.forEach((row) => add(row.kategoriId, row.kelime, 0, 'Önceki sözlük kontrolü'));
  const approved = decodeFields(catalog?.fields).entries ?? [];
  const pending = saved[language];
  for (const word of [...approved, ...(pending?.entries ?? [])]) {
    add(word.category, word.word, word.count ?? 0, 'Onay listesi');
  }
  const selected = new Set((pending?.entries ?? approved)
    .map((word) => candidate(language, word.category, word.word)?.id));
  snapshots.set(language, {rows, catalog});
  return {items: [...rows.values()].sort((a, b) => b.count - a.count)
    .map((word) => ({...word, approved: selected.has(word.id)})),
    published: !!catalog, draft: !!pending, canPublish: publish};
}

async function checkRules() {
  const {Client} = cliModule('apiv2');
  const rules = new Client({urlPrefix: 'https://firebaserules.googleapis.com', apiVersion: 'v1'});
  const release = await rules.get(`/projects/${project}/releases/cloud.firestore`);
  const current = await rules.get(`/${release.body.rulesetName}`);
  const local = await fs.readFile(path.join(root, 'firestore.rules'), 'utf8');
  const normalize = (value) => value.replace(/\s+/g, '');
  if (!current.body.source.files.some(({content}) => normalize(content) === normalize(local))) {
    throw Error('Yayın için önce bu projedeki Firestore erişim kurallarını dağıt. Seçim taslak olarak kaydedildi.');
  }
}

async function save(language, keys, publishNow) {
  const snapshot = snapshots.get(language);
  if (!snapshot || !Array.isArray(keys) || keys.length > 2000 ||
      keys.some((key) => typeof key !== 'string' || !snapshot.rows.has(key))) {
    throw Error('Önce listeyi yenile ve kelimeleri yeniden seç.');
  }
  const entries = [...new Set(keys)].map((key) => {
    const {category, word, count} = snapshot.rows.get(key);
    return {category, word, count};
  });
  const next = await drafts();
  next[language] = {entries};
  await fs.mkdir(path.dirname(draftPath), {recursive: true});
  await fs.writeFile(`${draftPath}.tmp`, JSON.stringify(next, null, 2) + '\n');
  await fs.rename(`${draftPath}.tmp`, draftPath);
  if (!publishNow) return {message: `${entries.length} onay taslak olarak kaydedildi.`};
  if (!publish) throw Error('Bu oturum taslak modunda. Seçim taslak olarak kaydedildi.');
  await checkRules();
  const client = await connect();
  const queryParams = snapshot.catalog?.updateTime
    ? {'currentDocument.updateTime': snapshot.catalog.updateTime}
    : {'currentDocument.exists': 'false'};
  await client.patch(catalogPath(language), {fields: {entries: encode(entries)}}, {queryParams});
  delete next[language];
  await fs.writeFile(draftPath, JSON.stringify(next, null, 2) + '\n');
  return {message: `${entries.length} onay yayınlandı. Yeni turlarda kullanılabilir.`};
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
  response.writeHead(status, {'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store'});
  response.end(JSON.stringify(value));
}

const ui = fs.readFile(path.join(__dirname, 'isim_sehir_word_review.html'), 'utf8');

createServer(async (request, response) => {
  try {
    if (request.headers.host !== `127.0.0.1:${port}` ||
        (request.headers.origin && request.headers.origin !== address)) {
      return send(response, {error: 'Yerel erişim gerekli.'}, 403);
    }
    const url = new URL(request.url, address);
    if (request.method === 'GET' && url.pathname === '/') {
      response.writeHead(200, {'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store', 'X-Frame-Options': 'DENY'});
      return response.end((await ui).replace('__LOCAL_REVIEW_TOKEN__', secret));
    }
    if (request.headers['x-review-token'] !== secret) return send(response, {error: 'Sayfayı yenile.'}, 403);
    const language = url.searchParams.get('language');
    if (!languages.has(language)) return send(response, {error: 'Dil geçersiz.'}, 400);
    if (request.method === 'GET' && url.pathname === '/api/words') return send(response, await list(language));
    if (request.method === 'POST' && url.pathname === '/api/words') {
      const data = await body(request);
      const operation = saving.then(() => save(language, data.approved, data.publish === true));
      saving = operation.catch(() => {});
      return send(response, await operation);
    }
    return send(response, {error: 'Adres bulunamadı.'}, 404);
  } catch (error) {
    send(response, {error: error.message}, 400);
  }
}).listen(port, '127.0.0.1', () => console.log(`Kelime inceleme: ${address}`));
