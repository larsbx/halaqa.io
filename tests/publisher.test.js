import test from 'node:test';
import assert from 'node:assert/strict';
import { generateKeyPairSync, sign } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { encode, keyId, signReports, verifyReports } from '../spec/web/publisher.mjs';

// Throwaway keys. No production trust list or private key fixture.
const publisher = 'https://halaqa.io/';
const manifest = readFileSync(new URL('../public/halaqa.json', import.meta.url));
const { publicKey, privateKey } = generateKeyPairSync('ed25519');
const next = generateKeyPairSync('ed25519');
const issue = (epoch = 4, key = publicKey, secret = privateKey) =>
  signReports(manifest, key, epoch, bytes => sign(null, bytes, secret));
const signatures = issue();
const pin = { keyId: keyId(publicKey), from: 100, until: 200, revoked: false };
const policy = (keys = [pin], epoch = 4) => encode({ publisher, epoch, keys });
const check = (bundle = signatures, pins = policy(), now = 100) => verifyReports(manifest, bundle, pins, now);
function change(bytes, edit) {
  const copy = JSON.parse(bytes);
  edit(copy);
  return encode(copy);
}

test('all W2 reports have separate signatures and no authority or judgement follows', () => {
  assert.deepEqual(issue(), signatures);
  const result = check();
  assert.equal(result.recognition, 'recognised');
  assert.equal(result.signaturesChecked, 12);
  assert.equal(result.authorityVerified, false);
  assert.ok(!('judgement' in result));
  assert.equal(new Set(JSON.parse(signatures).signatures.map(e => e.signature)).size, 12);
});

test('a valid self-asserted key stays unknown until independently pinned in this epoch', () => {
  assert.equal(check(signatures, policy([])).recognition, 'unknown');
  assert.equal(check(signatures, policy([pin], 5)).recognition, 'out_of_scope');
  assert.equal(check(signatures, change(policy(), p => p.publisher = 'https://other.example/')).recognition, 'out_of_scope');
  assert.throws(() => check(change(signatures, b => b.keys = [pin])), /Unexpected fields/);
  assert.throws(() => check(change(signatures, b => b.epoch++)), /Invalid report signature/);
  assert.throws(() => check(change(signatures, b => b.publisher += 'other')), /Wrong signature context/);
});

test('known revocation, expiry and key replacement are evaluated at read time', () => {
  assert.equal(check(signatures, policy(), 99).recognition, 'not_yet_valid');
  assert.equal(check(signatures, policy(), 199).recognition, 'recognised');
  assert.equal(check(signatures, policy(), 200).recognition, 'expired');
  const rotated = policy([{ ...pin, revoked: true }, { ...pin, keyId: keyId(next.publicKey) }]);
  assert.equal(check(signatures, rotated).recognition, 'revoked');
  assert.equal(check(issue(4, next.publicKey, next.privateKey), rotated).recognition, 'recognised');
  assert.throws(() => check(signatures, policy([pin, { ...pin, revoked: true }])), /duplicate pin/);
  for (const bad of [{ revoked: 'false' }, { until: 100 }, { from: -1 }]) {
    assert.throws(() => check(signatures, policy([{ ...pin, ...bad }])), /Invalid/);
  }
});

test('tampering with the claim, source, evidence, roster or other snapshot bytes fails closed', () => {
  for (const edit of [
    r => r.claim.statement += '!',
    r => r.source.url += 'x',
    r => r.evidence[0].declaration += 'x',
    r => r.claimId = r.id,
  ]) {
    assert.throws(() => verifyReports(change(manifest, p => edit(p.reports[0])), signatures, policy()), /identity/);
  }
  for (const edit of [p => p.coverage += 'x', p => p.reports.pop(), p => p.reports.reverse()]) {
    assert.throws(() => verifyReports(change(manifest, edit), signatures, policy()), /context/);
  }
  assert.throws(() => verifyReports(change(manifest, p => p.reports.push(p.reports[0])), signatures, policy()), /Duplicate/);
});

test('no partial success on substitution, truncation, reordering or malformed bytes', () => {
  for (const edit of [
    b => b.signatures.pop(),
    b => b.signatures.reverse(),
    b => b.signatures[1] = b.signatures[0],
    b => b.signatures.at(-1).signature = b.signatures[0].signature,
    b => b.signatures[0].signature += '=',
    b => b.spki = next.publicKey.export({ type: 'spki', format: 'der' }).toString('base64url'),
    b => b.keyId = keyId(next.publicKey),
    b => b.format += '/other',
  ]) assert.throws(() => check(change(signatures, edit)));
  assert.throws(() => check(Buffer.from(signatures.toString().replace('{', '{"epoch":4,'))), /Noncanonical/);
  assert.throws(() => check(Buffer.concat([signatures, Buffer.from(' ')])), /Noncanonical/);
  assert.throws(() => issue(4, publicKey, next.privateKey), /Signer mismatch/);
  assert.throws(() => issue(4, generateKeyPairSync('ed448').publicKey), /Expected Ed25519/);
});
