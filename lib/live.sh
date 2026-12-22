# Shared helpers: wait for Kubernetes, and show live, readable progress while pods start.
# Source this file; it defines functions only.

LIVE_T0="${LIVE_T0:-$(date +%s)}"; export LIVE_T0
say() { # say <message>: timestamped line, elapsed since the start of setup
  local e=$(( $(date +%s) - LIVE_T0 ))
  printf '[%02d:%02d] %s\n' $((e / 60)) $((e % 60)) "$*"
}

wait_for_kubectl() {
  command -v kubectl >/dev/null || { say "kubectl is not installed in this environment."; return 1; }
  local deadline=$((SECONDS + 900)) last=$SECONDS announced=false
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
    if (( SECONDS - last >= 30 )); then say "Still waiting for Kubernetes to start..."; last=$SECONDS; fi
    sleep 5
  done
  until kubectl wait --for=condition=Ready nodes --all --timeout=10s >/dev/null 2>&1; do
    (( SECONDS < deadline )) || { say "The Kubernetes node did not become Ready. Restart the environment and run this command again."; return 1; }
    sleep 3
  done
  say "Kubernetes is ready: $(kubectl get nodes --no-headers | awk '{printf "%s%s (%s)", sep, $1, $2; sep=", "}')"
}

# One readable line for a namespace: how many pods are ready, and what each other pod is doing.
_pod_summary() { # _pod_summary <namespace>; prints nothing if the namespace has no pods yet
  kubectl get pods -n "$1" --no-headers 2>/dev/null | awk '
    function friendly(s,   t) {
      if (s ~ /^Init:[0-9]/) return "initialising"
      if (s == "ContainerCreating" || s == "PodInitializing") return "starting"
      if (s == "Pending") return "waiting for a node"
      if (s == "ImagePullBackOff" || s == "ErrImagePull") return "downloading its image (retrying)"
      if (s == "CrashLoopBackOff") return "restarting until its dependencies are up"
      if (s == "Terminating") return "stopping"
      return s
    }
    { split($2, r, "/"); st = $3
      if (st == "Completed" || st == "Succeeded") { ok++; next }
      if (st == "Running" && r[1] == r[2]) { ok++; next }
      name = $1; sub(/^caipe-/, "", name); sub(/-[0-9a-f]+-[0-9a-z][0-9a-z][0-9a-z][0-9a-z][0-9a-z]$/, "", name)
      w[++k] = name " " (st == "Running" ? "running, not ready yet" : friendly(st)) }
    END { if (NR == 0) exit
          printf "%d of %d ready", ok, NR
          if (k) { printf " | waiting:"; for (i = 1; i <= k; i++) printf "%s %s", (i > 1 ? ";" : ""), w[i] }
          printf "\n" }'
}

_WATCH_PID=""
start_watch() { # start_watch <namespace>...: print a status line whenever something changes
  stop_watch
  local namespaces=("$@")
  (
    last_text=(); last_time=()
    stuck_since=$SECONDS
    while sleep 10; do
      i=0
      for ns in "${namespaces[@]}"; do
        text=$(_pod_summary "$ns" || true)
        if [[ -n "$text" ]]; then
          if [[ "$text" != "${last_text[$i]:-}" || $((SECONDS - ${last_time[$i]:-0})) -ge 60 ]]; then
            say "$ns: $text"
            if [[ "$text" != "${last_text[$i]:-}" ]]; then stuck_since=$SECONDS; fi
            last_text[$i]=$text; last_time[$i]=$SECONDS
          fi
        fi
        i=$((i + 1))
      done
      if (( SECONDS - stuck_since >= 300 )); then
        say "Still waiting. Slow is normal while images download. Nothing needs your action unless this lasts more than 10 minutes."
        stuck_since=$SECONDS
      fi
    done
  ) &
  _WATCH_PID=$!
}
stop_watch() {
  if [[ -n "$_WATCH_PID" ]]; then
    kill "$_WATCH_PID" 2>/dev/null || true
    wait "$_WATCH_PID" 2>/dev/null || true
    _WATCH_PID=""
  fi
}
