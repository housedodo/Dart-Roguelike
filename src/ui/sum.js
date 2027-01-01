// The working behind a dart, as a list of pieces shown one after another:
// (bed + flat bonuses) x percentages x Heat x Flash = total.
const times = (n) => `×${Number(n.toFixed(2))}`;

export function sumParts(result) {
  const { hit, points, parts, bust, chalked, cricket } = result;
  if (bust) return [{ text: hit.label, kind: 'bed' }, { text: 'Bust', kind: 'bad' }];
  if (!hit.value) return [{ text: 'Miss', kind: 'bad' }];
  const out = [{ text: hit.label, kind: 'bed' }];

  if (cricket) {
    if (!points) return [...out, { text: 'No mark', kind: 'bad' }];
    if (cricket.heat) out.push({ text: '+1', label: 'Heat', kind: 'flat' });
    if (cricket.flash > 1) out.push({ text: times(cricket.flash), label: 'Flash', kind: 'mult' });
    return [...out, { text: `= ${points} ${points > 1 ? 'marks' : 'mark'}`, kind: 'total' }];
  }
  if (chalked) return [...out, { text: 'Too hot, counted plain', kind: 'bad' }, { text: `= ${points}`, kind: 'total' }];

  out[0] = { text: String(hit.value), label: hit.ring === 'single' ? 'Single' : hit.label, kind: 'bed' };
  for (const [name, amount] of parts.flats) out.push({ text: `+${amount}`, label: name, kind: 'flat' });
  if (parts.bonus > 1) out.push({ text: times(parts.bonus), label: parts.names.join(', '), kind: 'bonus' });
  if (parts.heat > 1) out.push({ text: times(parts.heat), label: 'Heat', kind: 'mult' });
  if (parts.flash > 1) out.push({ text: times(parts.flash), label: 'Flash', kind: 'mult' });
  out.push({ text: `= ${points}`, kind: 'total' });
  return out;
}
