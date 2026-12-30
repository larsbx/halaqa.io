import test from 'node:test';
import assert from 'node:assert/strict';
import { ACTS, EVENTS, PEERS, REPORT, REPORT_CONDITIONS, ROUTE_CONDITIONS, after, resolve, taught, verify } from '../public/src/report.js';

const acts = ACTS.map(a => a.id);
const subsets = ids => Array.from({ length: 2 ** ids.length }, (_, mask) => new Set(ids.filter((_, i) => mask >> i & 1)));
const everyCase = subsets(EVENTS.map(e => e.id)).flatMap(events => acts.map(act => ({ report: after(events), act, name: `${[...events]} / ${act}` })));
const outcome = (act, ...events) => resolve(after(new Set(events)), act);
const all = (conditions, findings) => conditions.every(c => findings[c.id] === 'established');
const verified = ({ intact, routes, findings }) => intact && routes.some(r => all(ROUTE_CONDITIONS, r.findings)) && all(REPORT_CONDITIONS, findings);
const refuted = ({ intact, findings }) => !intact || REPORT_CONDITIONS.some(c => findings[c.id] === 'refuted');

test('a verified report answers each act from its own qualifier', () => {
  assert.deepEqual(acts.map(act => outcome(act).stamp), ['Recommended', 'Forbidden', 'Open', 'Open']);
  assert.deepEqual(acts.map(act => outcome(act).kind), ['derived', 'derived', 'derived', 'default']);
});

test('each event has its own outcome', () => {
  const stamps = {
    altered: 'Rejected', unlinked: 'Unresolved', unknown: 'Unresolved', imprecise: 'Unresolved', liar: 'Unresolved',
    second_route: 'Recommended', contradicts: 'Rejected', defect: 'Rejected',
    issuer_unknown: 'Unresolved', expired: 'Unresolved', opposed: 'Conflict',
  };
  assert.deepEqual(Object.fromEntries(EVENTS.map(e => [e.id, outcome('act_on', e.id).stamp])), stamps);
  assert.equal(outcome('act_on', 'expired', 'opposed').stamp, 'Forbidden', 'an expired qualifier cannot contest a current one');
  assert.equal(outcome('share_out', 'opposed').stamp, 'Forbidden', 'a dispute about one act leaves the others alone');
});

test('each of the five conditions is necessary, even when the signature matches', () => {
  assert.equal(ROUTE_CONDITIONS.length + REPORT_CONDITIONS.length, 5);
  const spoil = (x, id, finding) => ({ ...x, findings: { ...x.findings, [id]: finding } });
  const check = (report, kind, name) => acts.forEach(act => assert.equal(resolve(report, act).kind, kind, `${name} / ${act}`));
  for (const finding of ['refuted', 'unresolved']) {
    for (const { id } of ROUTE_CONDITIONS) check({ ...REPORT, routes: REPORT.routes.map(r => spoil(r, id, finding)) }, 'unresolved', `${id} ${finding}`);
    for (const { id } of REPORT_CONDITIONS) check(spoil(REPORT, id, finding), finding === 'refuted' ? 'rejected' : 'unresolved', `${id} ${finding}`);
  }
});

test('∀ events: a liar or a gap fails a route, and only the report’s own faults reject it', () => {
  for (const { report, act, name } of everyCase) assert.equal(resolve(report, act).kind === 'rejected', refuted(report), name);
});

test('one sound route is enough, whatever is wrong with the other', () => {
  for (const fault of ['unlinked', 'unknown', 'imprecise', 'liar']) {
    assert.equal(outcome('act_on', fault).stamp, 'Unresolved');
    assert.equal(outcome('act_on', fault, 'second_route').stamp, 'Recommended');
  }
  assert.equal(outcome('act_on', 'second_route', 'defect').stamp, 'Rejected', 'no route mends the report itself');
});

test('conditions met on different routes are never pooled', () => {
  const [route] = REPORT.routes;
  const without = id => ({ ...route, findings: { ...route.findings, [id]: 'refuted' } });
  assert.equal(resolve({ ...REPORT, routes: [without('connected'), without('upright')] }, 'act_on').kind, 'unresolved');
  assert.equal(resolve({ ...REPORT, routes: [] }, 'act_on').kind, 'unresolved');
});

test('a failed condition outranks an unresolved one', () => {
  assert.equal(outcome('act_on', 'unlinked', 'defect').kind, 'rejected');
});

test('∀ events, acts: a status needs a verified report and exactly one admitted value', () => {
  for (const { report, act, name } of everyCase) {
    const values = new Set(report.qualifiers.filter(q => q.act === act && q.recognised && q.current).map(q => q.value));
    assert.equal(resolve(report, act).kind === 'derived', verified(report) && values.size === 1, name);
    assert.equal(verify(report) === null, verified(report), name);
  }
});

test('∀ events, acts: the default fills only complete silence about a verified report', () => {
  for (const { report, act, name } of everyCase) {
    const silent = !report.qualifiers.some(q => q.act === act);
    assert.equal(resolve(report, act).kind === 'default', verified(report) && silent, name);
  }
});

test('the order qualifiers arrive in, and repeats, change nothing', () => {
  for (const { report, act, name } of everyCase) {
    const shuffled = { ...report, qualifiers: [...report.qualifiers, ...report.qualifiers].reverse() };
    assert.deepEqual(resolve(shuffled, act), resolve(report, act), name);
  }
});

test('∀ events: only a verified report is taught, one peer at a time, and none forgets it', () => {
  for (const { report, name } of everyCase) {
    const holders = Array.from({ length: PEERS + 3 }, (_, round) => taught(report, round));
    assert.deepEqual(holders, holders.map((_, round) => (verified(report) ? Math.min(round + 1, PEERS) : 0)), name);
  }
});

test('a route shows a gap exactly when its chain has one', () => {
  for (const { report, name } of everyCase) for (const r of report.routes) assert.equal(r.trail.includes('?'), r.findings.connected !== 'established', name);
});

test('events never edit the original report', () => {
  const before = structuredClone(REPORT);
  after(new Set(EVENTS.map(e => e.id)));
  assert.deepEqual(REPORT, before);
});

test('missing or unrecognized findings leave a report unresolved', () => {
  for (const findings of [undefined, {}, { ...REPORT.findings, sound: 'unknown' }]) {
    assert.equal(resolve({ ...REPORT, findings }, 'act_on').kind, 'unresolved');
  }
  assert.match(verify({ ...REPORT, routes: [{ findings: {} }] }).why, /gap/);
});
