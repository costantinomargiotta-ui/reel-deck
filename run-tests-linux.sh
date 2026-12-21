#!/bin/bash
# Esegue i test di DeckCore su Linux dentro Docker (utile senza Mac).
set -e
cd "$(dirname "$0")"
docker run --rm -v "$PWD":/src -w /src swift:5.10-jammy swift test --scratch-path /tmp/build "$@"
