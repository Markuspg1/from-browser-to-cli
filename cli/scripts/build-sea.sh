#!/usr/bin/env bash
# Node SEA build: bundle (done by `npm run build`) -> blob -> inject into a Node binary.
# Produces dist/tempo for the current OS. Run per-OS (or in CI matrix) for releases.
set -euo pipefail
cd "$(dirname "$0")/.."

node --experimental-sea-config sea-config.json

cp "$(command -v node)" dist/tempo

if [[ "$(uname)" == "Darwin" ]]; then
  codesign --remove-signature dist/tempo
fi

npx postject dist/tempo NODE_SEA_BLOB dist/sea-prep.blob \
  --sentinel-fuse NODE_SEA_FUSE_fce680ab2cc467b6e072b8b5df1996b2

if [[ "$(uname)" == "Darwin" ]]; then
  codesign --sign - dist/tempo
fi

echo "✓ dist/tempo — single binary, no Node install required on the target machine"
