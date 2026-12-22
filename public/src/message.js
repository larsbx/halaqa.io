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

const qualifier = (act, value, issuer, recognised = true) => ({ act, value, issuer, recognised });

export const MESSAGE = {
  content: 'Load 318 needs a driver by Friday.',
  author: 'Dispatch office',
  authentic: true,
  hops: [{ from: 'Dispatch office', signed: true }, { from: 'North depot', signed: true }],
  qualifiers: [
    qualifier('relay_in', 'Mandūb', 'Dispatch office'),
    qualifier('relay_out', 'Ḥarām', 'Dispatch office'),
    qualifier('keep', 'Mubāḥ', 'Dispatch office'),
  ],
};

export const EVENTS = [
  { id: 'altered', label: 'A relayer changed the words',
    apply: m => ({ ...m, content: 'Load 318 needs a driver by Monday.', authentic: false }) },
  { id: 'hop_unsigned', label: 'A relayer did not sign',
    apply: m => ({ ...m, hops: m.hops.map((h, i) => (i ? { ...h, signed: false } : h)) }) },
  { id: 'issuer_unknown', label: 'Your circle does not recognise the dispatch office',
    apply: m => ({ ...m, qualifiers: m.qualifiers.map(q => ({ ...q, recognised: false })) }) },
  { id: 'opposed', label: 'The safety office adds an opposing qualifier',
    apply: m => ({ ...m, qualifiers: [...m.qualifiers, qualifier('relay_in', 'Ḥarām', 'Safety office')] }) },
];

export const after = events => EVENTS.reduce((m, e) => (events.has(e.id) ? e.apply(m) : m), MESSAGE);

const unresolved = why => ({ kind: 'unresolved', stamp: 'Unresolved', why });

export const resolve = ({ authentic, hops, qualifiers }, act) => {
  const relevant = qualifiers.filter(q => q.act === act);
  const values = [...new Set(relevant.filter(q => q.recognised).map(q => q.value))];
  if (!authentic) return { kind: 'rejected', stamp: 'Rejected', why: 'These are not the author’s words. The signature does not match.' };
  if (!hops.every(h => h.signed)) return unresolved('The chain has a gap, so you can’t tell how this reached you.');
  if (!relevant.length) return unresolved('No qualifier covers this act. Silence is not permission.');
  if (!values.length) return unresolved('There is a qualifier, but not from an issuer your circle recognises.');
  if (values.length > 1) return { kind: 'conflict', stamp: 'Conflict', why: 'Recognised issuers disagree. Someone with authority has to settle it.' };
  return { kind: 'derived', stamp: values[0], why: RULINGS[values[0]] };
};
