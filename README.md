# Skills

A personal collection of [Agent Skills](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) for Claude Code and other agents that support `SKILL.md`.

## Skills

| Skill | Description |
|---|---|
| [app-store-connect-api](skills/app-store-connect-api/) | Manage apps through the App Store Connect API (TestFlight, version metadata, review submission, customer reviews, sales reports). Securely stores API keys for multiple developer organizations and picks the right one from the Xcode project's `DEVELOPMENT_TEAM` |

## Installation

Install with the [skills](https://github.com/vercel-labs/skills) CLI:

```bash
# List the skills in this repository
npx skills add Honye/skills --list

# Install a skill into the current project
npx skills add Honye/skills --skill app-store-connect-api

# Install globally (available in every project)
npx skills add Honye/skills --skill app-store-connect-api -g

# Update later
npx skills update
```

Or copy a skill directory by hand into `~/.claude/skills/` (global) or a project's `.claude/skills/` (that project only):

```bash
git clone https://github.com/Honye/skills.git /tmp/skills
cp -R /tmp/skills/skills/app-store-connect-api ~/.claude/skills/
```

Then just describe what you want in Claude Code, e.g. "set up the App Store Connect API" or "show the latest TestFlight build for this app". See each skill's `SKILL.md` for its dependencies and usage.
