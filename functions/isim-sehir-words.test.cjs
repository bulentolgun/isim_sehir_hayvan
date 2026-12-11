const {deepEqual, equal} = require('node:assert/strict');
const {test} = require('node:test');
const {candidate, countAnswers, scoredRoomRound} = require('./isim-sehir-words');

test('candidates match category, locale and round letter', () => {
  const word = candidate('tr', 2, '  İSTANBUL ', 'İ');
  equal(word.word, 'istanbul');
  equal(word.id, candidate('tr', 2, 'istanbul', 'İ').id);
  equal(candidate('tr', 2, 'İstanbul', 'I'), null);
  equal(candidate('en', 3, 'a@example.com', 'A'), null);
  equal(candidate('de', 0, 'Adler', 'A'), null);
  equal(candidate('es', 3, 'Águila', 'Á').word, 'águila');
});

test('submissions are grouped by category and normalized word', () => {
  const counts = countAnswers('tr', 'A', [
    {1: 'Ada', 3: 'Aslan', 6: '-'}, {1: 'ADA', 3: 'Kedi', 5: 'Ada'},
  ]);
  deepEqual(counts.map(({category, word, count}) => [category, word, count]),
    [[1, 'ada', 2], [3, 'aslan', 1], [5, 'ada', 1]]);
});

test('only newly scored categories rounds from active players are counted', () => {
  const room = {durum: 'BASLADI', odaDili: 'en', secilenHarf: 'A', mevcutTur: 2,
    puanlar: {Emma: {3: 10}}, aktifOyuncular: ['Emma', 'Emma'],
    cevaplar: {Emma: {3: 'Ant'}, Removed: {3: 'Ape'}}};
  const round = scoredRoomRound({}, room);
  equal(round.language, 'en');
  deepEqual(round.counts.map(({word, count}) => [word, count]), [['ant', 1]]);
  equal(scoredRoomRound(room, room), null);
  equal(scoredRoomRound({}, {...room, oyunTuru: 'TABU'}), null);
});
