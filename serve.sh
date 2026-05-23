#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
echo "→ open http://localhost:8000"
exec python3 -m http.server 8000
