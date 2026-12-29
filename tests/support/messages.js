// Every English message the site can show, collected from the page, the models and the code.
import { readFileSync, readdirSync } from 'node:fs';
import { parseHTML } from 'linkedom';
import { messages } from '../../public/src/i18n.js';
import { ACTS, EVENTS, REPORT_CONDITIONS, ROUTE_CONDITIONS, after, resolve } from '../../public/src/report.js';
import { MEANING, REASON, RULES, sceneOf } from '../../public/src/circuit.js';
import { EVIDENCE } from '../../public/src/circuits/play.js';
import { SCENES } from '../../public/src/circuits/scenes.js';
import { LISTS, parseSignup } from '../../worker/signups.js';

const read = path => readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8');
const unique = list => [...new Set(list)];
const literals = path => [...read(path).matchAll(/\bt\('([^']+)'/g)].map(m => m[1]);
const labels = list => list.map(({ label }) => label);

// The scenes the home page mounts. A page that mounts another adds it here, and then needs its words translated.
const MOUNTED = [SCENES.premise, ...RULES.map(rule => SCENES[sceneOf(rule)])];
const CONDITIONS = [...ROUTE_CONDITIONS, ...REPORT_CONDITIONS];

export const PAGES = readdirSync(new URL('../../public/', import.meta.url)).filter(name => name.endsWith('.html'));
export const RESEARCH_PAGES = PAGES.filter(name => name !== 'index.html');
export const openPage = (name = 'index.html') => parseHTML(read(`public/${name}`)).document;

const reports = Array.from({ length: 2 ** EVENTS.length }, (_, mask) => after(new Set(EVENTS.filter((_, i) => mask >> i & 1).map(e => e.id))));

export const PAGE = unique([
  ...messages(openPage()).map(m => m.key),
  ...literals('public/src/shell.js'), ...literals('public/src/page.js'), ...literals('public/src/circuits/draw.js'), ...literals('public/src/circuits/play.js'),
  ...MOUNTED.flatMap(s => [...s.lampLabels, ...(s.offLabels ?? []), ...s.groups.flatMap(g => g.names)]), ...labels(SCENES.premise.groups),
  ...EVIDENCE.map(([name]) => name),
  ...labels([...ACTS, ...EVENTS, ...CONDITIONS, ...RULES, ...RULES.flatMap(r => r.inputs)]),
  ...CONDITIONS.flatMap(c => [c.refuted, c.unresolved]),
  ...RULES.flatMap(r => [r.result, r.note]),
  ...Object.values(REASON), ...Object.values(MEANING),
  ...reports.flatMap(r => [r.content, r.when, r.where, ...r.routes.flatMap(({ trail }) => trail).filter(step => step !== '?'), ...r.qualifiers.flatMap(q => [q.value, q.issuer])]),
  ...reports.flatMap(r => ACTS.flatMap(({ id }) => { const { stamp, why } = resolve(r, id); return [stamp, why]; })),
]);

// What the research pages add to the messages they share with the home page.
export const RESEARCH = unique(RESEARCH_PAGES.flatMap(name => messages(openPage(name)).map(m => m.key))).filter(key => !PAGE.includes(key));

const form = fields => { const f = new FormData(); fields.forEach(([k, v]) => f.append(k, v)); return f; };
export const WORKER = unique([
  ...literals('worker/index.js'),
  ...Object.values(LISTS), Object.values(LISTS).join(' and '),
  parseSignup(form([])).error, parseSignup(form([['email', 'a@b.co']])).error,
]);
