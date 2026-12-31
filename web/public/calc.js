// All money is in integer poisha (1 taka = 100), so nothing is lost to rounding.

/** "১,২৫০.৫০" or "1250.5" -> 125050. Returns null when it is not a positive amount. */
export function parseAmount(text) {
  const s = String(text)
    .replace(/[০-৯]/g, (d) => '০১২৩৪৫৬৭৮৯'.indexOf(d))
    .replace(/[,\s৳]/g, '');
  if (!/^(\d{1,8}(\.\d{0,2})?|\.\d{1,2})$/.test(s)) return null;
  const poisha = Math.round(Number(s) * 100);
  return poisha > 0 ? poisha : null;
}

/**
 * Split every expense equally between all members.
 * due > 0: still has to pay. due < 0: paid too much, gets money back.
 */
export function calculate(members, expenses) {
  const total = expenses.reduce((sum, e) => sum + e.amount, 0);
  const n = members.length;
  if (!n) return { total, average: 0, people: [], transfers: [] };

  const base = Math.floor(total / n);
  const extra = total - base * n; // leftover poisha, one each to the first few
  const people = members.map((m, i) => {
    const paid = expenses.reduce((sum, e) => (e.by === m.id ? sum + e.amount : sum), 0);
    const share = base + (i < extra ? 1 : 0);
    return { id: m.id, name: m.name, paid, share, due: share - paid };
  });

  return { total, average: total / n, people, transfers: settle(people) };
}

/** Biggest debtor pays biggest creditor until all are even: at most n - 1 transfers. */
function settle(people) {
  const debtors = people.filter((p) => p.due > 0).map((p) => ({ name: p.name, left: p.due }));
  const creditors = people.filter((p) => p.due < 0).map((p) => ({ name: p.name, left: -p.due }));
  const byLeft = (a, b) => b.left - a.left;
  const transfers = [];
  while (debtors.length && creditors.length) {
    debtors.sort(byLeft);
    creditors.sort(byLeft);
    const [d, c] = [debtors[0], creditors[0]];
    const amount = Math.min(d.left, c.left);
    transfers.push({ from: d.name, to: c.name, amount });
    d.left -= amount;
    c.left -= amount;
    if (!d.left) debtors.shift();
    if (!c.left) creditors.shift();
  }
  return transfers;
}
