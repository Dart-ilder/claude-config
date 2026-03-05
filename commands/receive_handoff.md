---
description: Resume work from handoff document with context analysis and validation
disable-model-invocation: true
---

# Resume from Handoff

Resume work from a handoff document through an interactive process. Handoffs contain critical context, learnings, and next steps from previous sessions.

## Initial Response

When invoked:

1. **If a handoff path was provided**: read it FULLY immediately, then proceed to the Process section below.

2. **If no path provided**: search `.claude/thoughts/handoffs/` for available files, pick the most recent one by filename date, and proceed to the Process section below. If no handoffs exist, inform the user and stop.

## Process

### Step 1: Read and Analyze

**Phase A — Read (main context, no sub-agents):**
1. Read the handoff document completely — extract tasks, changes, learnings, artifacts, action items
2. Read any research or plan documents it links to

**Phase B — Verify (sub-agents):**
3. Spawn focused sub-agents to verify current state — read all artifacts, check recent changes still exist
4. Wait for ALL sub-agents before proceeding

### Step 2: Present Analysis

Present findings interactively before starting work. Write out the full analysis:

```
I've analyzed the handoff from [date]. Here's the current situation:

**Tasks:**
- [Task 1]: [Status from handoff] -> [Current verification]

**Key Learnings Validated:**
- [Learning with file:line ref] - [Still valid / Changed]

**Recent Changes Status:**
- [Change] - [Verified present / Missing / Modified]

**Recommended Next Actions:**
1. [Most logical next step]
2. [Second priority]

**Potential Issues:**
- [Any conflicts or regressions found]
```

Then use `AskUserQuestion` to collect the user's decision:
- **Option 1**: "Proceed with recommended actions" — start working on the recommended next steps as listed
- **Option 2**: "Reprioritize actions" — reorder, skip, or focus on specific action items
- **Option 3**: "Adjust approach or add context" — provide additional information, constraints, or describe a different direction before starting
- The built-in "Other" option lets the user give fully custom instructions

### Step 3: Create Action Plan

1. If there are **3 or more** action items, use **TaskCreate** to build a task list from the handoff's action items plus any new tasks discovered. For fewer items, proceed directly without task tracking overhead.
2. Present the plan (or task list) and get buy-in on the first item

### Step 4: Begin Implementation

1. Start with the first approved task
2. Reference learnings from handoff throughout
3. Apply documented patterns and approaches
4. Update task progress as you go

## Guidelines

1. **Be Thorough** — read the entire handoff, verify all mentioned changes still exist, read all referenced artifacts
2. **Be Interactive** — present findings before starting work, get buy-in, allow course corrections
3. **Leverage Handoff Wisdom** — pay special attention to Learnings section, avoid repeating documented mistakes
4. **Track Continuity** — use TaskCreate/TaskUpdate for task tracking, reference handoff in commits, consider creating a new handoff when done
5. **Validate Before Acting** — never assume handoff state matches current state, verify file references exist, check for changes since handoff
