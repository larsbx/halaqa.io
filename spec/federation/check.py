"""Check both reference decoders against their vectors. Needs an OpenSSL with Ed25519."""

import json
from pathlib import Path

import halaqa_federation_draft as unsigned
import halaqa_federation_signed_draft as signed

HERE = Path(__file__).parent

print(json.dumps([
    unsigned.check_corpus(HERE / "vectors.json"),
    signed.check_corpus(HERE / "signed-vectors.json"),
], indent=2))
