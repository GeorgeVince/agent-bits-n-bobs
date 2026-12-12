# agent-bits-n-bobs

Personal [pi](https://github.com/earendil-works/pi-mono) configuration, shipped as a
**pi package** — extensions, skills, prompts, and keybindings.

## What's inside

```
pi/
├── extensions/   # exit, last-screenshot, visual-preview
├── skills/       # summarize, reladraw
├── prompts/      # getlogs, getstatus
├── AGENTS.md           # global instructions, symlinked into ~/.pi/agent
├── keybindings.json
├── mcp.example.json     # example ~/.pi/agent/mcp.json (secrets via env vars)
└── sandbox.json         # pi-sandbox policy symlinked into ~/.pi/agent
```

The root `package.json` declares these under its `pi` manifest, so pi loads them
through its native package system instead of hand-rolled symlinks.

## Install

```bash
git clone <repo-url>
cd agent-bits-n-bobs
./setup.sh
```

`setup.sh` runs `pnpm --recursive update --latest` (with a five-day package cooldown), registers the repo as a pi package via `pi install`, symlinks profile-level config that pi packages don't carry directly, and copies Hunk's skills into Pi's sandbox-readable directory.

By hand, the equivalent is:

```bash
pnpm --recursive update --latest
pi install "$PWD"          # or: pi install git:github.com/<you>/agent-bits-n-bobs
ln -sfn "$PWD/pi/AGENTS.md" ~/.pi/agent/AGENTS.md
ln -sfn "$PWD/pi/keybindings.json" ~/.pi/agent/keybindings.json
ln -sfn "$PWD/pi/sandbox.json" ~/.pi/agent/sandbox.json
mkdir -p ~/.pi/agent/extensions
ln -sfn "$PWD/pi/extensions/pi-autoresearch.json" ~/.pi/agent/extensions/pi-autoresearch.json
mkdir -p ~/.pi/agent/skills
for skill in hunk-review hunk-extensions; do
  rm -rf "$HOME/.pi/agent/skills/$skill"
  cp -R "$(dirname "$(hunk skill path "$skill")")" "$HOME/.pi/agent/skills/$skill"
done
```

Use `pi install "$PWD" -l` to install into a project's `.pi/settings.json` instead of
globally.

## Manage (add / remove / toggle)

```bash
pi list                 # show installed packages
pi config               # TUI to enable/disable individual extensions, skills, prompts
pi update               # refresh
pi remove "$PWD"        # uninstall (use the same source you installed with)
```

## Skills

- `summarize`: converts URLs and documents to Markdown.
- `reladraw`: writes and renders diagrams in the reladraw text language (vendored from [reladraw/reladraw](https://github.com/reladraw/reladraw/tree/main/.claude/skills/reladraw)).
- `fastapi`: FastAPI best practices (vendored from [fastapi/fastapi@0.168.0](https://github.com/fastapi/fastapi/tree/0.168.0/fastapi/.agents/skills/fastapi)).
- `ponytail`: installed from `DietrichGebert/ponytail` via `package.json` and loaded through this package's Pi manifest.
- `pi-autoresearch`: autonomous optimization loops; start one with `/skill:autoresearch-create`.
- Matt Pocock's stable engineering and productivity skills: installed from `mattpocock/skills` via `package.json`. Run `/skill:setup-matt-pocock-skills` once in each repo before using its engineering workflow.
- Hunk's bundled review and extension-authoring skills: copied into Pi's user skills directory by `setup.sh` when `hunk` is installed.

## Sandbox

This config includes [`pi-sandbox`](https://github.com/carderne/pi-sandbox) via `pi/extensions/sandbox.ts` and ships a conservative default policy in `pi/sandbox.json`.

- Sandbox is enabled by default.
- Current project and `/tmp` reads/writes are allowed.
- Package-manager/cache paths needed by common tools are allowed.
- Secrets (`.env*`, `*.pem`, `*.key`, common SSH private key names) are hard-blocked for writes.
- Unknown network domains prompt for approval.

Use `/sandbox` inside pi to inspect the effective policy, or launch with `pi --no-sandbox` to disable for a session.

Generated visual previews should be opened with the `visual_preview` tool or `/visual-preview` command, not shell `open`, because bash runs inside the OS sandbox.

## PostgreSQL tool

The `pgsql` tool runs one read-only statement against profiles in the gitignored `pi/extensions/pgsql/profiles.json`. Start from the committed example:

```bash
cp pi/extensions/pgsql/profiles.example.json pi/extensions/pgsql/profiles.json
```

It reads matching passwords from `~/.pgpass`, which is hard-blocked from agent reads and sandboxed commands.

```text
some-host.eu-west-1.rds.amazonaws.com:5432:postgres:some_user:PASSWORD
```

Set `chmod 600 ~/.pgpass`. Install the AWS RDS CA bundle at `~/.postgresql/root.crt`, then run `/reload`. Query output is limited to 100 rows and the normal pi tool-output limits.

## MCP

Uses pi's built-in MCP support. Servers live in `~/.pi/agent/mcp.json`; see pi's `docs/mcp.md`. Start from `pi/mcp.example.json`:

```bash
cp pi/mcp.example.json ~/.pi/agent/mcp.json
```

Secrets come from env vars (`SIGNOZ_URL`, `SIGNOZ_API_KEY`, `LINEAR_API_KEY`, `SLACK_USER_TOKEN`, `LANGFUSE_PUBLIC_KEY`, `LANGFUSE_SECRET_KEY`; replace `<langfuse url>` with your Langfuse host). Slack is read-only: the user token has only read scopes, and send/draft/schedule/canvas tools are hidden.
