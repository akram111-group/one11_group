#!/usr/bin/env bash
# The globally installed Firebase CLI currently fails under Node 25.
set -euo pipefail
if [[ "$(node -p 'process.versions.node.split(".")[0]')" -ge 25 ]]; then
  exec npx --yes --package=node@22 -- "${ONE11_FIREBASE_EXECUTABLE:-firebase}" "$@"
fi
exec "${ONE11_FIREBASE_EXECUTABLE:-firebase}" "$@"
