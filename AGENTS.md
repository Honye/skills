# AGENTS.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

A personal collection of Agent Skills, published as the open-source GitHub repository `Honye/skills`. There is no build system, package manager or test framework. Each skill is a standalone directory under `skills/<name>/`. Users install skills with the [skills](https://github.com/vercel-labs/skills) CLI (`npx skills add Honye/skills --skill <name>`), which discovers every `SKILL.md` in the repository and by default symlinks the skill directory into each agent's skills folder; or they copy the directory by hand into `~/.claude/skills/` or a project's `.claude/skills/`. A skill directory must therefore be self-contained and must not reference files outside itself.

Because the repository is public, never commit anything specific to the owner's machine or organizations: no real Key IDs, Issuer IDs, Team IDs, bundle IDs or local paths. Use placeholders such as `acme`, `ABC123DEFG`, `com.example.app`.

To confirm the CLI still discovers every skill after a change (reads the working tree, installs nothing):

```bash
npx skills add . --list
```

Layout of a skill directory:

- `SKILL.md`: YAML frontmatter (`name` matches the directory name; `description` decides when an agent triggers the skill, so it should list the trigger scenarios and the phrases users typically say) plus the operating instructions for the agent.
- `scripts/`: executable tools shipped with the skill.
- `references/`: longer documents read on demand (e.g. an API cheatsheet), pointed to from `SKILL.md` so the main file stays short.

When adding or renaming a skill, update the skill table in `README.md`. `README.md` is in English. The skill documentation (`SKILL.md`, `references/`) is in Chinese. Messages and errors printed by scripts are in English.

`.gitignore` excludes `*.p8` and `*.pem` (private keys) and `*-workspace/` (working directories created by skill-creator evals).

## Checking changes

There is no test suite. After editing scripts, at least run a syntax check:

```bash
bash -n skills/app-store-connect-api/scripts/install.sh skills/app-store-connect-api/scripts/asc-api
python3 -m py_compile skills/app-store-connect-api/scripts/asc-{token,profile,setup}
```

Every script reads `ASC_HOME` (default `~/.appstoreconnect`); `install.sh` also reads `ASC_LINK_DIR` (default `~/.local/bin`). When trying scripts by hand, point both at a temporary directory so the machine's real credentials and installed commands are not touched.

## app-store-connect-api structure

The scripts are not run from the repository: `install.sh` copies them into `$ASC_HOME/bin` and symlinks them into `~/.local/bin`. Edits in the repository only take effect after re-running `install.sh`. The scripts find their siblings via `realpath` and call each other, so all four must live in the same directory.

Call chain:

- `asc-api <profile|auto> METHOD path` → if `auto`, runs `asc-profile` first → runs `asc-token` for a JWT → `curl --globoff`. `path` may also be a full URL (used for `links.next` pagination).
- `asc-token`: reads `profiles/<name>.json`, signs ES256 with `openssl dgst -sha256 -sign`, then converts the DER signature to JOSE r||s. Python standard library only; lifetime capped at 20 minutes. Individual keys (`"individual": true`) use `sub: user` instead of `iss`.
- `asc-profile`: resolves `$ASC_PROFILE` → nearest `.asc-profile` walking up → `DEVELOPMENT_TEAM` in Xcode projects found walking up (scanning 3 levels down, skipping `Pods`, `node_modules`, etc.), matched against each profile's `team_id` (string or list). It is designed to **never guess**: no match, several matches, or one directory with projects using different teams all exit with an error. Keep that property when changing this logic.
- `asc-setup`: `init` (dirs 700, files 600), `add` (copies the .p8 and writes the profile), `list`, `doctor` (checks permissions and makes one read-only API call per profile).
- Profiles whose file name starts with `_` are ignored by every script.

Dependencies are limited to `python3`, `openssl` and `curl` (all ship with macOS); do not add third-party packages.

Security constraints (stated for users in `SKILL.md`, and code changes must preserve them): the private key is read only by `asc-token` for signing, never printed or copied into a project; JWTs are never written to disk. `install.sh --claude-deny` backs up and edits `~/.claude/settings.json` to add rules denying access to the private key directory.
