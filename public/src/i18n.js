// Translation. English is the source text and the key: a catalogue maps each English
// message to its translation, and a missing entry falls back to English.
//   {name}       a value filled in later
//   <0>…</0>     the first child element of the translated one, <1> the second, …
//   context|Text the same English word where it needs a different translation

export const LANGUAGES = {
  en: 'English', ar: 'العربية', bn: 'বাংলা', fr: 'Français', hi: 'हिन्दी', id: 'Bahasa Indonesia', tr: 'Türkçe', ur: 'اردو',
};
export const known = lang => (Object.hasOwn(LANGUAGES, lang) ? lang : 'en');
export const direction = lang => (['ar', 'ur'].includes(lang) ? 'rtl' : 'ltr');

export const translator = (catalogue = {}) => (key, values = {}) =>
  (catalogue[key] ?? key.replace(/^\w+\|/, '')).replace(/\{(\w+)\}/g, (_, name) => values[name]);

// Page ------------------------------------------------------------------------
const SKIP = 'script, noscript, [translate=no]';
const ATTRIBUTES = ['aria-label', 'data-label'];
const tidy = text => text.replace(/\s+/g, ' ');

// A unit is the outermost element holding text of its own.
const units = el => {
  if (el.matches(SKIP)) return [];
  return [...el.childNodes].some(n => n.nodeType === 3 && n.data.trim()) ? [el] : [...el.children].flatMap(units);
};
const template = el => [...el.childNodes].filter(n => n.nodeType !== 8)
  .map(n => (n.nodeType === 3 ? tidy(n.data) : `<${[...el.children].indexOf(n)}>${template(n)}</${[...el.children].indexOf(n)}>`)).join('');
// 'a <0>b <0>c</0></0>' → ['a ', [0, 'b <0>c</0>'], '']: the outermost elements only.
const pieces = message => {
  const found = [];
  let [depth, start] = [0, 0];
  for (const { 0: tag, 1: closing, 2: index, index: at } of message.matchAll(/<(\/?)(\d+)>/g)) {
    if (!closing && depth++) continue;
    if (closing && --depth) continue;
    found.push(closing ? [index, message.slice(start, at)] : message.slice(start, at));
    start = at + tag.length;
  }
  return [...found, message.slice(start)];
};
const fill = (el, message) => {
  const children = [...el.children];
  el.replaceChildren(...pieces(message).map(piece => (piece.pop ? fill(children[piece[0]], piece[1]) : piece)).filter(piece => piece !== ''));
  return el;
};

// Every message on the page, each with the way to replace it.
export const messages = document => [
  ...units(document.body).map(el => ({
    key: (el.dataset.context ? `${el.dataset.context}|` : '') + template(el).trim(),
    set: message => fill(el, message),
    keepEnglish: () => { el.setAttribute('lang', 'en'); el.setAttribute('dir', 'ltr'); },
  })),
  ...[['meta[name=description]', 'content'], ...ATTRIBUTES.map(name => [`[${name}]`, name])].flatMap(([selector, name]) =>
    [...document.querySelectorAll(selector)].filter(el => !el.closest(SKIP))
      .map(el => ({ key: el.getAttribute(name), set: message => el.setAttribute(name, message) }))),
];
// A message `missing` from the catalogue stays in English, and says so to the browser.
export const translatePage = (document, t, missing = () => false) => messages(document).forEach(({ key, set, keepEnglish }) =>
  (missing(key) ? keepEnglish?.() : set(t(key))));
