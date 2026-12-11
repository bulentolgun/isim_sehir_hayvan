const {createHash} = require('node:crypto');

const languages = new Set(['tr', 'en', 'de', 'es']);
const reviewCollections = {
  usage: 'isimSehirWordUsage',
  receipts: 'isimSehirWordReceipts',
  catalog: 'isimSehirWordCatalog',
};

function wordKey(word, language) {
  return word.normalize('NFC').trim().replace(/\s+/gu, ' ')
    .replace(/’/gu, "'").toLocaleLowerCase(language);
}

function candidate(language, category, word, roundLetter) {
  if (!languages.has(language) || !Number.isInteger(category) ||
      category < 1 || category > 6 || typeof word !== 'string' ||
      word.length > 80) return null;
  const key = wordKey(word, language);
  if (key.length < 2 || key.length > 50 ||
      !/^\p{L}+(?:[ '-]\p{L}+)*$/u.test(key)) return null;
  const letter = Array.from(key)[0];
  if (roundLetter !== undefined && letter !== wordKey(roundLetter, language)) {
    return null;
  }
  return {id: hash(`${category}:${key}`), category, letter, word: key};
}

function hash(value) {
  return createHash('sha256').update(value).digest('hex');
}

function countAnswers(language, letter, answers) {
  const counts = new Map();
  for (const playerAnswers of answers) {
    if (!playerAnswers || typeof playerAnswers !== 'object' || Array.isArray(playerAnswers)) continue;
    for (let category = 1; category <= 6; category++) {
      const word = candidate(language, category, playerAnswers[category], letter);
      if (word) counts.set(word.id, {...word, count: (counts.get(word.id)?.count ?? 0) + 1});
    }
  }
  return [...counts.values()];
}

function scoredRoomRound(before, after) {
  if (!after || after.durum !== 'BASLADI' || (after.oyunTuru ?? 'ISIM_SEHIR') !== 'ISIM_SEHIR' ||
      !languages.has(after.odaDili) || typeof after.secilenHarf !== 'string' ||
      !/^\p{L}$/u.test(after.secilenHarf) || !Number.isInteger(after.mevcutTur) ||
      after.mevcutTur < 1 || after.mevcutTur > 5 ||
      Object.keys(before?.puanlar ?? {}).length !== 0 ||
      Object.keys(after.puanlar ?? {}).length === 0) return null;
  const active = after.aktifOyuncular ?? after.oyuncular;
  if (!Array.isArray(active) || active.length < 1 || active.length > 10) return null;
  const names = [...new Set(active.filter((name) => typeof name === 'string'))];
  const answers = names.map((name) => Object.hasOwn(after.cevaplar ?? {}, name) ? after.cevaplar[name] : null);
  return {language: after.odaDili, counts: countAnswers(after.odaDili, after.secilenHarf, answers)};
}

module.exports = {languages, reviewCollections, candidate, countAnswers, scoredRoomRound, hash};
