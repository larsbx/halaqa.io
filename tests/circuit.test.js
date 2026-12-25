import test from 'node:test';
import assert from 'node:assert/strict';
import { DECODER, EVIDENCE, RULES, WIRES, decode, drawGate, drawPremise, openGate, presumed, resolve, statusOf } from '../public/src/circuit.js';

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

test('a gate opens exactly when conditions are shown and impediments are ruled out or unreported', () => {
  const kinds = EVIDENCE.map(e => e.id);
  for (const { inputs } of RULES) for (const evidence of product(inputs.map(() => kinds))) {
    const open = inputs.every(({ impediment }, i) => (impediment ? ['against', 'none'] : ['for']).includes(evidence[i]));
    assert.equal(openGate(inputs, evidence) === 'permit', open, evidence.join());
  }
});

test('only an unreported impediment is presumed, and evidence always beats the default', () => {
  const inputs = [{ impediment: false }, { impediment: true }];
  assert.deepEqual(presumed(inputs, ['none', 'none']), [false, true]);
  for (const { id } of EVIDENCE.filter(e => e.id !== 'none')) assert.deepEqual(presumed(inputs, [id, id]), [false, false]);
  assert.equal(openGate(inputs, ['for', 'both']), 'conflict');
  assert.equal(openGate(inputs, ['for', 'for']), 'deny');
});

test('drawings have no stray values and light only what is on', () => {
  for (const wires of allWires) {
    const svg = drawPremise(wires);
    assert.doesNotMatch(svg, /undefined|NaN/);
    assert.equal(svg.match(/class="lamp on"/g)?.length, 1);
  }
  for (const { inputs } of RULES) assert.doesNotMatch(drawGate(inputs, inputs.map(() => 'none')), /undefined|NaN/);
});

test('reading the drawn gate as an AND, with bubbles as inverters, gives the lamp', () => {
  for (const { id, inputs } of RULES) for (const evidence of product(inputs.map(() => EVIDENCE.map(e => e.id)))) {
    const svg = drawGate(inputs, evidence);
    const bubbles = new Set([...svg.matchAll(/<circle class="gate" cx="[^"]+" cy="([^"]+)"/g)].map(m => m[1]));
    const ports = [...svg.matchAll(/<path class="(wire[^"]*)" d="M12 [^"]*V([\d.]+)H\d+"/g)].map(m => ({ live: m[1].includes(' on'), y: m[2] }));
    assert.equal(ports.length, 2 * inputs.length);
    assert.equal(bubbles.size, inputs.length);
    const drawn = ports.every(({ live, y }) => live !== bubbles.has(y));
    assert.equal(drawn, openGate(inputs, evidence) === 'permit', `${id} ${evidence}`);
    assert.equal(svg.includes('class="lamp on"'), drawn, `${id} ${evidence}`);
  }
});

test('reading the drawn premise circuit gives the lamps', () => {
  for (const wires of allWires) {
    const svg = drawPremise(wires);
    const gates = [...svg.matchAll(/class="gate( on)?" d="M234 ([\d.]+)h22a/g)].map(m => ({ on: !!m[1], top: +m[2] }));
    const inputs = [...svg.matchAll(/class="wire( on)?" d="M\d+ ([\d.]+)H234"/g)].map(m => ({ on: !!m[1], y: +m[2] }));
    assert.equal(gates.length, DECODER.length);
    for (const { on, top } of gates) {
      const own = inputs.filter(({ y }) => y > top && y < top + 42);
      assert.ok(own.length);
      assert.equal(own.every(i => i.on), on);
    }
  }
});

test('every decoder gate reads known wires', () => {
  const names = new Set(WIRES.map(w => w.id));
  for (const { taps } of DECODER) for (const { wire } of taps) assert.ok(names.has(wire));
});
