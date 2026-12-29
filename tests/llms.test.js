import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const root = join(import.meta.dirname, '..');
const text = readFileSync(join(root, 'public/llms.txt'), 'utf8');
const RAW = 'https://raw.githubusercontent.com/larsbx/halaqa.io/main/';
const links = [...text.matchAll(/\]\(([^)\s]+)\)/g)].map(m => m[1]);

test('llms.txt has a title, a summary, then sections of described links', () => {
  assert.match(text, /^# .+\n\n> .+\n/);
  assert.equal(text.match(/^# /gm).length, 1);
  const sections = text.split(/^## .+$/m).slice(1);
  assert.ok(sections.length);
  for (const section of sections) {
    const items = section.split('\n').filter(l => l.startsWith('- '));
    assert.ok(items.length);
    for (const item of items) assert.match(item, /^- \[[^\]]+\]\([^)\s]+\): \S/);
  }
});

test('every llms.txt link points at a file in this repository', () => {
  for (const link of links) {
    assert.ok(link.startsWith(RAW) || link.startsWith('/'), link);
    const path = link.startsWith(RAW) ? link.slice(RAW.length) : `public${link === '/' ? '/index.html' : link}`;
    assert.ok(existsSync(join(root, path)), link);
  }
});

test('llms.txt lists every page, and every page points to it', () => {
  for (const page of globSync('*.html', { cwd: join(root, 'public') })) assert.ok(links.includes(page === 'index.html' ? '/' : `/${page}`), page);
  assert.match(readFileSync(join(root, 'public/_headers'), 'utf8'), /^\/\*\n(?: {2}.+\n)* {2}Link: <\/llms\.txt>; rel="describedby"$/m);
});
