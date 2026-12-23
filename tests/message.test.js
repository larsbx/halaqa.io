import test from 'node:test';
import assert from 'node:assert/strict';
import { ACTS, EVENTS, MESSAGE, after, resolve } from '../public/src/message.js';

const acts = ACTS.map(a => a.id);
const subsets = ids => Array.from({ length: 2 ** ids.length }, (_, mask) => new Set(ids.filter((_, i) => mask >> i & 1)));
const outcome = (act, ...events) => resolve(after(new Set(events)), act);

test('an untouched message answers each act from its own qualifier', () => {
  assert.deepEqual(acts.map(act => outcome(act).stamp), ['Recommended', 'Forbidden', 'Open', 'Open']);
  assert.deepEqual(acts.map(act => outcome(act).kind), ['derived', 'derived', 'derived', 'default']);
});

test('each event has its own outcome', () => {
  assert.equal(outcome('relay_in', 'altered').stamp, 'Rejected');
  assert.equal(outcome('relay_in', 'hop_unsigned').stamp, 'Unresolved');
  assert.equal(outcome('relay_in', 'issuer_unknown').stamp, 'Unresolved');
  assert.equal(outcome('relay_in', 'expired').stamp, 'Unresolved');
  assert.equal(outcome('relay_in', 'expired', 'opposed').stamp, 'Forbidden', 'an expired qualifier cannot contest a current one');
  assert.equal(outcome('relay_in', 'opposed').stamp, 'Conflict');
  assert.equal(outcome('relay_out', 'opposed').stamp, 'Forbidden', 'a dispute about one act leaves the others alone');
});

test('∀ events, acts: a status needs an intact message, a full chain and exactly one admitted value', () => {
  for (const events of subsets(EVENTS.map(e => e.id))) for (const act of acts) {
    const message = after(events);
    const { kind } = resolve(message, act);
    const values = new Set(message.qualifiers.filter(q => q.act === act && q.recognised && q.current).map(q => q.value));
    const intact = message.authentic && message.hops.every(h => h.signed);
    assert.equal(kind === 'derived', intact && values.size === 1, `${[...events]} / ${act}`);
  }
});

test('∀ events, acts: the default fills only complete silence about an intact message', () => {
  for (const events of subsets(EVENTS.map(e => e.id))) for (const act of acts) {
    const message = after(events);
    const silent = !message.qualifiers.some(q => q.act === act);
    const intact = message.authentic && message.hops.every(h => h.signed);
    assert.equal(resolve(message, act).kind === 'default', intact && silent, `${[...events]} / ${act}`);
  }
});

test('the order qualifiers arrive in, and repeats, change nothing', () => {
  for (const events of subsets(EVENTS.map(e => e.id))) for (const act of acts) {
    const m = after(events);
    const shuffled = { ...m, qualifiers: [...m.qualifiers, ...m.qualifiers].reverse() };
    assert.deepEqual(resolve(shuffled, act), resolve(m, act));
  }
});

test('events never edit the original message', () => {
  const before = structuredClone(MESSAGE);
  after(new Set(EVENTS.map(e => e.id)));
  assert.deepEqual(MESSAGE, before);
});
