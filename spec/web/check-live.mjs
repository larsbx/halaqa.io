// Run from the intended release checkout. No redirects or fallback to HTML.
import { readFileSync } from 'node:fs';
import { build } from './generate.mjs';

const origin = process.argv[2] ?? 'https://halaqa.io';
const types = { md: 'text/markdown', txt: 'text/plain', json: 'application/json' };
await Promise.all([...build()].map(async ([name, generated]) => {
  const url = new URL('/' + name, origin);
  try {
    const release = readFileSync(new URL('../../public/' + name, import.meta.url));
    if (!release.equals(Buffer.from(generated))) throw Error('stale checkout');
    const response = await fetch(url, { redirect: 'manual', signal: AbortSignal.timeout(15000) });
    const type = response.headers.get('content-type')?.split(';')[0].trim().toLowerCase();
    if (response.status !== 200 || type !== types[name.split('.').at(-1)]) {
      throw Error('HTTP ' + response.status + ' ' + type);
    }
    if (!release.equals(Buffer.from(await response.arrayBuffer()))) throw Error('different bytes');
    console.log('OK', url.href, type, release.length);
  } catch (error) {
    console.error('FAIL', url.href, error.cause?.code ?? error.message);
    process.exitCode = 1;
  }
}));
