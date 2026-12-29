// A small model of the proposed Halaqa report: content, a chain of narration, findings
// on the five classical conditions, and deontic qualifiers on acts. Illustrative: the
// protocol does not implement it yet. Verification comes first. Only then does one
// admitted, uncontested value give a status. If nobody has said anything about an
// ordinary act, maxim 6 of the qawāʿid supplies the default.

const STATUSES = {
  Required: 'Do it. This is binding.',
  Recommended: 'A good idea, not binding.',
  Open: 'Your agent is free to choose.',
  Discouraged: 'Better avoided, not binding.',
  Forbidden: 'Do not do it. This is binding.',
};

// Ibn al-Ṣalāḥ's conditions for a sound (ṣaḥīḥ) report. Each finding is a reviewer's
// input: 'established', 'refuted' or 'unresolved'. A signature alone settles none of them.
// The first three are asked of each route. A route that fails leaves the report open: it
// may be true, and may have a sound route nobody here has brought (types 1 and 22).
export const ROUTE_CONDITIONS = [
  { id: 'connected', label: 'Connected chain', refuted: 'The chain is broken.', unresolved: 'The chain has a gap, so you can’t tell how it got here.' },
  { id: 'upright', label: 'Upright narrators', refuted: 'A narrator in the chain is not trustworthy.', unresolved: 'Nobody can vouch for one of the narrators. Unknown is not the same as trusted.' },
  { id: 'precise', label: 'Precise narrators', refuted: 'A narrator in the chain is known to get reports wrong.', unresolved: 'The accuracy of one of the narrators is not known.' },
];
export const REPORT_CONDITIONS = [
  { id: 'consistent', label: 'No stronger report against it', refuted: 'It contradicts more reliable reports.', unresolved: 'It has not been compared with other reports.' },
  { id: 'sound', label: 'No hidden defect', refuted: 'It looked sound, but review found a hidden defect.', unresolved: 'It has not been reviewed for hidden defects.' },
];

export const ACTS = [
  { id: 'act_on', label: 'Act on it' },
  { id: 'share_out', label: 'Share it outside the circle' },
  { id: 'keep', label: 'Keep a copy' },
  { id: 'translate', label: 'Translate it for the circle' },
];

const qualifier = (act, value, issuer, { recognised = true, current = true } = {}) =>
  ({ act, value, issuer, recognised, current });

const established = conditions => Object.fromEntries(conditions.map(c => [c.id, 'established']));
const route = (...trail) => ({ trail, findings: established(ROUTE_CONDITIONS) });

export const REPORT = {
  content: 'We meet on Friday.',
  when: 'Tuesday',
  where: 'Your circle',
  intact: true,
  routes: [route('Agent A', 'Agent B', 'your agent')],
  findings: established(REPORT_CONDITIONS),
  qualifiers: [
    qualifier('act_on', 'Recommended', 'Agent A'),
    qualifier('share_out', 'Forbidden', 'Agent A'),
    qualifier('keep', 'Open', 'Agent A'),
  ],
};

const finding = (id, value) => r => ({ ...r, findings: { ...r.findings, [id]: value } });
const viaAgentB = change => r => ({ ...r, routes: [change(r.routes[0]), ...r.routes.slice(1)] });
const requalify = change => r => ({ ...r, qualifiers: r.qualifiers.map(q => ({ ...q, ...change })) });

export const EVENTS = [
  { id: 'altered', label: 'The words were changed after Agent A signed', apply: r => ({ ...r, content: 'We meet on Monday.', intact: false }) },
  { id: 'unlinked', label: 'Agent B doesn’t say who they had it from', apply: viaAgentB(r => ({ ...finding('connected', 'unresolved')(r), trail: ['?', ...r.trail.slice(1)] })) },
  { id: 'unknown', label: 'Nobody can vouch for Agent B', apply: viaAgentB(finding('upright', 'unresolved')) },
  { id: 'imprecise', label: 'Agent B is known to get reports wrong', apply: viaAgentB(finding('precise', 'refuted')) },
  { id: 'liar', label: 'Agent B is found to have lied', apply: viaAgentB(finding('upright', 'refuted')) },
  { id: 'second_route', label: 'The report also reaches you soundly through Agent D', apply: r => ({ ...r, routes: [...r.routes, route('Agent A', 'Agent D', 'your agent')] }) },
  { id: 'contradicts', label: 'More reliable reports say otherwise', apply: finding('consistent', 'refuted') },
  { id: 'defect', label: 'A closer review finds a hidden defect', apply: finding('sound', 'refuted') },
  { id: 'issuer_unknown', label: 'Your circle does not recognise Agent A as an issuer', apply: requalify({ recognised: false }) },
  { id: 'expired', label: 'Agent A’s qualifiers have expired', apply: requalify({ current: false }) },
  { id: 'opposed', label: 'Agent C adds an opposing qualifier', apply: r => ({ ...r, qualifiers: [...r.qualifiers, qualifier('act_on', 'Forbidden', 'Agent C')] }) },
];

export const after = events => EVENTS.reduce((r, e) => (events.has(e.id) ? e.apply(r) : r), REPORT);

const rejected = why => ({ kind: 'rejected', stamp: 'Rejected', why });
const unresolved = why => ({ kind: 'unresolved', stamp: 'Unresolved', why });

const DEFAULT = { kind: 'default', stamp: 'Open', why: 'Nobody has qualified this act. Ordinary dealings are open by default (maxim 6).' };

const noSoundRoute = (fault, route) => {
  if (!route) return 'Nobody has said how it got here.';
  const value = route.findings?.[fault.id];
  return value === 'refuted'
    ? `${fault.refuted} This route fails, but the report may still be true. Look for another route.`
    : fault.unresolved;
};

// null when the report is verified, otherwise the reason to stop.
export const verify = ({ intact, routes, findings }) => {
  const refuted = REPORT_CONDITIONS.find(c => findings?.[c.id] === 'refuted');
  const missing = REPORT_CONDITIONS.find(c => findings?.[c.id] !== 'established');
  const faults = routes.map(r => ROUTE_CONDITIONS.find(c => r.findings?.[c.id] !== 'established'));
  if (!intact) return rejected('These are not the author’s words. The signature does not match.');
  if (refuted) return rejected(refuted.refuted);
  if (faults.every(Boolean)) return unresolved(noSoundRoute(faults[0], routes[0]));
  if (missing) return unresolved(missing.unresolved);
  return null;
};

// How many peers hold the report after some rounds. Each holder teaches the next one
// round the circle, and nobody teaches a report that isn't verified.
export const PEERS = 8;
export const taught = (report, round) => (verify(report) ? 0 : Math.min(round + 1, PEERS));

const statusOf = (qualifiers, act) => {
  const relevant = qualifiers.filter(q => q.act === act);
  const recognised = relevant.filter(q => q.recognised);
  const values = [...new Set(recognised.filter(q => q.current).map(q => q.value))];
  if (!relevant.length) return DEFAULT;
  if (!recognised.length) return unresolved('There is a qualifier, but not from an issuer your circle recognises.');
  if (!values.length) return unresolved('The qualifier has expired. It applied then, not now.');
  if (values.length > 1) return { kind: 'conflict', stamp: 'Conflict', why: 'Recognised issuers disagree. Someone with authority has to settle it.' };
  return { kind: 'derived', stamp: values[0], why: STATUSES[values[0]] };
};

export const resolve = (report, act) => verify(report) ?? statusOf(report.qualifiers, act);
