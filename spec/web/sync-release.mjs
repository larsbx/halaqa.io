// Offline bridge to #46. Only local policy reaches verifyReports. No fallback.
import { readFileSync } from 'node:fs';
import { readPolicy, verifyReports } from './publisher.mjs';

const { manifest, detached, policy, millis } = JSON.parse(readFileSync(0, 'utf8'));
const bytes = value => Buffer.from(value, 'base64');
const result = manifest === undefined ? readPolicy(bytes(policy), millis) :
  verifyReports(bytes(manifest), bytes(detached), bytes(policy), millis);
process.stdout.write(JSON.stringify(result));
