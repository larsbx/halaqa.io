import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { parseHTML } from 'linkedom';
import { modules, revision, selection } from './claims.mjs';
import { compact, markdown } from './markdown.mjs';

const root = join(import.meta.dirname, '../..');
const read = path => readFileSync(join(root, path), 'utf8');
const digest = text => createHash('sha256').update(text).digest('hex');
const site = 'https://halaqa.io/';
const pages = ['index', 'objective-intake', 'mathematics-and-fiqh', 'protocol-verification'];

function unique(matches, name) {
  if (matches.length !== 1) throw Error('Expected exactly one ' + name);
  return matches[0];
}

function evidenceFor({ module, theorems }, load) {
  const path = 'formal/' + module + '.lean';
  const source = load(path);
  const sha256 = digest(source);
  if (sha256 !== modules[module]) throw Error('Review evidence pin for ' + path);
  const lines = source.split('\n');
  if (!theorems.length) throw Error('Missing evidence for ' + module);
  return theorems.map(declaration => {
    const line = unique(lines.flatMap((text, i) =>
      text.startsWith('theorem ' + declaration + ' ') ? [i + 1] : []), declaration);
    const url = 'https://github.com/larsbx/halaqa.io/blob/' + revision + '/' + path + '#L' + line;
    return { kind: 'lean-model-source', declaration, url, sha256 };
  });
}

function extract(el, { scope, sentence }) {
  if (el.localName === 'tr') {
    const [topic, question, answer] = [...el.children].map(cell => compact(cell.textContent));
    return { scope, topic, question, statement: answer };
  }
  const text = compact(el.textContent);
  const statement = sentence
    ? unique(text.split(/(?<=\.) /).filter(s => s.startsWith(sentence)), sentence)
    : text;
  return { scope, statement };
}

export function build(load = read, catalog = selection) {
  const files = new Map();
  const documents = [];
  const reports = [];
  const seen = new Set();
  for (const name of pages) {
    const html = load('public/' + name + '.html');
    const { document } = parseHTML(html);
    const main = unique(document.querySelectorAll('main'), name + ' article');
    const url = site + (name === 'index' ? '' : name + '.html');
    const filename = name + '.md';
    const body = markdown(main, url);
    files.set(filename, body);
    const title = document.querySelector('title').textContent.split(' · ')[0];
    const description = document.querySelector('meta[name=description]').getAttribute('content');
    documents.push({ title, description, url, sha256: digest(html), markdown: site + filename, markdownSha256: digest(body) });

    for (const el of main.querySelectorAll('[id^="claim-"]')) {
      const key = el.id.slice('claim-'.length);
      if (seen.has(key) || !Object.hasOwn(catalog, key)) throw Error('Duplicate or unknown claim ' + key);
      seen.add(key);
      const entry = catalog[key];
      const claim = extract(el, entry);
      if (!claim.statement || !claim.scope) throw Error('Incomplete claim ' + key);
      const claimId = 'sha256:' + digest(JSON.stringify(claim));
      const source = { url: url + '#' + el.id, sha256: digest(html), language: 'en' };
      const record = { claimId, claim, source, evidence: evidenceFor(entry, load) };
      reports.push({ id: 'sha256:' + digest(JSON.stringify(record)), ...record });
    }
  }
  for (const key of Object.keys(catalog)) if (!seen.has(key)) throw Error('Missing passage ' + key);

  const profile = {
    profile: 'halaqa.web/0.1', status: 'unsigned-research-draft', site,
    coverage: 'Selected model claims. Evidence links identify source code only. No verification receipt, ruling or grant.',
    discovery: site + 'llms.txt', documents, reports,
  };
  files.set('halaqa.json', JSON.stringify(profile, null, 2) + '\n');
  files.set('llms.txt', [
    '# ' + documents[0].title, '', '> ' + documents[0].description, '',
    'This is a proposed design. The research drafts compare models and issue no rulings.', '',
    '## English pages', '',
    ...documents.map(doc => '- [' + doc.title + '](' + doc.markdown + '): ' + doc.description),
    '', '## Draft resources', '',
    '- [Objective intake standard](' + site + 'standards/objective-intake-0.1.md)',
    '- [Halaqa Web Profile 0.1](' + site + 'halaqa.json): ' + profile.coverage, '',
  ].join('\n'));
  return files;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  for (const [name, text] of build()) writeFileSync(join(root, 'public', name), text);
}
