#!/usr/bin/env bash
# Install CAIPE 1.4.0 without RAG (observability off) using the maintained CAIPE launcher, patched the same way as the
# caipe-getting-started lab. See maintainers/README.md for the differences. Safe to run again.
# Shows only the launcher's stage lines ([1/6] ...). Heartbeats and installer output go to ~/src/caipe-setup.log.
set -euo pipefail
LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")/../lib" && pwd)"
source "$LIB/live.sh"

mkdir -p ~/src
wait_for_kubectl

curl -fsSL https://raw.githubusercontent.com/caipe-io/ai-platform-engineering/d62194ff06a636a76985a8a865e2d42ca351a75e/deploy/devnet/prepare-caipe.sh -o ~/src/prepare-caipe.sh

sed -i -e 's/^VERSION=.*/VERSION=1.4.0/' \
  -e '/Still working: %s/s/.*/      :/' \
  -e 's/progress "Still waiting for the CAIPE application/: "Still waiting for the CAIPE application/' \
  -e '/^printf .\\nCAIPE is ready/s/.*/:/' \
  -e 's/Allow up to 15 minutes; detailed progress is recorded in/Detailed progress is in/' \
  -e '/^progress .\[6\/7\] Starting the sample weather/,/^run_logged kubectl rollout status deployment weather-mcp/d' \
  -e 's#\[7/7\]#[6/6]#' \
  -e 's#\[\([1-5]\)/7\]#[\1/6]#' \
  -e 's#\[1/6\]#⏳ [1/6]#' \
  -e 's#\[2/6\]#🧠 [2/6]#' \
  -e 's#\[3/6\]#📥 [3/6]#' \
  -e 's#\[4/6\]#📦 [4/6]#' \
  -e 's#\[5/6\]#💬 [5/6]#' \
  -e 's#\[6/6\]#🌐 [6/6]#' \
  -e "s/progress 'Installing jq/progress '🔧 Installing jq/" \
  -e 's/progress "Preparing CAIPE\./progress "🚀 Preparing CAIPE./' \
  -e 's/^INSTALLER_REF=.*/INSTALLER_REF=219e62afaae3e60f42aabeea9afd2c72c9a3ca62/' \
  -e 's/^# Temporary backend-only build.*/# Released runtime containing the LLM_STREAMING fix (PR #3035)./' \
  -e 's/^# Replace this pin with the released image after the fix is tagged./# Keep the runtime pin independent and verify its actual provider requests./' \
  -e 's#^DYNAMIC_AGENTS_IMAGE_TAG=.*#DYNAMIC_AGENTS_IMAGE_TAG=1.4.0@sha256:89a797aa14645a273c8537973a89105b8bdad41861dd99af5982a0b128a6af1d#' \
  -e 's#--set-string "dynamic-agents.config.LLM_STREAMING=false"#--set "global.agentgateway.knowledgeBaseTarget.enabled=false"\\\
      --set-string "keycloak.env.KC_HOSTNAME=$(_idp_public_url)"\\\
      --set-string "keycloak.env.KC_HOSTNAME_BACKCHANNEL_DYNAMIC=true"#' \
  -e 's#CAIPE_LAB_DYNAMIC_AGENTS_IMAGE_TAG="$DYNAMIC_AGENTS_IMAGE_TAG"#LLM_STREAMING=false CAIPE_LAB_DYNAMIC_AGENTS_IMAGE_TAG="$DYNAMIC_AGENTS_IMAGE_TAG"#' \
  -e 's/--non-interactive --no-metallb/--non-interactive --no-metallb --no-rag/' \
  -e 's#http://localhost:8081/ | grep#"${CAIPE_LAB_UI_CHECK_URL:-http://localhost:8081/}" | grep#' \
  -e 's/^  local heartbeat_pid=/  heartbeat_pid=/' \
  -e 's#while sleep 30; do#while sleep 30 >/dev/null 2>\&1; do#' \
  -e '/^  "\$@" >>/s/$/ || report_failure/' \
  -e '/^progress .*Installing CAIPE/i\
sed -i "s/^AGENTGATEWAY_PORT=.*/AGENTGATEWAY_PORT=18082/" setup-caipe.sh' ~/src/prepare-caipe.sh

bash ~/src/prepare-caipe.sh
