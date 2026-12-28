# Changelog

## 0.3.0 — 2026-12-28

- GitHub Copilot CLI (`copilot/<model>[#<effort>]`) as lead and worker: headless `--output-format json`,
  read-only `plan` mode (`--allow-all-paths --allow-tool read --deny-tool write --deny-tool shell`),
  JSONL stream & error parsing, session resume via `attach`, Docker install & `docker login copilot`,
  and `templates/harness/copilot.conf`.
- Pi (`pi/<model>[#<effort>]` / `pi/<provider>/<model>[#<effort>]`) as lead and worker: headless
  `--mode json -p --`, `--thinking`, read-only `--tools`, JSONL stream & error parsing, session resume
  via `attach`, Docker install & `docker login pi`, and `templates/harness/pi.conf`.
- Expanded lead detection and native subagent support: added `grok` (including merged Cursor via
  `CURSOR_AGENT`), `opencode` (`OPENCODE` / `OPENCODE_PID` / `OPENCODE_CLIENT`), and `copilot`
  (`COPILOT_CLI` / `COPILOT_SESSION_ID` / `COPILOT_AGENT` / `COPILOT_AGENT_SESSION_ID`) to
  `SUBAGENT_LEADS`, plus `templates/harness/{grok,opencode}.conf`.
- `review --working` author exclusion now excludes matching `model_kind` for single-vendor leads
  (`claude`, `codex`, `grok`) and resolves `COPILOT_MODEL` / `PI_PROVIDER` + `PI_MODEL` when set.

## 0.2.0 — 2026-11-01

- Per-harness model config: `~/.config/orchestra/harness/<lead>.conf` sits between the project and
  global configs. `orchestra models set --harness [name]`, and `list|get|doctor --harness <name>`.
  `models list` tags values that come from an override.
- Codex as a lead (detected from `CODEX_THREAD_ID` / `CODEX_SESSION_ID`) and as a worker
  (`codex/<model>#<effort>`): `codex exec --json`, session ids for `attach`, `orchestra log` support,
  usage-limit and auth errors fall through to the next model, `docker login codex`.
- `models doctor` checks Codex models and efforts against the logged-in account's catalog.
- First repository release: `install.sh`, bats tests, CI (Linux + macOS Bash 3.2).
- Generic defaults: the config template ships with commented examples instead of preset models;
  `models doctor` explains an unconfigured install and only needs `opencode` when a role uses it.
- Linux hosts: falls back to `sha256sum` and `/proc` UUIDs when `shasum` / `uuidgen` are missing.

## 0.1.0

- Initial version: delegate / finish / review / ask / status / log / attach / clean, Claude Code,
  Grok, agy and OpenCode workers, Docker runtime.
