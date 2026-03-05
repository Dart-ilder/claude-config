# Claude Code Configuration

My personal [Claude Code](https://docs.anthropic.com/en/docs/claude-code) configuration: custom skills, slash commands, settings, and guides.

## Structure

```
.
├── CLAUDE.md                  # Global instructions (working style, communication)
├── settings.json              # Permissions, plugins, status line config
├── commands/                  # Slash commands (invoked with /command_name)
│   ├── plan.md                # /plan — Create detailed implementation plans
│   ├── research.md            # /research — Codebase research with parallel sub-agents
│   ├── implement.md           # /implement — Execute plans phase by phase
│   ├── validate_plan.md       # /validate_plan — Verify implementation against plan
│   ├── modify_plan.md         # /modify_plan — Iterate on existing plans
│   ├── iter.md                # /iter — Iterative exploratory mode
│   ├── commit.md              # /commit — Create well-formatted commits
│   ├── describe_pr.md         # /describe_pr — Generate PR descriptions
│   ├── handoff.md             # /handoff — Save session context
│   └── receive_handoff.md     # /receive_handoff — Resume from saved handoff
├── skills/                    # Skills (auto-triggered by context)
│   ├── critique/SKILL.md      # Skeptical review of plans, code, or documents
│   ├── rpi-workflow/          # Research-Plan-Implement workflow orchestrator
│   │   ├── SKILL.md
│   │   └── references/quickstart.md
│   └── sync-servers/SKILL.md  # rsync-based file transfer between servers
├── scripts/
│   └── statusline-command.sh  # Custom status line (context %, agent, workdir)
└── guides/
    └── claude-cursor-proxy-setup-guide.md  # Claude Code + Cursor behind HTTP proxy
```

## Research-Plan-Implement (RPI) Workflow

The core workflow separates understanding from action:

1. **`/research`** — Spawn parallel sub-agents to explore the codebase, synthesize findings
2. **`/plan`** — Create a phased implementation plan from research (human reviews before code)
3. **`/implement`** — Execute the plan phase by phase with checkpoints

Supporting commands: `/modify_plan`, `/validate_plan`, `/commit`, `/describe_pr`, `/handoff`, `/receive_handoff`

Adapted from [humanlayer/advanced-context-engineering-for-coding-agents](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents).

## Installation

Copy into your `~/.claude/` directory:

```bash
# Clone the repo
git clone https://github.com/<your-username>/claude-config.git /tmp/claude-config

# Copy what you need
cp /tmp/claude-config/CLAUDE.md ~/.claude/
cp -r /tmp/claude-config/commands/ ~/.claude/
cp -r /tmp/claude-config/skills/ ~/.claude/
cp /tmp/claude-config/settings.json ~/.claude/
cp /tmp/claude-config/scripts/statusline-command.sh ~/.claude/
```

Review and adjust `settings.json` permissions for your environment — the included config is permissive for common dev tools.

## Proxy Setup Guide

`guides/claude-cursor-proxy-setup-guide.md` documents how to set up Claude Code CLI and Cursor IDE on a remote Linux server behind a corporate HTTP proxy (no sudo needed). Includes:
- Proxy wrapper scripts for terminal and Cursor extension
- `claude-trace` API inspector/dashboard
- `.bashrc` integration for IDE mode
