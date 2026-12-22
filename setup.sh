#!/usr/bin/env bash
# One-command setup for the Incident Copilot lab:
#   1. wait for Kubernetes to be available
#   2. install CAIPE with RAG (src/setup/caipe.sh)
#   3. deploy the LedgerLite sample app and the MCP servers (src/apps/deploy.sh)
# Safe to run again: finished work is skipped.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/live.sh"

say "Incident Copilot lab setup. Allow about 20 minutes. You can read the next section while it runs."
wait_for_kubectl
bash "$ROOT/setup/caipe.sh"
bash "$ROOT/apps/deploy.sh"
say "Setup finished. Open the CAIPE URL printed above and continue with the lab."
