import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

const root = join(import.meta.dirname, '..');
const read = path => readFileSync(join(root, path), 'utf8');
const DOCS = globSync(['*.md', '{spec,docs,formal}/**/*.md'], { cwd: root });
const all = (text, re) => [...text.matchAll(re)].map(m => m[1]);
const rows = path => read(path).split('\n').filter(l => l.startsWith('|')).map(l => l.split('|').slice(1, -1).map(c => c.trim()));
const names = cell => all(cell, /`([\w.]+)`/g);
// GitHub's heading slugs: lower case, punctuation dropped, spaces to hyphens.
const anchors = path => all(read(path), /^#+ (.+)$/gm).map(h => h.toLowerCase().replace(/[^\p{L}\p{M}\p{N}_\- ]/gu, '').replaceAll(' ', '-'));
const theorems = new Set(globSync('formal/*.lean', { cwd: root }).flatMap(f => all(read(f), /^theorem ([\w.]+)/gm)));

test('links between documents resolve', () => {
  assert.ok(DOCS.length > 12);
  for (const doc of DOCS) for (const link of all(read(doc), /\]\(([^)\s]+)\)/g)) {
    if (link.includes('://')) continue;
    const [path, anchor] = link.split('#');
    const target = path ? join(dirname(doc), path) : doc;
    assert.ok(existsSync(join(root, target)), `${doc}: ${link}`);
    if (anchor) assert.ok(anchors(target).includes(anchor), `${doc}: ${link}`);
  }
});

test('reference links are defined', () => {
  for (const doc of DOCS) {
    const defined = new Set(all(read(doc), /^\[(\w+)\]: \S+$/gm));
    for (const key of all(read(doc), /\[[^\]]+\]\[(\w+)\]/g)) assert.ok(defined.has(key), `${doc}: [${key}]`);
  }
});

test('private repositories are cited, not linked', () => {
  for (const doc of DOCS) assert.doesNotMatch(read(doc), /github\.com\/larsbx\/(usul-al-fiqh|halaqa(?!\.io))/, doc);
});

test('each concept names a theorem', () => {
  const concepts = rows('spec/principles.md').filter(r => r.length === 5).slice(2);
  assert.equal(concepts.length, 8);
  for (const [concept, , , cited] of concepts) {
    const found = names(cited.replace('_*', '_comm')).map(n => n.replace(/^Support\./, ''));
    assert.ok(found.length && found.every(n => theorems.has(n)), concept);
  }
});

test('an obligation called proved names a theorem in formal/', () => {
  const proved = rows('docs/obligations.md').filter(r => r.at(-1).includes('proved for the model'));
  assert.ok(proved.length);
  for (const row of proved) assert.ok(names(row.at(-2)).some(n => theorems.has(n)), row[0]);
});

test('obligation and decision ids are unique', () => {
  for (const path of ['docs/obligations.md', 'docs/decisions.md']) {
    const ids = rows(path).flatMap(([first]) => first.match(/^[A-Z]\d+\b/) ?? []);
    assert.ok(ids.length);
    assert.equal(new Set(ids).size, ids.length, path);
  }
});
