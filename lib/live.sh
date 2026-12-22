# Shared helpers: wait for Kubernetes quietly (one notice at most).
# Source this file; it defines functions only.

LIVE_T0="${LIVE_T0:-$(date +%s)}"; export LIVE_T0
say() { # say <message>: timestamped line, elapsed since the start of setup
  local e=$(( $(date +%s) - LIVE_T0 ))
  printf '[%02d:%02d] %s\n' $((e / 60)) $((e % 60)) "$*"
}

wait_for_kubectl() {
  command -v kubectl >/dev/null || { say "kubectl is not installed in this environment."; return 1; }
  local deadline=$((SECONDS + 900)) announced=false
  until kubectl get nodes >/dev/null 2>&1; do
    if ! $announced; then
      say "Waiting for Kubernetes to start. This is normal and takes a minute or two..."
      announced=true
    fi
    # A kind cluster may exist before this terminal has a kubeconfig for it.
    if command -v kind >/dev/null && [[ -z "$(kubectl config current-context 2>/dev/null)" ]] && kind get clusters 2>/dev/null | grep -q .; then
      kind export kubeconfig >/dev/null 2>&1 || true
    fi
    if (( SECONDS >= deadline )); then
      say "Kubernetes did not start within 15 minutes. Restart the environment, then run this command again."
      return 1
    fi
    sleep 5
  done
  until kubectl wait --for=condition=Ready nodes --all --timeout=10s >/dev/null 2>&1; do
    (( SECONDS < deadline )) || { say "The Kubernetes node did not become Ready. Restart the environment and run this command again."; return 1; }
    sleep 3
  done
  # Only if we said we were waiting: close that message, so the screen does not look stuck.
  if $announced; then say "Kubernetes is ready. Installing now; follow the log from a new tab if you like."; fi
}
