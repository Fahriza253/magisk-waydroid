#!/usr/bin/env bash
#####################################################################
# Host installer: Live setup phase (Waydroid container)
#####################################################################
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
exec "$ROOT/build.py" -v waydroid-live "$@"