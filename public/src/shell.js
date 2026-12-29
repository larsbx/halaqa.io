// What every page shares: its language, its theme and the Settings panel in the header.
// <html data-catalogue="research"> adds that folder's messages to the home page's.
import { LANGUAGES, direction, known, translatePage, translator } from './i18n.js';

const root = document.documentElement;
const wanted = known(root.dataset.want);
const load = path => import(path).then(m => m.default, () => null);
const folders = ['', ...(root.dataset.catalogue ? [`${root.dataset.catalogue}/`] : [])];
const loaded = wanted === 'en' ? [null] : await Promise.all(folders.map(folder => load(`./i18n/${folder}${wanted}.js`)));
const catalogue = loaded[0] && Object.assign({}, ...loaded);

export const lang = catalogue ? wanted : 'en';
export const t = translator(catalogue ?? {});

Object.assign(root, { lang, dir: direction(lang) });
if (catalogue) translatePage(document, t, key => !Object.hasOwn(catalogue, key));
document.getElementById('draft').hidden = lang === 'en';
delete root.dataset.translating;

// A language chosen in the address lasts for the visit, so links within the site carry it.
if (new URLSearchParams(location.search).has('lang')) {
  for (const a of document.querySelectorAll('a[href^="/"]:not([download])')) {
    const url = new URL(a.href);
    url.searchParams.set('lang', lang);
    a.href = url.href;
  }
}

// Settings -------------------------------------------------------------------
const save = (key, value) => { try { localStorage.setItem(key, value); } catch { /* storage is off: applies to this visit */ } };
const THEMES = [['', t('Same as my device')], ['light', t('Light')], ['dark', t('Dark')]];

document.querySelector('.tools').insertAdjacentHTML('afterbegin',
  `<button class="chip" type="button" popovertarget="settings">${t('Settings')}</button>`);
document.querySelector('header').insertAdjacentHTML('afterend', `
<div class="window settings" id="settings" popover role="dialog" aria-label="${t('Settings')}">
  <h3>${t('Settings')}</h3>
  <fieldset id="theme"><legend>${t('Theme')}</legend>${THEMES.map(([value, label]) =>
    `<label><input type="radio" name="theme" value="${value}"${value === (root.dataset.theme ?? '') ? ' checked' : ''}><span>${label}</span></label>`).join('')}</fieldset>
  <label for="language">${t('Language')}</label>
  <select id="language">${Object.entries(LANGUAGES).map(([id, name]) =>
    `<option value="${id}" lang="${id}"${id === lang ? ' selected' : ''}>${name}</option>`).join('')}</select>
  <p>${t('Translations are drafts awaiting review by native speakers. Where they differ, the English text is the reference.')}</p>
</div>`);
document.getElementById('theme').addEventListener('change', ({ target }) => {
  save('theme', target.value);
  root.dataset.theme = target.value;
});
document.getElementById('language').addEventListener('change', ({ target }) => {
  save('lang', target.value);
  const url = new URL(location.href);
  url.searchParams.set('lang', target.value);
  history.replaceState(null, '', url);
  location.reload();
});
