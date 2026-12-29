import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { PAGES, RESEARCH_PAGES, openPage } from './support/messages.js';

const script = name => readFileSync(new URL(name.replace(/^\/?/, '../public/'), import.meta.url), 'utf8');

test('every page has the settings, languages, theme and dithered backdrops', () => {
  assert.deepEqual(PAGES.toSorted(), ['index.html', 'mathematics-and-fiqh.html', 'objective-intake.html', 'protocol-verification.html']);
  for (const name of PAGES) {
    const page = openPage(name);
    const entry = page.querySelector('script[type=module]').getAttribute('src');
    assert.match(script(entry), /from '\.\/shell\.js'|import '\.\/shell\.js'/, `${name}: shell`);
    assert.ok(page.querySelector('script[src$="src/prefs.js"]'), `${name}: saved choices before first paint`);
    assert.equal(page.querySelectorAll('header .tools').length, 1, `${name}: place for Settings`);
    assert.ok(page.querySelector('#draft[hidden]'), `${name}: draft translation notice`);
    for (const id of ['sky', 'spheres']) {
      assert.equal(page.getElementById(id)?.localName, 'canvas', `${name}: #${id}`);
      assert.match(script(entry), new RegExp(`'${id}'`), `${name}: #${id} is painted`);
    }
  }
});

test('the home page and the research pages link to each other', () => {
  const links = name => new Set([...openPage(name).querySelectorAll('a[href^="/"]')].map(a => a.getAttribute('href')));
  for (const name of RESEARCH_PAGES) {
    assert.ok(links('index.html').has(`/${name}`), name);
    assert.ok(links(name).has('/'), name);
    for (const other of RESEARCH_PAGES) if (other !== name) assert.ok(links(name).has(`/${other}`), `${name} → ${other}`);
  }
});
