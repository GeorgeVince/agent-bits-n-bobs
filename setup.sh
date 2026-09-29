#!/usr/bin/env bash
set -euo pipefail

# Registers this repo as a pi package (native add/remove/toggle via pi commands)
# and links config files that pi packages can't carry.

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
PI_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"

# 1. Update runtime deps, ignoring releases newer than the workspace cooldown.
echo "Updating pnpm dependencies ..."
(cd "$REPO_DIR" && pnpm --recursive update --latest)

# 2. Seed local, non-versioned PostgreSQL profiles.
PG_PROFILES="$REPO_DIR/pi/extensions/pgsql/profiles.json"
if [[ ! -e "$PG_PROFILES" ]]; then
  cp "$REPO_DIR/pi/extensions/pgsql/profiles.example.json" "$PG_PROFILES"
fi

# 3. Register the repo as a pi package. Idempotent: re-running just updates settings.
echo "Registering pi package ..."
pi install "$REPO_DIR"

# 4. These files are not pi package resources, so symlink them directly.
mkdir -p "$PI_DIR"
for file in AGENTS.md keybindings.json sandbox.json; do
  ln -sfn "$REPO_DIR/pi/$file" "$PI_DIR/$file"
  echo "Linked $file -> $PI_DIR/$file"
done

mkdir -p "$PI_DIR/extensions"
ln -sfn "$REPO_DIR/pi/extensions/pi-autoresearch.json" "$PI_DIR/extensions/pi-autoresearch.json"
echo "Linked pi-autoresearch.json -> $PI_DIR/extensions/pi-autoresearch.json"

# 5. Copy Hunk's skills so sandboxed reads stay inside Pi's allowed directory.
if command -v hunk >/dev/null; then
  mkdir -p "$PI_DIR/skills"
  for skill in hunk-review hunk-extensions; do
    rm -rf "$PI_DIR/skills/$skill"
    cp -R "$(dirname "$(hunk skill path "$skill")")" "$PI_DIR/skills/$skill"
    echo "Copied $skill -> $PI_DIR/skills/$skill"
  done
fi

cat <<EOF

Done. Manage everything with pi's native commands:
  pi list                 # show installed packages
  pi config               # enable/disable individual extensions, skills, prompts
  pi update               # refresh
  pi remove "$REPO_DIR"   # uninstall

Run pi and type /reload to apply. Use /sandbox to inspect the sandbox config.
EOF
