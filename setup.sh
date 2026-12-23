#!/usr/bin/env bash
# One-command setup for the Incident Copilot lab:
#   1. wait for Kubernetes to be available
#   2. install CAIPE, RAG off (setup/caipe.sh)
#   3. deploy the LedgerLite sample app and the MCP servers (apps/deploy.sh)
#   4. save the endpoints as environment variables and print them
# Quiet on purpose: details go to ~/src/caipe-setup.log and ~/src/incident-lab-apps.log.
# Safe to run again: finished work is skipped.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/live.sh"
source "$ROOT/lib/summary.sh"

mkdir -p "$HOME/src"
touch "$HOME/src/caipe-setup.log"   # so that tail -f works from the first second
cat <<EOF

🚀 Incident Copilot lab setup started. Allow about 10 minutes. Leave this tab running.

📜 To see how each CAIPE component is deployed in the cluster, open a NEW terminal tab and run:

    tail -f $HOME/src/caipe-setup.log

EOF
wait_for_kubectl
bash "$ROOT/setup/caipe.sh"
bash "$ROOT/apps/deploy.sh"
save_lab_env
print_lab_urls
