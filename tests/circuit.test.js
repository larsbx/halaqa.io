// The chain from proof to picture. Lean proves each netlist and prints every frame of it.
// These tests hold the site to that: the player to the frames, and the picture to the netlist.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { parseHTML } from 'linkedom';
import { MEANING, REASON, RULES, answerOf, isPresumed, sceneOf } from '../public/src/circuit.js';
import { draw, framesOf } from '../public/src/circuits/draw.js';
import { mount } from '../public/src/circuits/play.js';
import { SCENES } from '../public/src/circuits/scenes.js';
import { readCircuit } from './support/read-circuit.js';

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
const LEAN = JSON.parse(read('tests/fixtures/circuit-frames.json'));
const scenes = Object.values(SCENES);
// What a netlist says each cell computes, in the reader's terms.
const formulas = ({ net, at }) => net.reduce((made, [kind, ...from], i) =>
  [...made, kind === 'in' ? `y${at[i]}` : `${kind}(${from.map(j => made[j]).sort()})`], []);

test('the site draws exactly the scenes Lean proves', () => {
  assert.deepEqual(scenes.map(s => s.id).sort(), Object.keys(LEAN).sort());
});

for (const scene of scenes) {
  test(`${scene.id}: the player shows Lean’s frames, in every setting`, () => {
    for (const [x, { frames }] of Object.entries(LEAN[scene.id])) assert.deepEqual(framesOf(scene, x), frames, x);
  });

  test(`${scene.id}: the picture, read back, is the proved netlist, in every frame`, () => {
    const means = formulas(scene);
    for (const { frames } of Object.values(LEAN[scene.id])) for (const frame of frames) {
      const seen = readCircuit(draw(scene, frame));
      assert.deepEqual(seen.lamps, scene.lamps.map(([, i]) => means[i]));
      assert.deepEqual(seen.levels, Object.fromEntries(means.map((m, i) => [m, frame[i]])));
      assert.equal(seen.gates, scene.net.filter(([kind]) => kind !== 'in').length);
    }
  });

  test(`${scene.id}: it starts from a proved setting, and its switches reach only proved ones`, () => {
    assert.ok(LEAN[scene.id][scene.start]);
    const reach = scene.groups.reduce((rows, { kind, cells }) => rows.flatMap(row => (
      kind === 'toggle' ? ['0', '1'] : kind === 'evidence' ? ['10', '01', '11', '00'] : cells.map((_, k) => cells.map((_, j) => +(j === k)).join(''))
    ).map(v => cells.reduce((x, i, k) => Object.assign([...x], { [i]: v[k] }), row))), [[...scene.start]]).map(x => x.join(''));
    assert.deepEqual(reach.sort(), Object.keys(LEAN[scene.id]).sort());
  });
}

test('the reader notices a wrong picture', () => {
  const scene = SCENES['gate-2-1'];
  const frame = framesOf(scene, scene.start).at(-1);
  const good = draw(scene, frame);
  const same = svg => { try { assert.deepEqual(readCircuit(svg), readCircuit(good)); return true; } catch { return false; } };
  const edit = (from, to) => { const svg = good.replace(from, to); assert.notEqual(svg, good, `${from}`); return svg; };
  assert.ok(same(good));
  assert.ok(!same(edit(/<circle class="dot[^>]*>/, '')), 'a missing dot');
  assert.ok(!same(edit('</text>', '</text><circle class="dot on" cx="12" cy="44" r="5"/><path class="wire on" d="M12 44V70"/>')), 'a short circuit');
  assert.ok(!same(edit(/q12 ([\d.]+) 0 ([\d.]+)q30 0 44 -[\d.]+q-14 -[\d.]+ -44 -[\d.]+z/, 'h20a22 $1 0 0 1 0 $2h-20z')), 'OR drawn as AND');
  assert.ok(!same(edit('class="lamp on"', 'class="lamp"')), 'a dark lamp on a live wire');
  assert.ok(!same(edit('class="wire on"', 'class="wire"')), 'a dead wire that should be live');
  // Reading the wrong wire of the impediment changes the rule.
  const crossed = { ...scene, id: 'crossed', net: scene.net.map((c, i) => (i === 12 ? ['and', '0', '6', '2', '7', '11', '9'] : c)) };
  assert.ok(!same(draw(crossed, frame)), 'a gate reading the wrong wire');
});

test('a rule’s stated answer is Lean’s, and the lamp is lit exactly when it is open', () => {
  for (const rule of RULES) {
    const scene = SCENES[sceneOf(rule)];
    assert.deepEqual(scene.groups.map(g => g.label === 'Impediment'), rule.inputs.map(i => i.impediment), rule.id);
    for (const [x, { frames, answer }] of Object.entries(LEAN[scene.id])) {
      assert.equal(answerOf(rule.inputs, x), answer, `${rule.id} ${x}`);
      assert.equal(frames.at(-1)[scene.lamps[0][1]] === '1', answer === 'permit');
      assert.ok(answer === 'permit' || REASON[answer]);
      // The dashed wire is live exactly when maxim 11, not evidence, clears the impediment.
      if (scene.presumed) assert.equal(frames.at(-1)[scene.presumed] === '1', isPresumed(rule.inputs, x));
    }
  }
});

test('exactly one lamp lights on a verdict, and every premise answer has words', () => {
  for (const id of ['premise', 'verdict']) for (const { frames } of Object.values(LEAN[id])) {
    assert.equal(SCENES[id].lamps.filter(([, i]) => frames.at(-1)[i] === '1').length, 1);
  }
  assert.deepEqual(SCENES.premise.lamps.map(([name]) => name).sort(), Object.keys(MEANING).sort());
});

test('every law a scene cites is stated in the algebra', () => {
  const algebra = read('formal/ContextAlgebra.lean');
  for (const { laws } of scenes) for (const law of laws) assert.match(algebra, new RegExp(`(def|theorem) (\\w+\\.)?${law.split('.').at(-1)}\\b`), law);
});

test('mounting puts a scene on a page, and playing runs Lean’s frames in order', t => {
  t.mock.timers.enable({ apis: ['setTimeout'] });
  const { document } = parseHTML('<html><body><div></div></body></html>');
  for (const scene of scenes) {
    const host = document.querySelector('div');
    const shown = () => host.querySelector('svg').innerHTML;
    const as = frame => { const svg = document.createElement('svg'); svg.innerHTML = draw(scene, frame); return svg.innerHTML; };
    const { play } = mount(host, scene.id);
    const { frames } = LEAN[scene.id][scene.start];
    assert.equal(shown(), as(frames.at(-1)), scene.id);
    assert.doesNotMatch(host.innerHTML, /undefined|NaN/);
    play();
    for (const frame of frames) { assert.equal(shown(), as(frame), scene.id); t.mock.timers.tick(450); }
    assert.equal(shown(), as(frames.at(-1)));
  }
  assert.throws(() => mount(document.querySelector('div'), 'no-such-scene'), /No circuit/);
});
