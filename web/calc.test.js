import test from 'node:test';
import assert from 'node:assert/strict';
import { calculate, parseAmount } from './public/calc.js';

const members = (n) => Array.from({ length: n }, (_, i) => ({ id: `m${i}`, name: `M${i}` }));
const spend = (...takas) => takas.map((t, i) => ({ by: `m${i}`, amount: Math.round(t * 100) }));

test('20, 10, 5 and 100 taka between four friends', () => {
  const r = calculate(members(4), spend(20, 10, 5, 100));
  assert.equal(r.total, 13500);
  assert.equal(r.average, 3375);
  assert.deepEqual(r.people.map((p) => p.due), [1375, 2375, 2875, -6625]);
  assert.deepEqual(r.transfers.map((t) => [t.from, t.to, t.amount]), [
    ['M2', 'M3', 2875], ['M1', 'M3', 2375], ['M0', 'M3', 1375],
  ]);
});

test('uneven division loses no poisha', () => {
  const r = calculate(members(3), spend(100));
  assert.equal(r.people.reduce((s, p) => s + p.share, 0), 10000);
  assert.equal(r.people.reduce((s, p) => s + p.due, 0), 0);
});

test('random trips always settle to zero in at most n - 1 transfers', () => {
  for (let i = 0; i < 500; i++) {
    const n = 2 + Math.floor(Math.random() * 12);
    const ms = members(n);
    const ex = Array.from({ length: 20 }, () => ({
      by: `m${Math.floor(Math.random() * n)}`, amount: 1 + Math.floor(Math.random() * 1e6),
    }));
    const r = calculate(ms, ex);
    const left = Object.fromEntries(r.people.map((p) => [p.name, p.due]));
    for (const t of r.transfers) { left[t.from] -= t.amount; left[t.to] += t.amount; }
    assert.ok(Object.values(left).every((v) => v === 0));
    assert.ok(r.transfers.length <= n - 1);
  }
});

test('everyone paid the same, or there is nothing to split', () => {
  assert.deepEqual(calculate(members(2), spend(50, 50)).transfers, []);
  assert.deepEqual(calculate([], []).people, []);
});

test('amounts accept Bangla digits and reject junk', () => {
  assert.equal(parseAmount('১,২৫০.৫০'), 125050);
  assert.equal(parseAmount('1250.5'), 125050);
  assert.equal(parseAmount('৳ 20'), 2000);
  for (const bad of ['', '0', '-5', 'abc', '1.234', '.', '1e5']) assert.equal(parseAmount(bad), null);
});
