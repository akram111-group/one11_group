#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
for environment in dev staging prod; do
  if [[ ! -f "env/$environment.env" ]]; then
    cp env/example.env "env/$environment.env"
  fi
done
if [[ "$(uname -s)" == Darwin ]]; then
  ruby scripts/setup_ios_flavors.rb
fi
flutter pub get
./scripts/generate.sh
