# Lab endpoints: save them as environment variables and print them in a frame.
# Source this file; it defines functions only.

LAB_ENV_FILE="$HOME/.caipe-lab.env"

save_lab_env() { # write the endpoints to a file that every new terminal loads
  cat > "$LAB_ENV_FILE" <<EOF
export CAIPE_UI_URL="${DEVENV_APP_8081_URL:-http://localhost:8081}"
export K8S_MCP_URL="http://k8s-readonly-mcp.incident-lab.svc:8000/mcp"
export GITHUB_MCP_URL="http://github-issues-mcp.incident-lab.svc:8000/mcp"
EOF
  local rc line='[ -f "$HOME/.caipe-lab.env" ] && . "$HOME/.caipe-lab.env"'
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ $rc == "$HOME/.bashrc" || -f $rc ]] || continue
    grep -qsF "$line" "$rc" || echo "$line" >> "$rc"
  done
}

_frame_line() { # _frame_line <width> <text>: "| text      |"; text must be ASCII
  printf '| %s%*s |\n' "$2" $(( $1 - ${#2} )) ''
}

print_lab_urls() { # reads the saved endpoints, prints them in an ASCII frame
  [ -f "$LAB_ENV_FILE" ] && . "$LAB_ENV_FILE"
  # Each entry: emoji, label, URL. Emoji count as 2 columns and are followed by one space.
  local -a emo=("🌐" "🔧" "🐙") lab=("CAIPE WebUI" "Kubernetes MCP server (read-only)" "GitHub issues MCP server") url=("$CAIPE_UI_URL" "$K8S_MCP_URL" "$GITHUB_MCP_URL")
  local w=62 i u
  for u in "${url[@]}"; do (( ${#u} + 5 > w )) && w=$(( ${#u} + 5 )); done
  local bar; bar="+$(printf '%*s' $((w + 2)) '' | tr ' ' '-')+"
  echo
  echo "$bar"
  _frame_line "$w" "  Incident Copilot lab is ready"
  echo "$bar"
  for i in 0 1 2; do
    # width of the emoji (2) and a space (1) is added by hand, so the frame stays aligned
    printf '| %s %s%*s |\n' "${emo[$i]}" "${lab[$i]}" $(( w - 3 - ${#lab[$i]} )) ''
    printf '|    %s%*s |\n' "${url[$i]}" $(( w - 3 - ${#url[$i]} )) ''
    (( i == 2 )) || _frame_line "$w" ""
  done
  echo "$bar"
  _frame_line "$w" "  Saved as: CAIPE_UI_URL, K8S_MCP_URL, GITHUB_MCP_URL"
  _frame_line "$w" "  Load them in this terminal:  source ~/.caipe-lab.env"
  _frame_line "$w" "  Show this box again:         lab-urls"
  echo "$bar"
  echo
}
