import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { parseHTML } from 'linkedom';
import { build } from '../spec/web/generate.mjs';
import { selection, revision } from '../spec/web/claims.mjs';

const read = path => readFileSync(new URL('../' + path, import.meta.url), 'utf8');
const sha = text => createHash('sha256').update(text).digest('hex');
const id = value => 'sha256:' + sha(JSON.stringify(value));
const profile = JSON.parse(read('public/halaqa.json'));
const { documents, reports } = profile;
const local = url => 'public' + (new URL(url).pathname === '/' ? '/index.html' : new URL(url).pathname);
const articles = new Map(documents.map(doc => [local(doc.url), parseHTML(read(local(doc.url))).document]));
const page = url => articles.get(local(url));

test('checked-in web profile matches a clean generation', () => {
  const files = build();
  assert.equal(files.size, 6);
  for (const [name, output] of files) assert.equal(read('public/' + name), output, 'run npm run profile for ' + name);
});

test('discovery and Markdown are reachable from every English article', () => {
  const index = read('public/llms.txt');
  assert.ok(index.startsWith('# Halaqa\n\n> '));
  assert.ok(index.includes('(/halaqa.json)'));
  assert.equal(documents.length, 4);
  for (const doc of documents) {
    const html = page(doc.url);
    const link = rel => new URL(html.querySelector('link[rel=' + rel + ']').getAttribute('href'), doc.url).href;
    assert.equal(link('alternate'), doc.markdown);
    assert.equal(link('describedby'), profile.discovery);
    assert.ok(index.includes('](' + new URL(doc.markdown).pathname + ')'));
    const body = read(local(doc.markdown));
    assert.equal(sha(read(local(doc.url))), doc.sha256);
    assert.equal(sha(body), doc.markdownSha256);
    assert.match(body, /^# .+/m);
    assert.match(body, /\| --- \|/);
    assert.doesNotMatch(body, /<script|<form|\/api\/signup|\/signup\/manage|\[object Object\]/);
    if (doc.url !== profile.site) assert.match(body, /Research draft for specialist review/);
    assert.ok(reports.some(r => r.source.url.split('#')[0] === doc.url));
  }
  for (const body of [index, ...documents.map(doc => read(local(doc.markdown)))]) {
    for (const [, href] of body.matchAll(/\]\(([^)]+)\)/g)) {
      const url = new URL(href, profile.site);
      if (url.origin !== 'https://halaqa.io') continue;
      assert.ok(read(local(url)).length, href);
      if (url.hash) assert.ok(page(url).getElementById(url.hash.slice(1)), href);
    }
  }
});

test('each unsigned report binds a distinct scoped claim, exact passage and pinned Lean citations', () => {
  assert.equal(profile.status, 'unsigned-research-draft');
  assert.equal(reports.length, 12);
  assert.equal(new Set(reports.map(r => r.claimId)).size, reports.length);
  for (const { id: reportId, ...record } of reports) {
    const { claim, claimId, source, evidence } = record;
    assert.deepEqual(Object.keys(record), ['claimId', 'claim', 'source', 'evidence']);
    assert.equal(id(record), reportId);
    assert.equal(id(claim), claimId);
    assert.equal(sha(read(local(source.url))), source.sha256);
    const anchor = new URL(source.url).hash;
    const passages = page(source.url).querySelectorAll(anchor);
    assert.equal(passages.length, 1);
    assert.ok(passages[0].textContent.includes(claim.statement), anchor);
    assert.ok(claim.scope && evidence.length);
    for (const item of evidence) {
      const prefix = 'https://github.com/larsbx/halaqa.io/blob/' + revision + '/';
      assert.ok(item.url.startsWith(prefix));
      const [path, line] = item.url.slice(prefix.length).split('#L');
      const lean = read(path);
      assert.equal(sha(lean), item.sha256);
      assert.ok(lean.split('\n')[Number(line) - 1].startsWith('theorem ' + item.declaration + ' '));
    }
  }
});

test('missing or ambiguous passages and missing or changed evidence stop generation', () => {
  const change = (from, to) => path => read(path).replace(from, to);
  assert.throws(() => build(change('id="claim-gate"', '')), /Missing passage gate/);
  assert.throws(() => build(change('id="claim-gate"', 'id="claim-context"')), /Duplicate/);
  assert.throws(() => build(change('In individual mode it requires', 'It requires')), /In individual mode/);
  assert.throws(() => build(change('theorem support_congr', 'theorem modified')), /evidence pin/);
  const changed = { ...selection.context, theorems: ['missing_lemma'] };
  assert.throws(() => build(read, { ...selection, context: changed }), /missing_lemma/);
});

test('source edits change the report, while only the affected claim gets a new identity', () => {
  const changed = build(path => read(path).replace('Same context and same reports', 'Changed statement'));
  const next = JSON.parse(changed.get('halaqa.json')).reports;
  assert.notEqual(next[0].claimId, reports[0].claimId);
  assert.notEqual(next[1].id, reports[1].id);
  assert.equal(next[1].claimId, reports[1].claimId);
  assert.deepEqual(next.at(-1), reports.at(-1));
});
