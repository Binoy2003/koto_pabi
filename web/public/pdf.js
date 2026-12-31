// The PDF pages are drawn on a canvas, because the browser shapes Bangla
// conjuncts correctly there and small PDF libraries do not. Each page then goes
// into the PDF as one image, so the text in the file cannot be selected.

const W = 595, H = 842, M = 40; // A4 in points
const SCALE = 3;
const FONT = '"Anek Bangla", "Nirmala UI", "Bangla Sangam MN", "Noto Sans Bengali", sans-serif';
const C = { sun: '#ffc62e', ink: '#1c1917', soft: '#6a625a', pay: '#d6134f', get: '#00705f', box: '#fff5d6', line: '#ece5d8' };

/** Wrap JPEG pages in a minimal PDF file. pages: [{ bytes, width, height }] in pixels. */
export function jpegsToPdf(pages) {
  const enc = new TextEncoder();
  const parts = [];
  const offsets = [];
  let size = 0;
  const put = (x) => { const b = typeof x === 'string' ? enc.encode(x) : x; parts.push(b); size += b.length; };
  const obj = (id, ...body) => { offsets[id] = size; put(`${id} 0 obj\n`); body.forEach(put); put('\nendobj\n'); };

  put('%PDF-1.4\n');
  obj(1, '<< /Type /Catalog /Pages 2 0 R >>');
  obj(2, `<< /Type /Pages /Count ${pages.length} /Kids [${pages.map((_, i) => `${3 + i * 3} 0 R`).join(' ')}] >>`);
  pages.forEach(({ bytes, width, height }, i) => {
    const id = 3 + i * 3;
    const draw = `q ${W} 0 0 ${H} 0 0 cm /Im Do Q`;
    obj(id, `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${W} ${H}] /Contents ${id + 1} 0 R /Resources << /XObject << /Im ${id + 2} 0 R >> >> >>`);
    obj(id + 1, `<< /Length ${draw.length} >>\nstream\n${draw}\nendstream`);
    obj(id + 2, `<< /Type /XObject /Subtype /Image /Width ${width} /Height ${height} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length ${bytes.length} >>\nstream\n`, bytes, '\nendstream');
  });
  const start = size;
  const count = offsets.length;
  put(`xref\n0 ${count}\n0000000000 65535 f \n`);
  for (let i = 1; i < count; i++) put(`${String(offsets[i]).padStart(10, '0')} 00000 n \n`);
  put(`trailer\n<< /Size ${count} /Root 1 0 R >>\nstartxref\n${start}\n%%EOF\n`);
  return new Blob(parts, { type: 'application/pdf' });
}

/**
 * data: { title, date, stats: [[label, value]], people: [{ name, initial, color, paid, due, kind, even, gap }],
 *         transfers: [{ from, to, amount }], expenses: [{ note, by, amount }], num }
 * Amounts are ready-made strings; even and gap are 0..1 parts of the bar.
 */
export async function makePdf(data) {
  await Promise.all([400, 600, 800].map((w) => document.fonts.load(`${w} 20px "Anek Bangla"`, 'বাংলা Aa ৳১').catch(() => {})));
  const canvases = drawPages(data);
  const pages = [];
  for (const c of canvases) {
    const blob = await new Promise((ok) => c.toBlob(ok, 'image/jpeg', 0.92));
    if (!blob) throw new Error('canvas could not be exported');
    pages.push({ bytes: new Uint8Array(await blob.arrayBuffer()), width: c.width, height: c.height });
  }
  return jpegsToPdf(pages);
}

function drawPages(data) {
  const pages = [];
  let g;
  let y;

  const font = (size, weight = 400) => { g.font = `${weight} ${size}px ${FONT}`; };
  const fit = (s, width) => {
    if (g.measureText(s).width <= width) return s;
    const chars = Array.from(s);
    while (chars.length && g.measureText(`${chars.join('')}…`).width > width) chars.pop();
    return `${chars.join('')}…`;
  };
  const text = (s, x, ty, { size = 12, weight = 400, color = C.ink, align = 'left', width = W, shrink } = {}) => {
    font(size, weight);
    // money is never cut short, it gets smaller instead
    if (shrink) while (size > 6 && g.measureText(s).width > width) font(size -= 0.5, weight);
    g.fillStyle = color;
    g.textAlign = align;
    const shown = shrink ? s : fit(s, width);
    g.fillText(shown, x, ty);
    return g.measureText(shown).width;
  };
  const box = (x, by, w, h, r, fill) => {
    r = Math.min(r, w / 2, h / 2);
    g.beginPath();
    g.moveTo(x + r, by);
    g.arcTo(x + w, by, x + w, by + h, r);
    g.arcTo(x + w, by + h, x, by + h, r);
    g.arcTo(x, by + h, x, by, r);
    g.arcTo(x, by, x + w, by, r);
    g.closePath();
    g.fillStyle = fill;
    g.fill();
  };
  const shape = (path, fill) => { g.fillStyle = fill; g.fill(new Path2D(path)); };

  const newPage = () => {
    const c = document.createElement('canvas');
    c.width = W * SCALE;
    c.height = H * SCALE;
    g = c.getContext('2d');
    g.scale(SCALE, SCALE);
    g.fillStyle = '#fff';
    g.fillRect(0, 0, W, H);
    pages.push(c);
    if (pages.length > 1) {
      g.fillStyle = C.sun;
      g.fillRect(0, 0, W, 14);
      y = 50;
    }
  };
  const need = (h) => { if (y + h > H - 44) newPage(); };
  const heading = (s, next) => {
    need(34 + next);
    text(s, M, y + 16, { size: 17, weight: 800 });
    y += 28;
  };

  newPage();

  // title over a small landscape
  g.fillStyle = C.sun;
  g.fillRect(0, 0, W, 196);
  g.beginPath();
  g.arc(478, 100, 42, 0, Math.PI * 2);
  g.fillStyle = '#ffe38a';
  g.fill();
  g.save();
  g.translate(0, -30);
  shape('M0 190C80 130 150 132 230 172S400 120 470 140 560 160 595 142V226H0z', '#f79a3e');
  shape('M0 206C100 168 190 196 290 200S470 160 595 190V226H0z', '#e2504f');
  shape('M0 220C120 196 230 222 340 214S520 200 595 214V226H0z', C.get);
  g.restore();
  text('ট্যুরের হিসাব', M, 48, { size: 14, weight: 600 });
  text(data.date, W - M, 48, { size: 13, align: 'right' });
  font(36, 800);
  const lines = [''];
  for (const word of data.title.split(/\s+/)) {
    const joined = `${lines.at(-1)} ${word}`.trim();
    if (lines.at(-1) && g.measureText(joined).width > 370) lines.push(word);
    else lines[lines.length - 1] = joined;
  }
  if (lines.length > 2) lines.splice(1, lines.length, lines.slice(1).join(' '));
  lines.forEach((l, i) => text(l, M, 88 + i * 40, { size: 36, weight: 800, width: 375 }));

  y = 212;
  const third = (W - 2 * M - 24) / 3;
  data.stats.forEach(([label, value], i) => {
    const x = M + i * (third + 12);
    box(x, y, third, 56, 12, C.box);
    text(label, x + 14, y + 20, { size: 12, color: C.soft });
    text(value, x + 14, y + 44, { size: 22, weight: 800, width: third - 24, shrink: true });
  });
  y += 74;

  heading('কে কত দিয়েছে', 70);
  const half = (W - 2 * M - 12) / 2;
  data.people.forEach((p, i) => {
    if (i % 2 === 0) need(70);
    const x = M + (i % 2) * (half + 12);
    box(x, y, half, 64, 12, '#f8f4ec');
    g.beginPath();
    g.arc(x + 28, y + 26, 15, 0, Math.PI * 2);
    g.fillStyle = p.color;
    g.fill();
    text(p.initial, x + 28, y + 31, { size: 14, weight: 800, color: '#fff', align: 'center' });
    text(p.name, x + 52, y + 21, { size: 14, weight: 600, width: half - 66 });
    const due = text(p.due, x + half - 14, y + 39, { size: 13, weight: 800, color: { pay: C.pay, get: C.get }[p.kind] || C.ink, align: 'right', width: 110, shrink: true });
    text(`দিয়েছে ${p.paid}`, x + 52, y + 39, { size: 11, color: C.soft, width: half - 74 - due, shrink: true });
    const bar = half - 28;
    box(x + 14, y + 50, bar, 5, 2.5, '#e8e1d5');
    if (p.even) box(x + 14, y + 50, bar * p.even, 5, 2.5, C.sun);
    if (p.gap && p.kind) box(x + 14 + bar * p.even, y + 50, bar * p.gap, 5, 2.5, p.kind === 'get' ? C.get : '#f3a6bd');
    if (i % 2 || i === data.people.length - 1) y += 70;
  });
  y += 12;

  heading('কে কাকে দেবে', 44);
  if (!data.transfers.length) {
    text('সবাই সমান দিয়েছে, কাউকে কিছু দিতে হবে না।', M, y + 14, { size: 13 });
    y += 30;
  }
  for (const t of data.transfers) {
    need(40);
    box(M, y, W - 2 * M, 36, 10, C.box);
    const from = text(t.from, M + 14, y + 23, { size: 14, weight: 600, width: 190 });
    const ax = M + 14 + from + 12;
    g.strokeStyle = C.pay;
    g.lineWidth = 1.8;
    g.lineCap = g.lineJoin = 'round';
    g.stroke(new Path2D(`M${ax} ${y + 18}h22m-5-4.5l5 4.5l-5 4.5`));
    text(t.to, ax + 34, y + 23, { size: 14, weight: 600, width: 170 });
    text(t.amount, W - M - 14, y + 24, { size: 16, weight: 800, align: 'right' });
    y += 40;
  }
  y += 14;

  heading('কোথায় কত খরচ', 28);
  for (const e of data.expenses) {
    need(24);
    text(e.note, M, y + 16, { size: 13, weight: 600, width: 250 });
    text(e.by, M + 270, y + 16, { size: 12, color: C.soft, width: 130 });
    text(e.amount, W - M, y + 16, { size: 13, weight: 600, align: 'right' });
    g.fillStyle = C.line;
    g.fillRect(M, y + 23, W - 2 * M, 0.8);
    y += 24;
  }

  pages.forEach((c, i) => {
    g = c.getContext('2d');
    text('Same Sheet দিয়ে তৈরি', M, H - 20, { size: 11, color: C.soft });
    text(`পৃষ্ঠা ${data.num(i + 1)}/${data.num(pages.length)}`, W - M, H - 20, { size: 11, color: C.soft, align: 'right' });
  });
  return pages;
}
