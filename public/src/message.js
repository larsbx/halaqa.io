// A small model of the proposed Halaqa message: content, a chain of hops, and
// deontic qualifiers on acts. Illustrative: the protocol does not implement it yet.
// Only one admitted, uncontested value gives a status. If nobody has said anything
// about an ordinary act, maxim 6 of the qawāʿid supplies the default.

const STATUSES = {
  Required: 'Do it. This is binding.',
  Recommended: 'A good idea, not binding.',
  Open: 'Your agent is free to choose.',
  Discouraged: 'Better avoided, not binding.',
  Forbidden: 'Do not do it. This is binding.',
};

export const ACTS = [
  { id: 'relay_in', label: 'Pass it on inside the circle' },
  { id: 'relay_out', label: 'Pass it on outside the circle' },
  { id: 'keep', label: 'Keep a copy' },
  { id: 'translate', label: 'Publish a translation' },
];

const qualifier = (act, value, issuer, { recognised = true, current = true } = {}) =>
  ({ act, value, issuer, recognised, current });

export const MESSAGE = {
  content: 'We meet on Friday.',
  when: 'Tuesday',
  where: 'Your circle',
  authentic: true,
  hops: [{ from: 'Agent A', signed: true }, { from: 'Agent B', signed: true }],
  qualifiers: [
    qualifier('relay_in', 'Recommended', 'Agent A'),
    qualifier('relay_out', 'Forbidden', 'Agent A'),
    qualifier('keep', 'Open', 'Agent A'),
  ],
};

export const EVENTS = [
  { id: 'altered', label: 'Agent B changed the words',
    apply: m => ({ ...m, content: 'We meet on Monday.', authentic: false }) },
  { id: 'hop_unsigned', label: 'Agent B did not sign',
    apply: m => ({ ...m, hops: m.hops.map((h, i) => (i ? { ...h, signed: false } : h)) }) },
  { id: 'issuer_unknown', label: 'Your circle does not recognise Agent A as an issuer',
    apply: m => ({ ...m, qualifiers: m.qualifiers.map(q => ({ ...q, recognised: false })) }) },
  { id: 'expired', label: 'Agent A’s qualifiers have expired',
    apply: m => ({ ...m, qualifiers: m.qualifiers.map(q => ({ ...q, current: false })) }) },
  { id: 'opposed', label: 'Agent C adds an opposing qualifier',
    apply: m => ({ ...m, qualifiers: [...m.qualifiers, qualifier('relay_in', 'Forbidden', 'Agent C')] }) },
];

export const after = events => EVENTS.reduce((m, e) => (events.has(e.id) ? e.apply(m) : m), MESSAGE);

const unresolved = why => ({ kind: 'unresolved', stamp: 'Unresolved', why });

const DEFAULT = { kind: 'default', stamp: 'Open', why: 'Nobody has qualified this act. Ordinary dealings are open by default (maxim 6).' };

export const resolve = ({ authentic, hops, qualifiers }, act) => {
  const relevant = qualifiers.filter(q => q.act === act);
  const recognised = relevant.filter(q => q.recognised);
  const values = [...new Set(recognised.filter(q => q.current).map(q => q.value))];
  if (!authentic) return { kind: 'rejected', stamp: 'Rejected', why: 'These are not the author’s words. The signature does not match.' };
  if (!hops.every(h => h.signed)) return unresolved('The chain has a gap, so you can’t tell how it got here.');
  if (!relevant.length) return DEFAULT;
  if (!recognised.length) return unresolved('There is a qualifier, but not from an issuer your circle recognises.');
  if (!values.length) return unresolved('The qualifier has expired. It applied then, not now.');
  if (values.length > 1) return { kind: 'conflict', stamp: 'Conflict', why: 'Recognised issuers disagree. Someone with authority has to settle it.' };
  return { kind: 'derived', stamp: values[0], why: STATUSES[values[0]] };
};
