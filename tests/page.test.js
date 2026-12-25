import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';

const read = path => readFileSync(new URL(`../public/${path}`, import.meta.url), 'utf8');
const html = read('index.html');
const matches = (text, re) => [...text.matchAll(re)].map(m => m[1]);

test('every in-page link has a target', () => {
  const ids = new Set(matches(html, /\bid="([^"]+)"/g));
  for (const id of matches(html, /href="#([^"]+)"/g)) assert.ok(ids.has(id), `#${id}`);
});

test('every local asset exists and nothing loads from another origin', () => {
  const loaded = [
    ...matches(html, /<(?:link|script|img)\b[^>]*?(?:href|src)="([^"]+)"/g),
    ...matches(read('styles.css'), /url\(([^)]+)\)/g),
  ];
  assert.ok(loaded.length > 4);
  for (const path of loaded) {
    assert.doesNotMatch(path, /^(https?:)?\/\//);
    assert.ok(existsSync(new URL(`../public/${path}`, import.meta.url)), path);
  }
});

test('page.js finds every module and element it uses', () => {
  const script = read('src/page.js');
  for (const path of matches(script, /from '\.\/([^']+)'/g)) assert.ok(existsSync(new URL(`../public/src/${path}`, import.meta.url)), path);
  const ids = new Set(matches(html, /\bid="([^"]+)"/g));
  for (const id of matches(script, /\$\('([^']+)'\)/g)) assert.ok(ids.has(id), `#${id}`);
});

test('sources in private repositories are cited, not linked', () => {
  assert.doesNotMatch(html, /href="https:\/\/github\.com\/larsbx\/usul-al-fiqh/);
});
