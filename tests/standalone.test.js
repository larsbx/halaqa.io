import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = path => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('the standalone Lean file copies its modules word for word', () => {
  const [, ...parts] = read('formal/Halaqa.lean').split(/^-- Source (\S+) at [0-9a-f]{40}\n/m);
  const copies = parts.flatMap((path, i) => (i % 2 ? [] : [{ path, text: parts[i + 1] }]));
  assert.equal(copies.length, 10);
  for (const { path, text } of copies) {
    const source = read(path).replace(/^import .*\n/gm, '').trim();
    const rest = text.trim().slice(source.length).trim();
    assert.ok(text.trim().startsWith(source), path);
    assert.match(rest, /^(#print axioms \S+\s*)*$/, `${path}: only axiom checks may follow`);
  }
});
