import { execFileSync } from 'node:child_process';
import { createPublicKey } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { build } from './generate.mjs';
import { keyId, signReports, verifyReports } from './publisher.mjs';

const [command, ...args] = process.argv.slice(2);
function readPublic(path) {
  return createPublicKey({ key: readFileSync(path), type: 'spki', format: 'der' });
}

try {
  if (command === 'id' && args.length === 1) {
    console.log(keyId(readPublic(args[0])));
  } else if (command === 'sign' && args.length === 3) {
    const [path, epoch, signer] = args;
    if (!/^(0|[1-9][0-9]*)$/.test(epoch)) throw Error('Invalid epoch');
    const publicKey = readPublic(path);
    const manifest = Buffer.from(build().get('halaqa.json'));
    if (!readFileSync(new URL('../../public/halaqa.json', import.meta.url)).equals(manifest)) {
      throw Error('Stale local manifest');
    }
    const detached = signReports(manifest, publicKey, Number(epoch), input =>
      execFileSync(signer, [], { input, maxBuffer: 4096, timeout: 30000, stdio: ['pipe', 'pipe', 'ignore'] }));
    process.stdout.write(detached);
  } else if (command === 'verify' && args.length === 3) {
    const result = verifyReports(...args.map(path => readFileSync(path)));
    console.log(JSON.stringify(result));
    if (result.recognition !== 'recognised') process.exitCode = 2;
  } else {
    throw Error('Use id PUBLIC.der | sign PUBLIC.der EPOCH SIGNER | verify MANIFEST SIGNATURES READER_POLICY');
  }
} catch (error) {
  console.error(error instanceof SyntaxError ? 'Invalid JSON' : error.message);
  process.exitCode = 1;
}
