#!/usr/bin/env bash
set -euo pipefail

# phone-claude installer
# Idempotent setup for controlling Claude Code on macOS from an iPhone.

if [[ "$(uname)" != "Darwin" ]]; then
  echo "Error: this installer targets macOS. Detected: $(uname)" >&2
  exit 1
fi

bold=$(tput bold 2>/dev/null || true)
reset=$(tput sgr0 2>/dev/null || true)

say() { printf "\n%s==>%s %s\n" "$bold" "$reset" "$1"; }
warn() { printf "\n%sWARN:%s %s\n" "$bold" "$reset" "$1" >&2; }

say "Checking Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew not found. Install from https://brew.sh first." >&2
  exit 1
fi
echo "ok: $(brew --version | head -1)"

say "Installing tmux"
if command -v tmux >/dev/null 2>&1; then
  echo "ok: $(tmux -V)"
else
  brew install tmux
fi

say "Checking Tailscale"
if command -v tailscale >/dev/null 2>&1; then
  echo "ok: tailscale cli found"
  if tailscale status >/dev/null 2>&1; then
    ip=$(tailscale ip -4 2>/dev/null | head -1)
    echo "This Mac's Tailscale IP: ${ip:-unknown}"
  else
    warn "Tailscale is installed but not logged in. Run: tailscale up"
  fi
else
  warn "Tailscale not installed. Install with: brew install --cask tailscale"
  warn "Then run: open -a Tailscale  (and sign in)"
fi

say "Checking Claude Code"
if command -v claude >/dev/null 2>&1; then
  echo "ok: $(claude --version)"
else
  warn "Claude Code not installed. See https://docs.claude.com/claude-code"
fi

say "Checking SSH (Remote Login)"
if launchctl list | grep -q com.openssh.sshd 2>/dev/null; then
  echo "ok: sshd is loaded"
else
  warn "SSH may be disabled."
  echo "   Enable: System Settings -> General -> Sharing -> Remote Login"
  echo "   Or:     sudo systemsetup -setremotelogin on"
fi

say "Checking sleep settings"
sleep_val=$(pmset -g | awk '/^ sleep/ {print $2; exit}')
if [[ "$sleep_val" == "0" ]]; then
  echo "ok: idle sleep disabled"
else
  warn "Mac will sleep when idle (sleep=$sleep_val)."
  echo "   To keep it reachable with the lid closed, run:"
  echo "     sudo pmset -a disablesleep 1"
  echo "     sudo pmset -a sleep 0"
fi

say "Done"
cat <<'EOF'

Next steps:

  1. Complete any WARN items above.
  2. On your Mac, start a persistent Claude session:
       tmux new -s claude
       claude
     Detach with Ctrl-b d.
  3. Install Tailscale on your iPhone and sign in with the same account.
  4. From your phone terminal app (Termius / Blink / a-Shell):
       ssh $(whoami)@$(tailscale ip -4 2>/dev/null | head -1 || echo '<mac-ip>')
       tmux attach -t claude

EOF
