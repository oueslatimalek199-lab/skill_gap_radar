const test = require('node:test');
const assert = require('node:assert/strict');
const {
  cleanText,
  clampLevel,
  cleanUrl,
  cleanSkills,
  makeRateLimiter,
} = require('../helpers');

test('cleanText trims and limits the length', () => {
  assert.equal(cleanText('  hello  ', 10), 'hello');
  assert.equal(cleanText('abcdef', 3), 'abc');
  assert.equal(cleanText(undefined, 5), '');
});

test('clampLevel keeps levels between 1 and 3', () => {
  assert.equal(clampLevel(1), 1);
  assert.equal(clampLevel(3), 3);
  assert.equal(clampLevel(9), 3);
  assert.equal(clampLevel(-4), 1);
  assert.equal(clampLevel('abc'), 2);
  assert.equal(clampLevel(undefined), 2);
});

test('cleanUrl accepts http(s) and rejects unsafe schemes', () => {
  assert.equal(cleanUrl(''), '');
  assert.equal(cleanUrl('https://example.com/jobs'), 'https://example.com/jobs');
  assert.equal(cleanUrl('example.com/jobs'), 'https://example.com/jobs');
  assert.equal(cleanUrl('javascript://alert(1)'), '');
  assert.equal(cleanUrl('ftp://example.com'), '');
  assert.equal(cleanUrl('http://'), '');
});

test('cleanSkills removes empties and duplicates', () => {
  assert.deepEqual(cleanSkills(['SQL', ' sql ', '', 'Git', 'Power BI']), [
    'SQL',
    'Git',
    'Power BI',
  ]);
  assert.deepEqual(cleanSkills('nope'), []);
  assert.equal(cleanSkills(Array.from({ length: 50 }, (_, i) => `s${i}`)).length, 30);
});

test('rate limiter blocks after the maximum number of requests', () => {
  const limit = makeRateLimiter({ windowMs: 1000, max: 2 });
  const res = {
    code: 0,
    status(c) {
      this.code = c;
      return this;
    },
    json() {},
  };
  let passed = 0;
  const next = () => passed++;
  limit({ ip: '1.1.1.1' }, res, next);
  limit({ ip: '1.1.1.1' }, res, next);
  limit({ ip: '1.1.1.1' }, res, next);
  assert.equal(passed, 2);
  assert.equal(res.code, 429);
  // another IP is not affected
  limit({ ip: '2.2.2.2' }, res, next);
  assert.equal(passed, 3);
});
