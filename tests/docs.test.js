import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { parseHTML } from 'linkedom';

const root = join(import.meta.dirname, '..');
const read = path => readFileSync(join(root, path), 'utf8');
const DOCS = globSync(['*.md', '{spec,docs,formal,map}/**/*.md'], { cwd: root }).filter(p => !p.includes('_templates'));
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

test('objective intake exposition links from research and serves the exact draft', () => {
  const landing = parseHTML(read('public/index.html')).document;
  assert.ok(landing.querySelector('#research a[href="/objective-intake.html"]'));
  const { document } = parseHTML(read('public/objective-intake.html'));
  const theories = [...document.querySelectorAll('[aria-labelledby=theories] tbody th[scope=row]')].map(el => el.textContent);
  assert.deepEqual(theories, [
    'Taxonomy', 'Classification', 'Type theory', 'Deontic logic', 'Context theory',
    'Category theory', 'Sheaf theory', 'Institution theory',
  ]);
  const draft = document.querySelector('a[download]').getAttribute('href');
  const standard = read(`public${draft}`);
  assert.match(standard, /halaqa\.objective-intake\/0\.1/);
  const digestFile = document.querySelector('a[href$=".sha256"]').getAttribute('href');
  assert.equal(read(`public${digestFile}`), `${createHash('sha256').update(standard).digest('hex')}  ${draft.split('/').at(-1)}\n`);
  const proofSection = standard.split('\n## 5. State the guarantee for reuse\n')[1].split('\n## 6.')[0];
  const guarantees = proofSection.split('\n').filter(line => line.startsWith('|'));
  const declared = guarantees.slice(2).flatMap(line => names(line.split('|').at(-2)));
  assert.ok(declared.length >= 10);
  const lean = read('formal/ObjectiveIntake.lean') + read('formal/ObjectiveIntakeCases.lean');
  const definitions = new Set(all(lean, /^(?:@\[simp\] )?(?:def|inductive|theorem) ([\w.]+)/gm));
  for (const name of declared) assert.ok(definitions.has(name), name);
});

test('the mathematics and fiqh draft connects the research and intake pages to its four comparisons', () => {
  const path = '/mathematics-and-fiqh.html';
  const landing = parseHTML(read('public/index.html')).document;
  const intake = parseHTML(read('public/objective-intake.html')).document;
  assert.ok(landing.querySelector(`#research a[href="${path}"]`));
  assert.ok(intake.querySelector(`a[href="${path}"]`));

  const { document } = parseHTML(read(`public${path}`));
  assert.match(document.querySelector('h1').parentElement.textContent, /Research draft/i);
  const rows = [...document.querySelectorAll('[aria-labelledby=map] tbody th[scope=row] a')];
  assert.deepEqual(rows.map(link => link.getAttribute('href')),
    ['#types', '#categories', '#sheaves', '#institutions']);
  const extensions = [...document.querySelectorAll('[aria-labelledby=expanded-map] details')];
  assert.deepEqual(extensions.map(section => section.id),
    ['extended-sheaves', 'extended-categories', 'extended-types', 'extended-context', 'extended-decisions']);
  for (const section of extensions) {
    assert.ok(section.querySelector('summary').textContent.trim(), section.id);
    assert.ok(section.querySelector('tbody th[scope=row]'), section.id);
  }
  for (const link of document.querySelectorAll('a[href^="#"]')) {
    const anchor = link.getAttribute('href').slice(1);
    assert.ok(document.getElementById(anchor), anchor);
  }
});

test('the interoperability draft is reachable and links its abstractions and methods to their sources', () => {
  const path = '/protocol-verification.html';
  for (const source of ['index', 'objective-intake', 'mathematics-and-fiqh']) {
    const { document } = parseHTML(read(`public/${source}.html`));
    assert.ok(document.querySelector(`a[href="${path}"]`), source);
  }

  const { document } = parseHTML(read(`public${path}`));
  assert.match(document.querySelector('h1').parentElement.textContent, /Research draft/i);
  assert.ok(document.querySelector('[aria-labelledby=abstractions] tbody tr'));
  assert.ok(document.querySelector('[aria-labelledby=methods] tbody tr'));
  for (const file of ['spec/verification.md', 'docs/adr/0001-protocol-verification.md']) {
    assert.ok(document.querySelector(`a[href="https://github.com/larsbx/halaqa.io/blob/main/${file}"]`));
  }
  for (const link of document.querySelectorAll('a[href*="#"]')) {
    const href = link.getAttribute('href');
    const [page, anchor] = href.split('#');
    const repoDoc = page.match(/^https:\/\/github\.com\/larsbx\/halaqa\.io\/blob\/(?:main|[a-f0-9]{40})\/(.+\.md)$/);
    if (repoDoc) {
      assert.ok(anchors(repoDoc[1]).includes(anchor), href);
      continue;
    }
    if (page.includes('://')) continue;
    const linked = page ? parseHTML(read(`public${page === '/' ? '/index.html' : page}`)).document : document;
    assert.ok(linked.getElementById(anchor), href);
  }
});
