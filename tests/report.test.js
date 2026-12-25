import test from 'node:test';
import assert from 'node:assert/strict';
import { ACTS, CONDITIONS, EVENTS, PEERS, REPORT, after, resolve, taught, verify } from '../public/src/report.js';

const acts = ACTS.map(a => a.id);
const subsets = ids => Array.from({ length: 2 ** ids.length }, (_, mask) => new Set(ids.filter((_, i) => mask >> i & 1)));
const everyCase = subsets(EVENTS.map(e => e.id)).flatMap(events => acts.map(act => ({ report: after(events), act, name: `${[...events]} / ${act}` })));
const outcome = (act, ...events) => resolve(after(new Set(events)), act);
const verified = report => report.intact && CONDITIONS.every(c => report.findings[c.id] === 'established');

test('a verified report answers each act from its own qualifier', () => {
  assert.deepEqual(acts.map(act => outcome(act).stamp), ['Recommended', 'Forbidden', 'Open', 'Open']);
  assert.deepEqual(acts.map(act => outcome(act).kind), ['derived', 'derived', 'derived', 'default']);
});

test('each event has its own outcome', () => {
  const stamps = {
    altered: 'Rejected', unlinked: 'Unresolved', unknown: 'Unresolved', imprecise: 'Rejected', contradicts: 'Rejected', defect: 'Rejected',
    issuer_unknown: 'Unresolved', expired: 'Unresolved', opposed: 'Conflict',
  };
  assert.deepEqual(Object.fromEntries(EVENTS.map(e => [e.id, outcome('act_on', e.id).stamp])), stamps);
  assert.equal(outcome('act_on', 'expired', 'opposed').stamp, 'Forbidden', 'an expired qualifier cannot contest a current one');
  assert.equal(outcome('share_out', 'opposed').stamp, 'Forbidden', 'a dispute about one act leaves the others alone');
});

test('each of the five conditions is necessary, even when the signature matches', () => {
  assert.equal(CONDITIONS.length, 5);
  for (const { id } of CONDITIONS) for (const [finding, kind] of [['refuted', 'rejected'], ['unresolved', 'unresolved']]) {
    const report = { ...REPORT, findings: { ...REPORT.findings, [id]: finding } };
    assert.equal(report.intact, true);
    for (const act of acts) assert.equal(resolve(report, act).kind, kind, `${id} ${finding} / ${act}`);
  }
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

test('the route shows a gap exactly when the chain has one', () => {
  for (const { report, name } of everyCase) assert.equal(report.route.includes('?'), report.findings.connected !== 'established', name);
});

test('events never edit the original report', () => {
  const before = structuredClone(REPORT);
  after(new Set(EVENTS.map(e => e.id)));
  assert.deepEqual(REPORT, before);
});
