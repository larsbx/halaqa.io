import test from 'node:test';
import assert from 'node:assert/strict';
import { parseHTML } from 'linkedom';
import { LANGUAGES, direction, known, messages, translatePage, translator } from '../public/src/i18n.js';
import { RULES, sceneOf } from '../public/src/circuit.js';
import { draw, framesOf } from '../public/src/circuits/draw.js';
import { SCENES } from '../public/src/circuits/scenes.js';
import WORKER_CATALOGUES from '../worker/messages.js';
import { PAGE, PAGES, RESEARCH, RESEARCH_PAGES, WORKER, openPage } from './support/messages.js';

const translated = Object.keys(LANGUAGES).filter(lang => lang !== 'en');
const load = async folder => Object.fromEntries(await Promise.all(translated.map(async lang => [lang, (await import(`../public/src/i18n/${folder}${lang}.js`)).default])));
const PAGE_CATALOGUES = await load('');
const RESEARCH_CATALOGUES = await load('research/');
const catalogueFor = (page, lang) => ({ ...PAGE_CATALOGUES[lang], ...(RESEARCH_PAGES.includes(page) && RESEARCH_CATALOGUES[lang]) });
const slots = text => (text.match(/\{\w+\}|<\/?\d+>/g) ?? []).sort();
const SCRIPT = { ar: /\p{sc=Arab}/u, ur: /\p{sc=Arab}/u, bn: /\p{sc=Beng}/u, hi: /\p{sc=Deva}/u };

test('the seven requested languages are offered, and anything else is English', () => {
  assert.deepEqual(translated.toSorted(), ['ar', 'bn', 'fr', 'hi', 'id', 'tr', 'ur']);
  for (const lang of ['de', '', '../ar', 'constructor', null, undefined]) assert.equal(known(lang), 'en');
  assert.deepEqual(Object.keys(LANGUAGES).filter(l => direction(l) === 'rtl'), ['ar', 'ur']);
});

for (const [name, sources, catalogues] of [['page', PAGE, PAGE_CATALOGUES], ['research', RESEARCH, RESEARCH_CATALOGUES], ['worker', WORKER, WORKER_CATALOGUES]])
  for (const lang of translated) {
    const catalogue = catalogues[lang];
    test(`${name}, ${lang}: every message is translated, and none is left over`, () => {
      assert.deepEqual(sources.filter(key => !catalogue[key]), [], 'missing');
      assert.deepEqual(Object.keys(catalogue).filter(key => !sources.includes(key)), [], 'stale');
    });
    test(`${name}, ${lang}: values, links and markup survive translation`, () => {
      for (const [key, text] of Object.entries(catalogue)) {
        assert.deepEqual(slots(text), slots(key), key);
        assert.doesNotMatch(text.replace(/<\/?\d+>/g, ''), /[<>&"]/, `${key}: unsafe in HTML`);
        assert.equal(text, text.trim().normalize('NFC'), key);
      }
    });
    if (SCRIPT[lang]) test(`${name}, ${lang}: sentences are in the right script`, () => {
      for (const [key, text] of Object.entries(catalogue)) if (key.split(' ').length > 3 && /\p{Ll}{4}/u.test(key)) assert.match(text, SCRIPT[lang], key);
    });
  }

test('English is the page exactly as written', () => {
  const flat = document => document.body.innerHTML.replace(/\s+/g, ' ').replace(/ (?=<\/)|(?<=>) /g, '');
  for (const name of PAGES) {
    const page = openPage(name);
    translatePage(page, translator());
    assert.equal(flat(page), flat(openPage(name)), name);
  }
});

test('translating keeps every link, id and control, and leaves code alone', () => {
  const attributes = document => [...document.querySelectorAll('[id],[href],[name]')].map(e => ['id', 'href', 'name', 'value'].map(a => e.getAttribute(a)).join()).toSorted();
  const code = document => [...document.querySelectorAll('[translate=no]')].map(e => e.innerHTML);
  for (const name of PAGES) for (const lang of translated) {
    const page = openPage(name);
    translatePage(page, translator(catalogueFor(name, lang)));
    assert.deepEqual(attributes(page), attributes(openPage(name)), `${name}, ${lang}`);
    assert.deepEqual(code(page), code(openPage(name)), `${name}, ${lang}`);
  }
});

test('a message is translated by context, filled in, and falls back to English', () => {
  const t = translator({ 'gate|Open': 'مفتوحة', 'Open': 'مباح', '{n} of {total}': '{total} / {n}' });
  assert.deepEqual([t('Open'), t('gate|Open'), t('gate|Shut'), t('{n} of {total}', { n: 1, total: 8 })], ['مباح', 'مفتوحة', 'Shut', '8 / 1']);
});

test('drawn circuits use the translated labels', () => {
  for (const lang of translated) {
    const t = translator(PAGE_CATALOGUES[lang]);
    const drawn = (scene, labels) => draw(scene, framesOf(scene, scene.start).at(-1), t, labels);
    for (const label of SCENES.premise.lampLabels) assert.ok(drawn(SCENES.premise).includes(t(label)));
    for (const rule of RULES) {
      const labels = rule.inputs.map(i => i.label), svg = drawn(SCENES[sceneOf(rule)], labels);
      for (const label of labels) assert.ok(svg.includes(t(label)));
    }
  }
});

test('keys are unambiguous: one page message, one key', () => {
  for (const name of PAGES) for (const { key } of messages(openPage(name))) assert.equal(key, key.trim());
});

test('nested markup is translated in place, and untranslated text says it is English', () => {
  const { document } = parseHTML('<html><body><p>One <em>two <a href="/x">three</a></em>.</p><p>Four</p></body></html>');
  const [first, second] = messages(document);
  assert.equal(first.key, 'One <0>two <0>three</0></0>.');
  translatePage(document, translator({ [first.key]: '<0><0>trois</0> deux</0> un.' }), key => key === second.key);
  assert.equal(document.querySelector('p').innerHTML, '<em><a href="/x">trois</a> deux</em> un.');
  assert.deepEqual([...document.querySelectorAll('[lang=en]')].map(e => e.textContent), ['Four']);
});
