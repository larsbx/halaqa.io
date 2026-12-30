import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { build } from '../map/_tools/index.mjs';

const root = join(import.meta.dirname, '..');
const read = path => readFileSync(join(root, path), 'utf8');
const all = (text, re) => [...text.matchAll(re)].map(m => m[1]);
const CARDS = globSync('map/0*/*.md', { cwd: root }).filter(p => !p.endsWith('CONTEXT.md'));
const STAGES = globSync('map/flows/*/*/CONTEXT.md', { cwd: root });
const rows = card => read(card).split('\n').filter(l => /\| (exists|planned) \|$/.test(l)).map(l => l.split('|').slice(1, -1).map(c => c.trim()));

test('each card says where its parts go, and what is planned does not exist yet', () => {
  assert.ok(CARDS.length);
  for (const card of CARDS) {
    assert.ok(rows(card).length, card);
    for (const [part, where, today] of rows(card)) {
      if (today === 'exists') assert.match(where, /^\[/, `${card}: link ${part}`);
      else assert.ok(!existsSync(join(root, where.replaceAll('`', ''))), `${card}: ${where} now exists, so link it`);
    }
  }
});

test('a card names real theorems, and is modelled only if it names one', () => {
  for (const card of CARDS) {
    let cited = 0;
    for (const [part, where, today] of rows(card)) {
      if (part !== 'Proof' || today !== 'exists') continue;
      const theorems = new Set(all(read(where.match(/`([^`]+)`/)[1]), /^theorem ([\w.]+)/gm));
      for (const name of all(where.split('): ')[1], /`([\w.]+)`/g)) { assert.ok(theorems.has(name), `${card}: ${name}`); cited++; }
    }
    const [maturity] = all(read(card), /^maturity: (\w+)$/gm);
    assert.ok(['stub', 'design', 'modelled', 'tested'].includes(maturity), card);
    if (maturity === 'modelled') assert.ok(cited, card);
    if (maturity === 'stub' || maturity === 'design') assert.equal(cited, 0, card);
  }
});

test('cards and stages cite real obligations and decisions', () => {
  const ids = new Set(['docs/obligations.md', 'docs/decisions.md'].flatMap(p => all(read(p), /^\| ([A-Z]\d+(?:, [A-Z]\d+)*)/gm)).flatMap(s => s.split(', ')));
  for (const path of [...CARDS, ...STAGES]) for (const id of all(read(path), /\b([PDECMVFQ]\d+)\b/g)) assert.ok(ids.has(id), `${path}: ${id}`);
});

test('stage inputs resolve, or come from an earlier stage that names them', () => {
  assert.ok(STAGES.length);
  for (const stage of STAGES) {
    const inputs = read(stage).split('## Inputs')[1].split('Do NOT load')[0];
    for (const [, kind, path] of inputs.matchAll(/^- (\w+) .*?: `([^`]+)`$/gm)) {
      const target = join(dirname(stage), path);
      if (kind === 'Reference') assert.ok(existsSync(join(root, target)), `${stage}: ${path}`);
      else if (/^\.\.\/\d/.test(path)) assert.ok(read(join(dirname(target), '..', 'CONTEXT.md')).includes(`\`output/${path.split('/').at(-1)}\``), `${stage}: ${path}`);
      else assert.ok(read(join(dirname(stage), '..', 'CONTEXT.md')).includes(path.split('/').at(-1)), `${stage}: ${path} is not a starting file`);
    }
  }
});

test('the index is current', () => assert.equal(read('map/_index.md'), build(), 'run node map/_tools/index.mjs'));
