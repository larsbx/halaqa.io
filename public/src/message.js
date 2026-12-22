// A small model of the proposed Halaqa message: content, a chain of hops, and
// deontic qualifiers on acts. Illustrative: the protocol does not implement it yet.
// Only one admitted, uncontested value gives a ruling. Silence never does.

const RULINGS = {
  Wājib: 'Do it. This is binding.',
  Mandūb: 'Recommended, not binding.',
  Mubāḥ: 'Your free choice.',
  Makrūh: 'Better avoided, not binding.',
  Ḥarām: 'Do not do it. This is binding.',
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
  hops: [{ from: 'The author', signed: true }, { from: 'A peer', signed: true }],
  qualifiers: [
    qualifier('relay_in', 'Mandūb', 'the author'),
    qualifier('relay_out', 'Ḥarām', 'the author'),
    qualifier('keep', 'Mubāḥ', 'the author'),
  ],
};

export const EVENTS = [
  { id: 'altered', label: 'A relayer changed the words',
    apply: m => ({ ...m, content: 'We meet on Monday.', authentic: false }) },
  { id: 'hop_unsigned', label: 'A relayer did not sign',
    apply: m => ({ ...m, hops: m.hops.map((h, i) => (i ? { ...h, signed: false } : h)) }) },
  { id: 'issuer_unknown', label: 'Your circle does not recognise the author as an issuer',
    apply: m => ({ ...m, qualifiers: m.qualifiers.map(q => ({ ...q, recognised: false })) }) },
  { id: 'expired', label: 'The author’s qualifiers have expired',
    apply: m => ({ ...m, qualifiers: m.qualifiers.map(q => ({ ...q, current: false })) }) },
  { id: 'opposed', label: 'Another issuer adds an opposing qualifier',
    apply: m => ({ ...m, qualifiers: [...m.qualifiers, qualifier('relay_in', 'Ḥarām', 'another issuer')] }) },
];

export const after = events => EVENTS.reduce((m, e) => (events.has(e.id) ? e.apply(m) : m), MESSAGE);

const unresolved = why => ({ kind: 'unresolved', stamp: 'Unresolved', why });

export const resolve = ({ authentic, hops, qualifiers }, act) => {
  const relevant = qualifiers.filter(q => q.act === act);
  const recognised = relevant.filter(q => q.recognised);
  const values = [...new Set(recognised.filter(q => q.current).map(q => q.value))];
  if (!authentic) return { kind: 'rejected', stamp: 'Rejected', why: 'These are not the author’s words. The signature does not match.' };
  if (!hops.every(h => h.signed)) return unresolved('The chain has a gap, so you can’t tell how this reached you.');
  if (!relevant.length) return unresolved('No qualifier covers this act. Silence is not permission.');
  if (!recognised.length) return unresolved('There is a qualifier, but not from an issuer your circle recognises.');
  if (!values.length) return unresolved('The qualifier has expired. It applied then, not now.');
  if (values.length > 1) return { kind: 'conflict', stamp: 'Conflict', why: 'Recognised issuers disagree. Someone with authority has to settle it.' };
  return { kind: 'derived', stamp: values[0], why: RULINGS[values[0]] };
};
