// W3 research profile. A candidate public key travels with the signatures.
// Only the reader supplies recognition. No judgement or permission is returned.
import { createHash, createPublicKey, verify } from 'node:crypto';

const domain = 'halaqa.web/report-signature/0.1';
const site = 'https://halaqa.io/';
const digest = bytes => 'sha256:' + createHash('sha256').update(bytes).digest('hex');
const hash = value => digest(JSON.stringify(value));
const uint = n => Number.isSafeInteger(n) && n >= 0;
const validId = value => typeof value === 'string' && /^sha256:[0-9a-f]{64}$/.test(value);

function requireValue(ok, problem) {
  if (!ok) throw Error(problem);
}

function fields(obj, names) {
  requireValue(obj && typeof obj === 'object' && !Array.isArray(obj) &&
    Object.keys(obj).length === names.length && names.every(key => Object.hasOwn(obj, key)), 'Unexpected fields');
}

// The W2 generator defines the exact UTF-8 representation. Comparing bytes
// also refuses duplicate members, ambiguous escapes and lossy UTF-8 decoding.
export const encode = value => Buffer.from(JSON.stringify(value, null, 2) + '\n');
function decode(bytes) {
  const data = JSON.parse(bytes.toString('utf8'));
  requireValue(encode(data).equals(bytes), 'Noncanonical JSON');
  return data;
}

function snapshot(bytes) {
  const profile = decode(bytes);
  fields(profile, ['profile', 'status', 'site', 'coverage', 'discovery', 'documents', 'reports']);
  requireValue(profile.site === site && profile.profile === 'halaqa.web/0.1' &&
    profile.status === 'unsigned-research-draft', 'Wrong publication context');
  requireValue(Array.isArray(profile.reports) && profile.reports.length, 'No reports');
  const seen = new Set();
  for (const report of profile.reports) {
    fields(report, ['id', 'claimId', 'claim', 'source', 'evidence']);
    const { id, ...record } = report;
    requireValue(record.claimId === hash(record.claim) && id === hash(record), 'Changed W2 identity');
    requireValue(!seen.has(id), 'Duplicate report');
    seen.add(id);
  }
  return { manifest: digest(bytes), reports: profile.reports };
}

function publicBytes(key) {
  requireValue(key.type === 'public' && key.asymmetricKeyType === 'ed25519', 'Expected Ed25519 public key');
  return key.export({ type: 'spki', format: 'der' });
}
export const keyId = key => digest(publicBytes(key));

function binary(value, length) {
  requireValue(typeof value === 'string', 'Expected base64url');
  const bytes = Buffer.from(value, 'base64url');
  requireValue(bytes.length === length && bytes.toString('base64url') === value, 'Invalid binary encoding');
  return bytes;
}

function message(bundle, report) {
  return Buffer.from(JSON.stringify([domain, site, bundle.epoch, bundle.keyId, bundle.manifest, report]));
}

export function signReports(bytes, key, epoch, signBytes) {
  const { manifest, reports } = snapshot(bytes);
  requireValue(uint(epoch), 'Invalid epoch');
  const bundle = {
    format: domain, publisher: site, epoch, manifest,
    keyId: keyId(key), spki: publicBytes(key).toString('base64url'),
    signatures: [],
  };
  for (const report of reports) {
    const input = message(bundle, report);
    const sig = signBytes(Buffer.from(input));
    requireValue(Buffer.isBuffer(sig) && sig.length === 64 && verify(null, input, key, sig), 'Signer mismatch');
    bundle.signatures.push({ reportId: report.id, signature: sig.toString('base64url') });
  }
  return encode(bundle);
}

// Independent, locally provisioned pins. There is no trust-on-first-use or
// fallback to metadata supplied by a report, page or signature bundle.
function policyPins(policy, now) {
  fields(policy, ['publisher', 'epoch', 'keys']);
  requireValue(uint(now) && uint(policy.epoch) && typeof policy.publisher === 'string' &&
    Array.isArray(policy.keys), 'Invalid reader policy');
  const pins = new Map();
  for (const pin of policy.keys) {
    fields(pin, ['keyId', 'from', 'until', 'revoked']);
    requireValue(validId(pin.keyId) && !pins.has(pin.keyId) && uint(pin.from) &&
      uint(pin.until) && pin.from < pin.until && typeof pin.revoked === 'boolean', 'Invalid or duplicate pin');
    pins.set(pin.keyId, pin);
  }
  return pins;
}

// A local reader may receive a withdrawal before the relevant release.
export function readPolicy(bytes, now) {
  const policy = decode(bytes);
  policyPins(policy, now);
  return policy;
}

function recognition(policy, bundle, now) {
  const pins = policyPins(policy, now);
  if (policy.publisher !== site || bundle.epoch !== policy.epoch) return 'out_of_scope';
  const pin = pins.get(bundle.keyId);
  if (!pin) return 'unknown';
  if (pin.revoked) return 'revoked';
  if (now < pin.from) return 'not_yet_valid';
  if (now >= pin.until) return 'expired';
  return 'recognised';
}

export function verifyReports(bytes, detached, policyBytes, now = Date.now()) {
  const { manifest, reports } = snapshot(bytes);
  const bundle = decode(detached);
  fields(bundle, ['format', 'publisher', 'epoch', 'manifest', 'keyId', 'spki', 'signatures']);
  requireValue(bundle.format === domain && bundle.publisher === site && uint(bundle.epoch) &&
    bundle.manifest === manifest, 'Wrong signature context');
  const spki = binary(bundle.spki, 44);
  const key = createPublicKey({ key: spki, type: 'spki', format: 'der' });
  requireValue(publicBytes(key).equals(spki) && keyId(key) === bundle.keyId, 'Key mismatch');
  requireValue(Array.isArray(bundle.signatures) && bundle.signatures.length === reports.length,
    'Incomplete signature set');
  for (const [i, report] of reports.entries()) {
    const entry = bundle.signatures[i];
    fields(entry, ['reportId', 'signature']);
    requireValue(entry.reportId === report.id &&
      verify(null, message(bundle, report), key, binary(entry.signature, 64)), 'Invalid report signature');
  }
  return {
    publisher: site, keyId: bundle.keyId, epoch: bundle.epoch, manifest,
    signaturesChecked: reports.length, recognition: recognition(decode(policyBytes), bundle, now),
    authorityVerified: false,
  };
}
