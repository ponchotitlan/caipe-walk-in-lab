#!/usr/bin/env bash
# Deploy the Incident Copilot lab workloads on top of a prepared CAIPE environment:
#   - LedgerLite sample app (namespace ledgerlite), with a planted fault in checkout-api v1.4.0
#   - k8s-readonly and github-issues MCP servers (namespace incident-lab)
# Run from a clone of the lab repository; it uses the files next to it. Nothing is built or pushed:
# workloads run on stock images with code mounted from ConfigMaps. Safe to run again.
set -euo pipefail

APPS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SEED_DIR="$APPS_DIR/../seed"
source "$APPS_DIR/../lib/live.sh"
K8S="$APPS_DIR/k8s"
WORK_DIR="$HOME/src"
BIN_DIR="$HOME/.local/bin"
mkdir -p "$WORK_DIR" "$BIN_DIR"
LOG_FILE="$WORK_DIR/incident-lab-apps.log"
: > "$LOG_FILE"
CURRENT_STAGE='Starting'
progress() {
  CURRENT_STAGE="$*"
  printf '\n%s\n' "$CURRENT_STAGE" | tee -a "$LOG_FILE"
}
run_logged() (
  heartbeat_pid=''
  trap 'if [[ -n "$heartbeat_pid" ]]; then kill "$heartbeat_pid" 2>/dev/null || true; wait "$heartbeat_pid" 2>/dev/null || true; fi' EXIT
  (
    while sleep 30 >/dev/null 2>&1; do
      printf '  Still working: %s\n' "$CURRENT_STAGE"
    done
  ) &
  heartbeat_pid=$!
  "$@" >> "$LOG_FILE" 2>&1 || report_failure
)
report_failure() {
  local status=$?
  printf '\nSetup failed during: %s\nRecent log output:\n' "$CURRENT_STAGE" >&2
  tail -n 8 "$LOG_FILE" >&2
  printf '\nFull log: %s\nResolve the error, then rerun this command; it is safe to run again.\n' "$LOG_FILE" >&2
  exit "$status"
}
trap report_failure ERR

cm() { # cm <namespace> <name> <key=path>...: create or update a ConfigMap from files
  local ns=$1 name=$2; shift 2
  local args=(); for f in "$@"; do args+=(--from-file="$f"); done
  kubectl create configmap "$name" -n "$ns" "${args[@]}" --dry-run=client -o yaml | kubectl apply -f -
}
rbac_proof() {
  local sa=system:serviceaccount:incident-lab:copilot-readonly check
  for check in "list pods" "get pods/log" "list events" "list replicasets.apps"; do
    [[ $(kubectl auth can-i $check -n ledgerlite --as="$sa") == yes ]] || { echo "Expected the read-only account to be allowed: $check" >&2; return 1; }
  done
  for check in "delete pods" "create deployments.apps" "patch deployments.apps" "get secrets" "create pods/exec"; do
    [[ $(kubectl auth can-i $check -n ledgerlite --as="$sa") == no ]] || { echo "Expected the read-only account to be denied: $check" >&2; return 1; }
  done
  echo "RBAC proof passed: copilot-readonly can only get and list."
}

progress 'Deploying the LedgerLite app and the MCP servers. Allow up to 5 minutes.'
progress '[1/4] Waiting for the cluster...'
wait_for_kubectl
trap 'stop_watch' EXIT
start_watch ledgerlite incident-lab

progress '[2/4] Starting the LedgerLite sample app...'
run_logged kubectl apply -f "$K8S/namespaces.yaml"
run_logged cm ledgerlite payments-gateway-src "app.py=$APPS_DIR/ledgerlite/payments-gateway.py"
run_logged cm ledgerlite checkout-api-src "app.py=$APPS_DIR/ledgerlite/checkout-api.py"
run_logged cm ledgerlite web-frontend-src "app.py=$APPS_DIR/ledgerlite/web-frontend.py" "index.html=$APPS_DIR/ledgerlite/index.html"
run_logged kubectl apply -f "$K8S/postgres.yaml" -f "$K8S/payments-gateway.yaml" -f "$K8S/web-frontend.yaml" -f "$K8S/checkout-api.service.yaml"
run_logged kubectl -n ledgerlite rollout status deploy/postgres deploy/payments-gateway deploy/web-frontend --timeout=300s

progress '[3/4] Starting the MCP servers (k8s-readonly, github-issues)...'
run_logged cm incident-lab github-issues-mcp-src "server.py=$APPS_DIR/mcp/server.py" "issues.json=$SEED_DIR/issues.json"
run_logged kubectl apply -f "$K8S/mcp-servers.yaml"
run_logged kubectl -n incident-lab rollout status deploy/k8s-readonly-mcp deploy/github-issues-mcp --timeout=300s
run_logged rbac_proof

progress '[4/4] Planting the fault and starting traffic...'
for helper in "$APPS_DIR"/bin/*; do ln -sf "$helper" "$BIN_DIR/$(basename "$helper")"; done
chmod +x "$APPS_DIR"/bin/*
export PATH="$BIN_DIR:$PATH"
grep -qsF 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" ||
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
run_logged reset-fault
run_logged traffic

printf '\nLab workloads are ready.\n  LedgerLite:      namespace ledgerlite (checkout-api v1.4.0 is broken on purpose)\n  MCP endpoints:   http://k8s-readonly-mcp.incident-lab.svc:8000/mcp\n                   http://github-issues-mcp.incident-lab.svc:8000/mcp\n  Helper commands: reset-fault, fix-fault, traffic\n' | tee -a "$LOG_FILE"
