---
description: Create handoff document for transferring work to another session
disable-model-invocation: true
---

# Create Handoff

Write a handoff document to transfer your work to another agent in a new session. Be thorough but **concise** — compact and summarize your context without losing key details.

## Process

### 1. Filepath

Create your file at `.claude/thoughts/handoffs/YYYY-MM-DD_HH-MM-SS_description.md`, where:
- YYYY-MM-DD is today's date
- HH-MM-SS is current time in 24-hour format
- description is a brief kebab-case summary

Example: `.claude/thoughts/handoffs/2026-02-28_14-30-00_rpi-skill-cleanup.md`

Make sure the directory exists before writing.

### 2. Write the handoff

Use this template:

```markdown
---
date: [ISO datetime with timezone]
branch: [current branch]
topic: "[Task Name]"
status: in_progress
---

# Handoff: {concise description}

## Task(s)
{Tasks you were working on with status of each (completed / in progress / planned).
If working from an implementation plan, call out which phase you're on.
Reference any plan or research documents you're working from.}

## Critical References
{2-3 most important file paths — specs, plans, research docs. Leave blank if none.}

## Recent Changes
{Changes made to the codebase in file:line syntax}

## Learnings
{Important discoveries — patterns, root causes, gotchas. Include explicit file paths.}

## Artifacts
{Exhaustive list of files you produced or updated as filepaths and/or file:line references.}

## Action Items & Next Steps
{Prioritized list of what the next agent should do.}

## Other Notes
{Anything else useful — relevant codebase locations, context that doesn't fit above.}
```

### 3. Save and Present

Save the handoff document and present the path to the user with:

```
Handoff created! Resume in a new session with:

/receive_handoff .claude/thoughts/handoffs/YYYY-MM-DD_HH-MM-SS_description.md
```

### 4. Offer Cleanup

Check `.claude/thoughts/handoffs/` for handoff files older than 7 days (by filename date). If any exist, list them and use `AskUserQuestion`:

```
I found N handoff(s) older than 7 days:
- .claude/thoughts/handoffs/YYYY-MM-DD_HH-MM-SS_description.md
```

Then use `AskUserQuestion`:
- **Option 1**: "Delete all old handoffs" — remove all listed handoff files (cannot be recovered)
- **Option 2**: "Keep all" — leave all handoff files as-is
- **Option 3**: "Select which to delete" — choose specific handoffs to delete while keeping others
- The built-in "Other" option lets the user provide custom instructions

Only delete files the user confirms. Skip this step entirely if no old handoffs exist.

## Guidelines
- **More information, not less** — this template is the minimum
- **Be thorough and precise** — include both high-level objectives and low-level details
- **Avoid excessive code snippets** — prefer `path/to/file.py:12-24` references over large code blocks
- **Include all artifacts** — every file you created, modified, or that's relevant to resuming
