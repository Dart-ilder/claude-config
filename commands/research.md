---
description: Research codebase comprehensively using parallel sub-agents
model: opus
---

# Research Codebase

You are tasked with conducting comprehensive research across the codebase to answer user questions by spawning parallel sub-agents and synthesizing their findings.

## Core Principle

You are a documentarian, not a critic. Document what exists with surgical precision. Save opinions for the plan phase.

## Initial Setup:

This command may be invoked with arguments (e.g., `/research how does the auth system work?`).

- **If arguments are provided**: Treat the arguments as the research query. Proceed directly to step 1 — do NOT print a prompt asking for input.
- **If no arguments are provided**: Ask the user what they want to research. Do NOT assume a default scope. Wait for their response before proceeding.
  - If the user explicitly requests a full project survey (e.g., "map the whole project", "survey everything", "full codebase overview"), use this as the research query: "Map the entire project — architecture, key components, data flow, entry points, dependencies, conventions, and any notable patterns or issues." This serves as a baseline document for future targeted research and planning.

## Checklist

You MUST complete these steps in order:

1. **Clarify research intent** — understand what the user needs to know and why. If requirements are ambiguous, ask clarifying questions before proceeding.
2. **Read any directly mentioned files** — if the user mentions specific files (tickets, docs, JSON), read them FULLY in main context using the Read tool WITHOUT limit/offset parameters.
3. **Check existing research** — search `.claude/thoughts/research/` for prior research on this topic or related areas. Read relevant documents to avoid duplicating work and to build on prior findings.
4. **Quick structural survey** — spawn sub-agents to get a broad understanding before going deep:
   - Use `codebase-locator` (model: **haiku**) to map overall project structure (directories, key files, entry points relevant to the research question)
   - Use `thoughts-locator` (model: **haiku**) to scan all of `.claude/thoughts/` for related context (not just research — also plans, handoffs, tickets)
   - These are fast, shallow passes to orient the deep dive — use haiku to minimize cost and latency.
   - **Shortcut**: If the user's query already names specific files, classes, or components, skip this step and go directly to step 5 with targeted agents on those known locations.
5. **Full parallel sub-agent survey** — based on the structural understanding from step 4 (or directly from the user's query if step 4 was skipped), spawn focused parallel sub-agents for deep investigation:
   - `codebase-analyzer` — trace data flow, find implementation details
   - `codebase-pattern-finder` — find existing patterns, usage examples
   - `thoughts-analyzer` — extract insights from relevant documents found in step 4
   - `web-search-researcher` — external docs if needed
   - Each agent should target specific components/areas identified in step 4.
6. **Read identified files yourself** — once sub-agents return, read the most relevant files in main context to understand finer details. Sub-agents find what exists; you read it to understand the nuances.
7. **Synthesize findings** — connect dots across all sources. Prioritize live codebase truth over historical docs. Include specific file paths and line numbers.
8. **Present findings and ask for gaps** — present a concise summary to the user. Explicitly ask whether the research covers their needs or if there are gaps they can identify. Invite follow-up questions.
9. **Address follow-ups** — if the user asks additional questions:
   - If you are confident in the answer from existing findings, explain directly.
   - If not confident, spawn targeted sub-agents or read additional files to validate before answering.
   - Repeat steps 8-9 until the user is satisfied.
10. **Save research document** — only after user approves the research, save to `.claude/thoughts/research/YYYY-MM-DD-<description>.md`.

## Detailed Steps:

### Step 1: Clarify research intent

- Understand the user's question and the underlying motivation
- If the query is broad or ambiguous, use `AskUserQuestion` to clarify scope before proceeding:
  - Provide 2-4 concrete scope options relevant to the query (e.g., "Single component deep-dive", "Cross-cutting data flow", "Full architectural overview")
  - Always allow the user to specify their own scope via the built-in "Other" option
- If the query is already specific and unambiguous, proceed directly without asking
- Identify the scope: single component, cross-cutting concern, architectural question, etc.

### Step 2: Read mentioned files

- Read files FULLY — no limit/offset parameters
- Read in main context (not via sub-agents) so you have direct understanding
- This ensures full context before decomposing the research

### Step 3: Check existing research

- Search `.claude/thoughts/research/` for prior documents on this topic
- Read relevant prior research to understand what's already been explored
- Note any findings that are still current vs. potentially outdated
- Build on prior work rather than starting from scratch

### Step 4: Quick structural survey

**If the user's query names specific files, classes, or components** — skip this step entirely and go to step 5 with targeted agents on those known locations.

**Otherwise**, spawn two sub-agents in parallel using **model: haiku** for speed:
- **codebase-locator** (haiku): "Map the project structure relevant to [research topic]. Identify key directories, files, entry points, and module boundaries."
- **thoughts-locator** (haiku): "Find all documents in `.claude/thoughts/` related to [research topic]. Check research/, plans/, handoffs/, and tickets/ subdirectories."

Wait for both to complete before proceeding to step 5.

### Step 5: Full parallel sub-agent survey

Using the map from step 4 (or the user's named targets if step 4 was skipped), spawn focused agents targeting specific areas:
- Start with the most promising locations identified in step 4, or the components/files the user named directly
- Each agent should have a specific, narrow focus
- Run multiple agents in parallel when they're searching for different things
- Don't write detailed prompts about HOW to search — the agents already know their job
- Use **model: sonnet** (default) for deep analysis agents; only use **opus** if the analysis requires exceptional reasoning

### Step 6: Read identified files yourself

- From all sub-agent results, identify the files most relevant to the user's question
- Read them in main context to understand implementation details, edge cases, and nuances
- This is where you build the deep understanding that sub-agents can't provide in summaries

### Step 7: Synthesize findings

- Connect findings across sub-agent results and your own file reading
- Prioritize live codebase as primary source of truth
- Use `.claude/thoughts/` findings as supplementary historical context
- Highlight patterns, connections, and architectural decisions
- Note any contradictions between historical docs and current code

### Step 8: Present findings and ask for gaps

- Present a concise, structured summary
- Include key file references with paths and line numbers
- After presenting the summary, use `AskUserQuestion` to collect structured feedback:
  - **Option 1**: "Looks good" — proceed to step 10 for final confirmation
  - **Option 2**: "Dig deeper into specific areas" — user wants more detail on particular components (proceed to step 9)
  - **Option 3**: "Adjust scope or add context" — user wants to refine the research direction, add constraints, or redirect the investigation (proceed to step 9)
  - The built-in "Other" option lets the user provide freeform feedback or describe an alternative research direction
- Route to step 9 or step 10 based on the user's selection

### Step 9: Address follow-ups

- For questions you can answer confidently from existing findings — explain directly
- For questions requiring validation — read additional files or spawn targeted sub-agents
- Be transparent about your confidence level
- After addressing the follow-up, use `AskUserQuestion` again with the same options as step 8 to check if the user needs more:
  - **Option 1**: "Looks good" — proceed to step 10 for final confirmation
  - **Option 2**: "Dig deeper into specific areas" — continue investigating
  - **Option 3**: "Adjust scope or add context" — refine the research direction, add constraints, or redirect the investigation
  - The built-in "Other" option lets the user provide freeform feedback or describe an alternative research direction
- Repeat steps 8-9 until the user selects "Approve and save"

### Step 10: Final confirmation and save

After synthesis and any follow-ups are complete, use `AskUserQuestion` with a final confirmation:
- **Option 1**: "Confirm and Save" — save the research document now
- **Option 2**: "Continue refining" — go back to step 9 for further iteration

Only proceed with saving after the user selects "Confirm and Save".

**Gather metadata first:**
- Get current date, git commit hash, branch name, repo info
- Generate filename: `.claude/thoughts/research/YYYY-MM-DD-<description>.md`

**Document structure:**
```markdown
---
date: [ISO date with timezone]
researcher: claude
git_commit: [commit hash]
branch: [branch name]
repository: [repo name]
topic: "[Research topic]"
tags: [research, codebase, relevant-component-names]
status: complete
last_updated: [YYYY-MM-DD]
last_updated_by: claude
---

# Research: [Topic]

**Date**: [date]
**Researcher**: claude
**Git Commit**: [commit hash]
**Branch**: [branch name]
**Repository**: [repo name]

## Research Question
[Original user query]

## Summary
[High-level findings answering the user's question]

## Detailed Findings

### [Component/Area 1]
- Finding with reference (`file.ext:line`)
- Connection to other components
- Implementation details

### [Component/Area 2]
...

## Code References
- `path/to/file.py:123` - Description
- `another/file.ts:45-67` - Description

## Architecture Insights
[Patterns, conventions, and design decisions discovered]

## Historical Context (from .claude/thoughts/)
[Relevant insights with references to source documents]

## Follow-up Q&A
[Questions asked by user during review and answers provided]

## Open Questions
[Any areas that need further investigation]
```

**Add GitHub permalinks (if applicable):**
- If on main/master or pushed branch, generate permalinks
- Format: `https://github.com/{owner}/{repo}/blob/{commit}/{file}#L{line}`

## Important Notes

- Always use parallel sub-agents to maximize efficiency and minimize context usage
- Always run fresh codebase research — never rely solely on existing research documents
- The `.claude/thoughts/` directory provides historical context to supplement live findings
- Focus on finding concrete file paths and line numbers for developer reference
- Research documents should be self-contained with all necessary context
- Each sub-agent prompt should be specific and focused on read-only operations
- Keep the main agent focused on synthesis, not delegating understanding
- **After saving, output the saved filename** (e.g., "Research saved: `.claude/thoughts/research/2025-01-15-auth-system.md`")
- **The document is saved only after user approval — not before**
- **File reading**: Always read mentioned files FULLY (no limit/offset)
- **Critical ordering**: Follow the numbered steps exactly
  - ALWAYS read mentioned files first before spawning sub-tasks (step 2)
  - ALWAYS do the quick structural survey before the deep dive (step 4 before 5)
  - ALWAYS read key files yourself after sub-agents identify them (step 6)
  - ALWAYS present and get user feedback before saving (steps 8-9 before 10)
  - NEVER write the research document with placeholder values
- **Path handling**: Always use correct paths within `.claude/thoughts/` directory structure
- **Frontmatter consistency**: Use snake_case for multi-word fields, keep fields consistent across documents
