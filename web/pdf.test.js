import test from 'node:test';
import assert from 'node:assert/strict';
import { jpegsToPdf } from './public/pdf.js';

test('every xref offset points at its object', async () => {
  const page = { bytes: new Uint8Array([255, 216, 0, 200, 255, 217]), width: 10, height: 20 };
  const raw = Buffer.from(await jpegsToPdf([page, page]).arrayBuffer()).toString('latin1');
  const start = Number(raw.match(/startxref\n(\d+)/)[1]);
  assert.equal(raw.slice(start, start + 4), 'xref');
  const offsets = [...raw.slice(start).matchAll(/^(\d{10}) 00000 n /gm)].map((m) => Number(m[1]));
  assert.equal(offsets.length, 8);
  offsets.forEach((o, i) => assert.ok(raw.startsWith(`${i + 1} 0 obj`, o)));
});
