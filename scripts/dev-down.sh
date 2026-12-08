#!/usr/bin/env bash
# Stop the stack and remove its containers, network and volumes.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
cd "$ROOT"
load_env
dc down -v --remove-orphans
