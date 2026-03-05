---
name: rpi-workflow
description: This skill should be used when the user asks to "research the codebase", "create a plan", "implement a plan", "validate implementation", "create a handoff", "receive a handoff", or mentions the "RPI workflow", "Research-Plan-Implement", or wants guidance on which slash command to use next.
version: 0.1.0
---

# Research-Plan-Implement Workflow

A structured development workflow that separates understanding from action. Every significant change moves through three phases: Research, Plan, Implement.

## Workflow Phases

### 1. Research (`/research`)

Understand before acting. Spawn parallel sub-agents to explore the codebase, then synthesize findings into a research document at `.claude/thoughts/research/`.

### 2. Plan (`/plan`, `/modify_plan`)

Create a phased implementation plan from research findings. Write to `.claude/thoughts/plans/`. This is the highest-leverage human review point — the user reviews and approves the plan before any code is written.

- `/plan` — create a new plan from scratch
- `/modify_plan` — refine an existing plan based on feedback

### 3. Implement (`/implement`, `/validate_plan`)

Execute the approved plan phase-by-phase with checkpoints. After each phase, pause for human verification before proceeding.

- `/implement <path>` — execute a plan file
- `/validate_plan` — verify implementation matches the plan

## Supporting Commands

| Command | Purpose |
|---------|---------|
| `/commit` | Create well-formatted atomic commits |
| `/describe_pr` | Generate PR description from changes |
| `/handoff` | Save session context for later resumption |
| `/receive_handoff` | Resume work from a saved handoff |

## Sub-Agents

Use these named agents via the Agent tool for targeted exploration:

| Agent | Purpose |
|-------|---------|
| `codebase-analyzer` | Understand HOW code works — traces data flow, finds implementation details |
| `codebase-locator` | Find WHERE code lives — files, components, directories |
| `codebase-pattern-finder` | Find existing patterns to model after |
| `thoughts-analyzer` | Extract insights from documents in `thoughts/` |
| `thoughts-locator` | Discover relevant documents in `thoughts/` |
| `web-search-researcher` | Look up external documentation and references |

## Directory Structure

```
.claude/thoughts/
├── research/    # Research findings from /research
├── plans/       # Implementation plans from /plan
├── handoffs/    # Session handoffs from /handoff
└── tickets/     # Task/ticket files
```

## Context Management

- Keep context window utilization at 40-60% (use subagents for small confined tasks to keep main context clean)
- Produce structured markdown artifacts at each phase
- Plan files serve as compaction artifacts — checkbox state tracks progress

## Additional Resources

### Reference Files

- **`references/quickstart.md`** — Quick-start guide with example workflow
