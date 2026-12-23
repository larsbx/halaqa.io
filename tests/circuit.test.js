import test from 'node:test';
import assert from 'node:assert/strict';
import { DECODER, EVIDENCE, RULES, WIRES, decode, drawGate, drawPremise, openGate, resolve, statusOf } from '../public/src/circuit.js';

const product = lists => lists.reduce((rows, list) => rows.flatMap(row => list.map(x => [...row, x])), [[]]);
const allWires = product([[false, true], [false, true], [false, true]]).map(([scope, pro, con]) => ({ scope, pro, con }));

test('exactly one lamp lights for every setting of the three wires', () => {
  for (const wires of allWires) assert.deepEqual(decode(wires).filter(l => l.on).map(l => l.kind), [statusOf(wires)]);
});

test('the rule: no premise is out of scope, and the worst status decides', () => {
  assert.equal(resolve([]), 'out_of_scope');
  assert.equal(resolve(['permit', 'permit']), 'permit');
  assert.equal(resolve(['unresolved', 'permit']), 'unresolved');
  assert.equal(resolve(['unresolved', 'conflict']), 'conflict');
  assert.equal(resolve(['conflict', 'deny']), 'deny');
  assert.equal(resolve(['deny', 'out_of_scope']), 'out_of_scope');
});

test('a gate opens exactly when conditions are shown and impediments are ruled out', () => {
  const kinds = EVIDENCE.map(e => e.id);
  for (const { inputs } of RULES) for (const evidence of product(inputs.map(() => kinds))) {
    const open = inputs.every(({ impediment }, i) => evidence[i] === (impediment ? 'against' : 'for'));
    assert.equal(openGate(inputs, evidence) === 'permit', open, evidence.join());
  }
});

test('drawings have no stray values and light only what is on', () => {
  for (const wires of allWires) {
    const svg = drawPremise(wires);
    assert.doesNotMatch(svg, /undefined|NaN/);
    assert.equal(svg.match(/class="lamp on"/g)?.length, 1);
  }
  for (const { inputs } of RULES) assert.doesNotMatch(drawGate(inputs, inputs.map(() => 'none')), /undefined|NaN/);
});

test('every decoder gate reads known wires', () => {
  const names = new Set(WIRES.map(w => w.id));
  for (const { taps } of DECODER) for (const { wire } of taps) assert.ok(names.has(wire));
});
