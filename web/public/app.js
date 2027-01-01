import { calculate, parseAmount } from './calc.js';
import { makePdf } from './pdf.js';

const $ = (id) => document.getElementById(id);
const KEY = 'same-sheet';
const calm = matchMedia('(prefers-reduced-motion: reduce)');
const uid = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 7);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const num = (n) => n.toLocaleString('bn-BD');
const taka = (poisha) => {
  const p = Math.round(poisha);
  const digits = p % 100 ? 2 : 0;
  return '৳' + (p / 100).toLocaleString('bn-BD', { minimumFractionDigits: digits, maximumFractionDigits: digits });
};
const COLORS = ['#d6134f', '#00705f', '#c2520a', '#2a4bb8', '#7a2e8e', '#57534e'];
const colorOf = (id) => COLORS[state.members.findIndex((m) => m.id === id) % COLORS.length];
// first whole letter: a Bangla vowel sign must stay with its consonant
const initial = (name) => (typeof Intl.Segmenter === 'function'
  ? [...new Intl.Segmenter('bn').segment(name)][0].segment : Array.from(name)[0]);
const avatar = (m) => `<i class="avatar" style="background:${colorOf(m.id)}" aria-hidden="true">${esc(initial(m.name))}</i>`;
const cross = '<svg class="x" viewBox="0 0 14 14" aria-hidden="true"><path d="M2 2l10 10M12 2L2 12"/></svg>';

const sample = () => ({
  sample: true,
  trip: 'সাজেক ট্যুর',
  members: [
    { id: 'a', name: 'রাফি' }, { id: 'b', name: 'নাবিলা' },
    { id: 'c', name: 'তানভীর' }, { id: 'd', name: 'মিম' },
  ],
  expenses: [
    { id: '1', by: 'a', amount: 320000, note: 'বাস ভাড়া' },
    { id: '2', by: 'b', amount: 500000, note: 'রিসোর্ট' },
    { id: '3', by: 'd', amount: 235000, note: 'চান্দের গাড়ি' },
    { id: '4', by: 'c', amount: 145000, note: 'দুপুরের খাবার' },
    { id: '5', by: 'c', amount: 40000, note: 'চা-নাস্তা' },
  ],
});

function load() {
  try {
    const s = JSON.parse(localStorage.getItem(KEY));
    if (Array.isArray(s?.members) && Array.isArray(s?.expenses)) return s;
  } catch { /* unreadable storage: start from the sample */ }
  return sample();
}

let state = load();
const canSharePdf = !!navigator.canShare?.({ files: [new File([''], 'a.pdf', { type: 'application/pdf' })] });
let view = 'list'; // 'list' | 'result'
let editing = null; // id of the expense being edited
let fresh = null; // id of the item just added, so only that one animates

function save() {
  try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode */ }
}

/** Apply a change to the data; any open result is out of date, so go back to the list. */
function change(fn) {
  fn(state);
  view = 'list';
  save();
  render();
}

/* ---------- drawing ---------- */

function render() {
  const { members, expenses } = state;
  const nameOf = Object.fromEntries(members.map((m) => [m.id, m.name]));

  $('members').innerHTML = members.map((m) => `
    <li class="chip${m.id === fresh ? ' new' : ''}">${avatar(m)}<span>${esc(m.name)}</span>
      <button type="button" data-remove-member="${esc(m.id)}" aria-label="${esc(m.name)}-কে বাদ দিন">${cross}</button></li>`).join('');

  const payer = $('payer').value;
  $('payer').innerHTML = members.length
    ? members.map((m) => `<option value="${esc(m.id)}">${esc(m.name)}</option>`).join('')
    : '<option value="">আগে বন্ধু যোগ করুন</option>';
  if (nameOf[payer]) $('payer').value = payer;

  $('expense-title').textContent = editing ? 'খরচটা ঠিক করুন' : 'কে কত খরচ করল';
  $('expense-submit').textContent = editing ? 'ঠিক আছে, সেভ করুন' : 'খরচ যোগ করুন';
  $('expense-cancel').hidden = !editing;

  if ($('trip') !== document.activeElement) $('trip').value = state.trip;
  $('meta').textContent = `${num(members.length)} জন, ${num(expenses.length)}টি খরচ${state.sample ? ' (নমুনা হিসাব)' : ''}`;

  const result = calculate(members, expenses);
  $('content').innerHTML = view === 'result' ? resultHtml(result) : listHtml(expenses, nameOf);
  $('calculate').textContent = view === 'result' ? 'খরচের তালিকা' : 'হিসাব করুন';
  $('calculate').classList.toggle('back', view === 'result');
  countUp($('total'), result.total);
  countUp($('s-total'), result.total);
  countUp($('s-avg'), result.average);
  const top = result.people.reduce((a, p) => (p.paid > (a?.paid || 0) ? p : a), null);
  $('s-top').textContent = top ? top.name : 'কেউ না';
  if (view === 'result') countUp($('average'), result.average, 900);
  fresh = null;
}

function listHtml(expenses, nameOf) {
  if (!expenses.length) {
    return `<p class="empty">এখনো কোনো খরচ নেই। ${state.members.length < 2
      ? 'আগে বন্ধুদের নাম যোগ করুন, তারপর কে কত দিয়েছে লিখুন।'
      : 'কে কত দিয়েছে লিখুন, এখানে জমা হবে।'}</p>`;
  }
  return `<ul>${[...expenses].reverse().map((e) => `
    <li class="row${e.id === fresh ? ' new' : ''}${e.id === editing ? ' editing' : ''}">
      <button type="button" class="edit" data-edit="${esc(e.id)}" title="ঠিক করতে চাপুন">
        ${avatar({ id: e.by, name: nameOf[e.by] })}<span><b>${esc(e.note || 'খরচ')}</b><small>${esc(nameOf[e.by])} দিয়েছে</small></span>
        <span class="money">${taka(e.amount)}</span>
      </button>
      <button type="button" class="del" data-remove-expense="${esc(e.id)}" aria-label="${esc(e.note || 'খরচ')} মুছুন">${cross}</button>
    </li>`).join('')}</ul>`;
}

// Paid more than the share: minus, gets it back. Paid less: plus, still has to give.
const dueText = (due) => (due > 0 ? `+${taka(due)} দেবে` : due < 0 ? `−${taka(-due)} পাবে` : 'সমান সমান');

function resultHtml({ average, people, transfers }) {
  const max = Math.max(average, ...people.map((p) => p.paid));
  const pct = (v) => `${(v / max) * 100}%`;
  const person = (p, i) => {
    const kind = p.due > 0 ? 'pay' : p.due < 0 ? 'get' : '';
    const even = Math.min(p.paid, p.share);
    const gap = p.due
      ? `<i class="${p.due > 0 ? 'short' : 'over'}" style="left:${pct(even)};width:${pct(Math.abs(p.due))}"></i>` : '';
    return `<li class="person box tilt ${kind}" style="--i:${i}">
      <p>${avatar(p)}<b>${esc(p.name)}</b></p>
      <span class="due">${dueText(p.due)}</span>
      <div class="track" aria-hidden="true"><i class="paid" style="width:${pct(even)}"></i>${gap}</div>
      <small>দিয়েছে ${taka(p.paid)}</small></li>`;
  };
  const transfer = (t) => `<li class="transfer box">
    <span><em>${esc(t.from)}</em><svg viewBox="0 0 26 12" role="img" aria-label="দেবে"><path d="M1 6h23M19 1l5 5-5 5"/></svg><em>${esc(t.to)}</em></span>
    <strong>${taka(t.amount)}</strong></li>`;

  return `<p class="average">প্রত্যেকের ভাগে<strong id="average"></strong></p>
    <h3>কে বেশি, কে কম দিয়েছে</h3>
    <ul class="level">${people.map(person).join('')}</ul>
    <h3>কে কাকে দেবে</h3>
    ${transfers.length ? `<ul class="transfers">${transfers.map(transfer).join('')}</ul>`
      : '<p>সবাই সমান দিয়েছে, কাউকে কিছু দিতে হবে না।</p>'}
    <div class="share">
      <button type="button" class="dark" data-do="copy">টেক্সট কপি করুন</button>
      <button type="button" class="hot" data-do="download">PDF ডাউনলোড</button>
      ${canSharePdf ? '<button type="button" class="line" data-do="send">PDF শেয়ার করুন</button>' : ''}
    </div>`;
}

function countUp(el, to, ms = 500) {
  const from = el.shown || 0;
  el.shown = to;
  const run = (el.run = {}); // a newer count on the same element cancels this one
  el.textContent = taka(to);
  if (calm.matches || document.hidden || from === to) return;
  const start = performance.now();
  const step = (now) => {
    if (el.run !== run) return;
    const t = Math.min(1, Math.max(0, (now - start) / ms));
    // whole taka while moving, the exact value at the end
    el.textContent = taka(t < 1 ? Math.round((from + (to - from) * (1 - (1 - t) ** 3)) / 100) * 100 : to);
    if (t < 1) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
}

/* ---------- messages ---------- */

let toastTimer;
function toast(text, undo) {
  const box = $('toast');
  const button = box.querySelector('button');
  box.querySelector('span').textContent = text;
  button.hidden = !undo;
  button.onclick = () => { box.classList.remove('show'); undo?.(); };
  box.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => box.classList.remove('show'), undo ? 7000 : 3200);
}

function reject(input, text) {
  input.setAttribute('aria-invalid', 'true');
  input.classList.remove('shake');
  void input.offsetWidth; // restart the animation
  input.classList.add('shake');
  input.focus();
  toast(text);
}

/** Do something destructive, but let the user take it back. */
function undoable(text, fn) {
  const before = structuredClone(state);
  stopEditing();
  change(fn);
  toast(text, () => { stopEditing(); state = before; change(() => {}); });
}

/* ---------- actions ---------- */

function stopEditing() {
  if (!editing) return;
  editing = null;
  $('amount').value = '';
  $('note').value = '';
}

document.addEventListener('input', (e) => e.target.removeAttribute('aria-invalid'));

$('member-form').addEventListener('submit', (e) => {
  e.preventDefault();
  const input = $('member-name');
  const name = input.value.trim().replace(/\s+/g, ' ');
  if (!name) return reject(input, 'বন্ধুর নাম লিখুন');
  if (state.members.some((m) => m.name.toLowerCase() === name.toLowerCase())) {
    return reject(input, 'এই নামে একজন আছে, একটু আলাদা নাম দিন');
  }
  fresh = uid();
  change((s) => { s.members.push({ id: fresh, name }); s.sample = false; });
  input.value = '';
  input.focus();
});

$('expense-form').addEventListener('submit', (e) => {
  e.preventDefault();
  if (!state.members.length) return reject($('member-name'), 'আগে বন্ধুদের নাম যোগ করুন');
  const amount = parseAmount($('amount').value);
  if (!amount) return reject($('amount'), 'টাকার পরিমাণ ঠিক করে লিখুন, যেমন ২৫০');
  const entry = { by: $('payer').value, amount, note: $('note').value.trim() };
  const id = editing;
  editing = null;
  fresh = id || uid();
  change((s) => {
    if (id) Object.assign(s.expenses.find((x) => x.id === id), entry);
    else s.expenses.push({ id: fresh, ...entry });
    s.sample = false;
  });
  $('amount').value = '';
  $('note').value = '';
  toast(`${taka(amount)} ${id ? 'সেভ' : 'যোগ'} হয়েছে`);
  if (matchMedia('(pointer: fine)').matches) $('amount').focus();
  else document.activeElement.blur(); // close the phone keyboard
});

$('expense-cancel').addEventListener('click', () => { stopEditing(); render(); });

$('trip').addEventListener('input', (e) => { state.trip = e.target.value; save(); });
$('trip').addEventListener('keydown', (e) => { if (e.key === 'Enter') e.target.blur(); });

$('new-trip').addEventListener('click', () => {
  undoable('নতুন শিট তৈরি', (s) => Object.assign(s, { trip: '', members: [], expenses: [], sample: false }));
  $('member-name').focus();
});

$('calculate').addEventListener('click', () => {
  if (view === 'list') {
    if (state.members.length < 2) return reject($('member-name'), 'অন্তত দুজনের নাম লাগবে');
    if (!state.expenses.length) return reject($('amount'), 'আগে একটা খরচ যোগ করুন');
  }
  stopEditing();
  view = view === 'list' ? 'result' : 'list';
  render();
  const sheet = $('sheet');
  sheet.classList.remove('reprint');
  void sheet.offsetWidth;
  sheet.classList.add('reprint');
  if (view === 'result') confetti();
  $('content').focus({ preventScroll: true });
  if (sheet.getBoundingClientRect().top < 0 || matchMedia('(max-width: 720px)').matches) {
    $('sheet-col').scrollIntoView({ behavior: calm.matches ? 'auto' : 'smooth', block: 'start' });
  }
});

document.addEventListener('click', (e) => {
  const button = e.target.closest('button');
  if (!button) return;
  const { removeMember, removeExpense, edit } = button.dataset;
  if (removeMember) {
    const { name } = state.members.find((m) => m.id === removeMember);
    const count = state.expenses.filter((x) => x.by === removeMember).length;
    undoable(count ? `${name} ও তার ${num(count)}টি খরচ বাদ গেছে` : `${name} বাদ গেছে`, (s) => {
      s.members = s.members.filter((m) => m.id !== removeMember);
      s.expenses = s.expenses.filter((x) => x.by !== removeMember);
    });
  } else if (removeExpense) {
    undoable('খরচটা মুছে গেছে', (s) => { s.expenses = s.expenses.filter((x) => x.id !== removeExpense); });
  } else if (edit) {
    const x = state.expenses.find((item) => item.id === edit);
    editing = edit;
    render();
    $('payer').value = x.by;
    $('amount').value = String(x.amount / 100);
    $('note').value = x.note;
    $('amount').focus();
  } else if (button.dataset.do) shareActions[button.dataset.do](button);
});

function summary() {
  const r = calculate(state.members, state.expenses);
  return [
    `${state.trip || 'ট্যুরের'} হিসাব`,
    `মোট ${taka(r.total)}, জনপ্রতি ${taka(r.average)}`,
    '',
    ...r.people.map((p) => `${p.name}: দিয়েছে ${taka(p.paid)}, ${dueText(p.due)}`),
    ...(r.transfers.length ? ['', 'কে কাকে দেবে:'] : []),
    ...r.transfers.map((t) => `${t.from} → ${t.to}: ${taka(t.amount)}`),
  ].join('\n');
}

async function copyText() {
  const text = summary();
  try {
    await navigator.clipboard.writeText(text);
  } catch {
    // no clipboard API when a phone opens the site over plain http
    const area = document.createElement('textarea');
    area.value = text;
    area.className = 'sr';
    document.body.append(area);
    area.select();
    const ok = document.execCommand('copy');
    area.remove();
    if (!ok) return toast('কপি করা গেল না, আবার চেষ্টা করুন');
  }
  toast('হিসাব কপি হয়েছে, এখন চ্যাটে পেস্ট করুন');
}

async function pdfFile() {
  const r = calculate(state.members, state.expenses);
  const max = Math.max(r.average, ...r.people.map((p) => p.paid));
  const nameOf = Object.fromEntries(state.members.map((m) => [m.id, m.name]));
  const title = state.trip.trim() || 'আমাদের ট্যুর';
  const blob = await makePdf({
    title,
    date: new Date().toLocaleDateString('bn-BD', { day: 'numeric', month: 'long', year: 'numeric' }),
    num,
    stats: [['মোট খরচ', taka(r.total)], ['প্রত্যেকের ভাগে', taka(r.average)], ['মেম্বার', `${num(r.people.length)} জন`]],
    people: r.people.map((p) => ({
      name: p.name, initial: initial(p.name), color: colorOf(p.id),
      paid: taka(p.paid), due: dueText(p.due), kind: p.due > 0 ? 'pay' : p.due < 0 ? 'get' : '',
      even: Math.min(p.paid, p.share) / max, gap: Math.abs(p.due) / max,
    })),
    transfers: r.transfers.map((t) => ({ ...t, amount: taka(t.amount) })),
    expenses: state.expenses.map((e) => ({ note: e.note || 'খরচ', by: nameOf[e.by], amount: taka(e.amount) })),
  });
  const name = title.replace(/[\\/:*?"<>|]/g, ' ').trim() || 'same-sheet';
  return new File([blob], `${name}.pdf`, { type: 'application/pdf' });
}

/** Run a PDF action with the button locked, so a double tap does not make two files. */
const withPdf = (fn) => async (button) => {
  button.disabled = true;
  try {
    await fn(await pdfFile());
  } catch (err) {
    if (err.name !== 'AbortError') toast('PDF তৈরি করা গেল না, আবার চেষ্টা করুন');
  } finally {
    button.disabled = false;
  }
};

const shareActions = {
  copy: copyText,
  download: withPdf((file) => {
    const link = document.createElement('a');
    link.href = URL.createObjectURL(file);
    link.download = file.name;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 60000);
    toast('PDF ডাউনলোড হচ্ছে');
  }),
  send: withPdf((file) => navigator.share({ files: [file], title: file.name })),
};

/* ---------- motion ---------- */

function confetti() {
  if (calm.matches || document.hidden) return;
  const from = $('calculate').getBoundingClientRect();
  for (let i = 0; i < 44; i++) {
    const bit = document.createElement('i');
    bit.className = 'confetti';
    bit.style.cssText = `left:${from.left + from.width / 2}px;top:${from.top}px;background:${['#fff', ...COLORS][i % 6]}`;
    document.body.append(bit);
    const x = (Math.random() - 0.5) * Math.min(innerWidth, 720);
    const up = -160 - Math.random() * 340;
    const spin = Math.random() * 900 - 450;
    bit.animate([
      { transform: 'translate(0, 0) scale(.4)' },
      { transform: `translate(${x * 0.7}px, ${up}px) rotate(${spin}deg)`, offset: 0.4, easing: 'ease-in' },
      { transform: `translate(${x}px, ${up + 620}px) rotate(${spin * 2}deg)`, opacity: 0 },
    ], { duration: 1500 + Math.random() * 900, easing: 'cubic-bezier(.1,.7,.3,1)' }).onfinish = () => bit.remove();
  }
}

// The light on a glass box follows the mouse, and small boxes lean towards it.
if (matchMedia('(hover: hover) and (pointer: fine)').matches) {
  document.addEventListener('pointermove', (e) => {
    const box = e.target.closest?.('.box');
    if (!box || calm.matches) return;
    const r = box.getBoundingClientRect();
    const x = (e.clientX - r.left) / r.width;
    const y = (e.clientY - r.top) / r.height;
    box.style.setProperty('--x', `${x * 100}%`);
    box.style.setProperty('--y', `${y * 100}%`);
    box.style.setProperty('--ry', `${(x - 0.5) * 12}deg`);
    box.style.setProperty('--rx', `${(0.5 - y) * 12}deg`);
  }, { passive: true });
}

render();
