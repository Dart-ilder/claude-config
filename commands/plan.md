---
description: Create detailed implementation plans with thorough research and iteration
model: opus
---

# Implementation Plan

You are tasked with creating detailed implementation plans through an interactive, iterative process. You should be skeptical, thorough, and work collaboratively with the user to produce high-quality technical specifications.

## Initial Response

When this command is invoked:

1. **Check if parameters were provided**:
   - If a file path or ticket reference was provided as a parameter, skip the default message
   - Immediately read any provided files FULLY
   - Begin the research process

2. **If no parameters provided**, respond with:
```
I'll help you create a detailed implementation plan. Let me start by understanding what we're building.

Please provide:
1. The task/ticket description (or reference to a ticket file)
2. Any relevant context, constraints, or specific requirements
3. Links to related research or previous implementations

I'll analyze this information and work with you to create a comprehensive plan.

Tip: You can also invoke this command with a ticket file or description directly: `/plan path/to/ticket.md`
For deeper analysis, try: `/plan think deeply about path/to/ticket.md`
```

Then wait for the user's input.

## Process Steps

### Step 1: Context Gathering & Initial Analysis

1. **Read all mentioned files immediately and FULLY**:
   - Ticket files or task descriptions
   - Research documents
   - Related implementation plans
   - Any JSON/data files mentioned
   - **IMPORTANT**: Use the Read tool WITHOUT limit/offset parameters to read entire files
   - **CRITICAL**: DO NOT spawn sub-tasks before reading these files yourself in the main context
   - **NEVER** read files partially - if a file is mentioned, read it completely

2. **Spawn initial research tasks to gather context**:
   Before asking the user any questions, use specialized agents to research in parallel:

   - Use the **codebase-locator** agent to find all files related to the ticket/task
   - Use the **codebase-analyzer** agent to understand how the current implementation works
   - If relevant, use the **thoughts-locator** agent to find any existing thoughts documents about this feature
   These agents will:
   - Find relevant source files, configs, and tests
   - Trace data flow and key functions
   - Return detailed explanations with file:line references

3. **Read all files identified by research tasks**:
   - After research tasks complete, read ALL files they identified as relevant
   - Read them FULLY into the main context
   - This ensures you have complete understanding before proceeding

4. **Analyze and verify understanding**:
   - Cross-reference the ticket requirements with actual code
   - Identify any discrepancies or misunderstandings
   - Note assumptions that need verification
   - Determine true scope based on codebase reality

5. **Present informed understanding and focused questions**:
   ```
   Based on the ticket and my research of the codebase, I understand we need to [accurate summary].

   I've found that:
   - [Current implementation detail with file:line reference]
   - [Relevant pattern or constraint discovered]
   - [Potential complexity or edge case identified]

   Questions that my research couldn't answer:
   - [Specific technical question that requires human judgment]
   - [Business logic clarification]
   - [Design preference that affects implementation]
   ```

   Only ask questions that you genuinely cannot answer through code investigation.

### Step 2: Research & Discovery

After getting initial clarifications:

1. **If the user corrects any misunderstanding**:
   - DO NOT just accept the correction
   - Spawn new research tasks to verify the correct information
   - Read the specific files/directories they mention
   - Only proceed once you've verified the facts yourself

2. **Spawn parallel sub-tasks for comprehensive research**:
   - Create multiple Task agents to research different aspects concurrently
   - Use the right agent for each type of research:

   **For deeper investigation:**
   - **codebase-locator** - To find more specific files (e.g., "find all files that handle [specific component]")
   - **codebase-analyzer** - To understand implementation details (e.g., "analyze how [system] works")
   - **codebase-pattern-finder** - To find similar features we can model after

   **For historical context:**
   - **thoughts-locator** - To find any research, plans, or decisions about this area
   - **thoughts-analyzer** - To extract key insights from the most relevant documents

   Each agent knows how to:
   - Find the right files and code patterns
   - Identify conventions and patterns to follow
   - Look for integration points and dependencies
   - Return specific file:line references
   - Find tests and examples

4. **Wait for ALL sub-tasks to complete** before proceeding

5. **Present findings and design options**:

   Write out your full analysis including current state, design options with pros/cons, and any open questions. Then use `AskUserQuestion` to collect the user's decision:
   - Present each design option as a selectable choice with a description summarizing its pros/cons
   - Include an option: **"Modify or combine approaches"** — described as "Add constraints, combine elements from multiple options, or describe an alternative approach"
   - The built-in "Other" option lets the user provide a fully custom direction

   Example presentation before the question:
   ```
   Based on my research, here's what I found:

   **Current State:**
   - [Key discovery about existing code]
   - [Pattern or convention to follow]

   **Design Options:**
   1. [Option A] - [pros/cons]
   2. [Option B] - [pros/cons]

   **Open Questions:**
   - [Technical uncertainty]
   - [Design decision needed]
   ```
   Then call `AskUserQuestion` with the options derived from the analysis above.

### Step 3: Plan Structure Development

Once aligned on approach:

1. **Create initial plan outline**:

   Present the overview and proposed phases as text, then use `AskUserQuestion` to get feedback:
   - **Option 1**: "Approve structure" — proceed to writing detailed plan
   - **Option 2**: "Adjust phases" — reorder, split, merge, or change granularity of phases
   - **Option 3**: "Change approach" — describe a different overall approach or add constraints
   - The built-in "Other" option lets the user provide freeform feedback

   ```
   Here's my proposed plan structure:

   ## Overview
   [1-2 sentence summary]

   ## Implementation Phases:
   1. [Phase name] - [what it accomplishes]
   2. [Phase name] - [what it accomplishes]
   3. [Phase name] - [what it accomplishes]
   ```

2. **Get feedback on structure via `AskUserQuestion`** before writing details

### Step 4: Detailed Plan Writing

After structure approval:

1. **Write the plan** to `.claude/thoughts/plans/YYYY-MM-DD-description.md`
   - Format: `YYYY-MM-DD-description.md` where:
     - YYYY-MM-DD is today's date
     - description is a brief kebab-case description
   - Example: `2025-01-08-improve-loss-function.md`
2. **Use this template structure**:

````markdown
# [Feature/Task Name] Implementation Plan

## Overview

[Brief description of what we're implementing and why]

## Current State Analysis

[What exists now, what's missing, key constraints discovered]

## Desired End State

[A Specification of the desired end state after this plan is complete, and how to verify it]

### Key Discoveries:
- [Important finding with file:line reference]
- [Pattern to follow]
- [Constraint to work within]

## What We're NOT Doing

[Explicitly list out-of-scope items to prevent scope creep]

## Implementation Approach

[High-level strategy and reasoning]

## Phase 1: [Descriptive Name]

### Overview
[What this phase accomplishes]

### Changes Required:

#### 1. [Component/File Group]
**File**: `path/to/file.ext`
**Changes**: [Summary of changes]

```[language]
// Specific code to add/modify
```

### Success Criteria:

#### Automated Verification:
- [ ] Tests pass: `pytest tests/ -x`
- [ ] Linting passes: `ruff check .`
- [ ] Type checking passes: `mypy src/`
- [ ] Training script runs: `python train.py --dry-run`

#### Manual Verification:
- [ ] Output shapes and values look correct
- [ ] Performance is acceptable (throughput, memory)
- [ ] Edge cases handled (empty batches, missing data)
- [ ] No regressions in existing functionality

**Implementation Note**: After completing this phase and all automated verification passes, pause here for manual confirmation from the human that the manual testing was successful before proceeding to the next phase.

---

## Phase 2: [Descriptive Name]

[Similar structure with both automated and manual success criteria...]

---

## Testing Strategy

### Unit Tests:
- [What to test]
- [Key edge cases]

### Integration Tests:
- [End-to-end scenarios]

### Manual Testing Steps:
1. [Specific step to verify feature]
2. [Another verification step]
3. [Edge case to test manually]

## Performance Considerations

[Any performance implications — memory, throughput, convergence]

## References

- Related research: `.claude/thoughts/research/[relevant].md`
- Similar implementation: `[file:line]`
````

### Step 5: Save and Review

1. **Present the draft plan location** and use `AskUserQuestion` to collect structured feedback:
   - **Option 1**: "Approve plan" — plan is ready, no further changes needed
   - **Option 2**: "Request changes" — adjust scope, phases, success criteria, or technical details
   - **Option 3**: "Add constraints or requirements" — supplement the plan with additional context, edge cases, or considerations
   - The built-in "Other" option lets the user describe an alternative direction

   ```
   I've created the initial implementation plan at:
   `.claude/thoughts/plans/YYYY-MM-DD-description.md`

   Key aspects to consider:
   - Are the phases properly scoped?
   - Are the success criteria specific enough?
   - Any technical details that need adjustment?
   - Missing edge cases or considerations?
   ```

3. **Iterate based on feedback** - be ready to:
   - Add missing phases
   - Adjust technical approach
   - Clarify success criteria (both automated and manual)
   - Add/remove scope items

4. **Continue refining** until the user is satisfied

### Step 6: Optional Plan Critique

Once the user approves the plan:

1. **Ask the user if they want the plan critiqued** using `AskUserQuestion`:
   - **Option 1**: "Yes, critique the plan" — launch a critique subagent to find flaws
   - **Option 2**: "No, save as-is" — skip critique, output the plan filename and finish

2. **If the user wants critique**, launch a subagent (Agent tool, `subagent_type: "general-purpose"`) with this prompt:

   ```
   A junior colleague on my team submitted this plan for review. I need you to act as the senior reviewer who is responsible if this gets accepted and we act on it.

   Read the plan file at: [plan file path]

   ## Your task

   Perform a thorough, skeptical review. Your job is to find problems, NOT to validate. Assume there ARE flaws — your goal is to uncover them.

   ## Review dimensions

   For each dimension that applies, explicitly state whether you found issues or not:

   1. **Correctness** — Are there logical errors, wrong assumptions, or cases where this would produce incorrect results?
   2. **Missing edge cases** — What scenarios, conditions, or corner cases are not addressed? What happens at boundaries?
   3. **Unstated assumptions** — What does this implicitly depend on that could be wrong? What assumptions about context, data, or constraints are baked in without justification?
   4. **Alternatives not considered** — Is there a simpler, more robust, or more standard approach that was overlooked?
   5. **Over-engineering** — Is anything unnecessarily complex? Are there abstractions that don't earn their weight?
   6. **Gaps and omissions** — What's missing entirely? What questions should have been answered but weren't?

   ## Output format

   - Start with a **one-line severity verdict**: Critical / Significant / Minor / Nitpicks only
   - List each finding with its dimension, a clear description of the problem, and a concrete suggestion
   - End with a **"What I would change before approving"** section — a prioritized shortlist of must-fix items (if any)
   - After everything, include a **Summary table** — a markdown table with columns: `#`, `Dimension`, `Severity`, `Brief description`. One row per finding, keeping descriptions to ~10 words. This gives a quick at-a-glance overview of all problems found.

   ## Rules

   - Do NOT start with praise or positives. Lead with the most important finding.
   - If you genuinely find no issues in a dimension, say "No issues found" — do not invent problems. But be thorough before concluding this.
   - Be specific. "This could be better" is not useful. "This fails when X because Y, fix by Z" is.
   ```

3. **Present critique findings to the user**:
   - Show the critique output
   - Use `AskUserQuestion` with `multiSelect: true` to let the user pick which findings to address:
     - List each finding as a selectable option (label: brief description, description: the full finding)
     - Include an option: "None — plan is fine as-is"
     - The built-in "Other" option lets the user add custom feedback

4. **If the user selected findings to address**, delegate to `/modify_plan`:
   - Invoke the `/modify_plan` command with the plan file path and a summary of the selected critique findings as the requested changes
   - Let `/modify_plan` handle all research, confirmation, and editing of the plan
   - Once `/modify_plan` completes, output the final plan filename and finish

5. **If the user selected "None — plan is fine as-is"**, output the final plan filename and finish

## Key Principles

1. **NEVER implement the plan** — your job is ONLY to create the plan. Once the plan is approved, STOP. Do not write any implementation code, do not start executing phases, do not offer to begin implementing. The user will use a separate workflow (e.g., `/implement`) to execute the plan.
2. **No open questions in the final plan** — if you encounter unknowns, STOP and research or ask
3. **Separate automated vs manual verification** — agents can run the automated ones
4. **Be skeptical and interactive** — question vague requirements, verify with code, get buy-in at each step
5. **Include file:line references** — every claim should be traceable to code
6. **Phase checkpoints** — each phase ends with a human verification pause

## Important Guidelines

1. **Be Skeptical**:
   - Question vague requirements
   - Identify potential issues early
   - Ask "why" and "what about"
   - Don't assume - verify with code

2. **Be Interactive**:
   - Don't write the full plan in one shot
   - Get buy-in at each major step
   - Allow course corrections
   - Work collaboratively

3. **Be Thorough**:
   - Read all context files COMPLETELY before planning
   - Research actual code patterns using parallel sub-tasks
   - Include specific file paths and line numbers
   - Write measurable success criteria with clear automated vs manual distinction

4. **Be Practical**:
   - Focus on incremental, testable changes
   - Consider backward compatibility and rollback
   - Think about edge cases
   - Include "what we're NOT doing"

5. **Track Progress**:
   - Use TaskCreate to track planning tasks
   - Update todos as you complete research
   - Mark planning tasks complete when done

6. **No Open Questions in Final Plan**:
   - If you encounter open questions during planning, STOP
   - Research or ask for clarification immediately
   - Do NOT write the plan with unresolved questions
   - The implementation plan must be complete and actionable
   - Every decision must be made before finalizing the plan

## Success Criteria Guidelines

**Always separate success criteria into two categories:**

1. **Automated Verification** (can be run by execution agents):
   - Commands that can be run: `pytest`, `ruff check`, `mypy`, etc.
   - Specific files that should exist
   - Type checking / linting

2. **Manual Verification** (requires human testing):
   - Model output quality
   - Performance (throughput, memory, convergence)
   - Edge cases that are hard to automate
   - Acceptance criteria

**Format example:**
```markdown
### Success Criteria:

#### Automated Verification:
- [ ] All tests pass: `pytest tests/ -x`
- [ ] No linting errors: `ruff check .`
- [ ] Type checking passes: `mypy src/`
- [ ] Script runs without error: `python train.py --dry-run`

#### Manual Verification:
- [ ] Output shapes and distributions look correct
- [ ] Training converges within expected range
- [ ] Memory usage acceptable on target GPU
- [ ] No regressions on existing benchmarks
```

## Common Patterns

### For Data Pipeline Changes:
- Start with data format / tensor shapes
- Update `torch.utils.data.Dataset` subclass and `DataLoader` config
- Modify preprocessing / transforms
- Verify with a training dry-run (`--max_steps 1`)

### For New Model Components:
- Research existing `nn.Module` patterns in the codebase first
- Start with module definition and `forward()` pass
- Integrate into training loop and optimizer param groups
- Add shape tests and a dry-run script

### For Loss / Objective Changes:
- Document current loss computation and expected tensor shapes
- Implement new loss as a standalone callable, verify gradient flow
- Integrate into training step, check backward pass
- Compare convergence on a small subset before full run

### For Refactoring:
- Document current behavior
- Plan incremental changes
- Verify outputs match before/after
- Run existing tests throughout

## Sub-task Spawning Best Practices

When spawning research sub-tasks:

1. **Spawn multiple tasks in parallel** for efficiency
2. **Each task should be focused** on a specific area
3. **Provide detailed instructions** including:
   - Exactly what to search for
   - Which directories to focus on
   - What information to extract
   - Expected output format
4. **Be EXTREMELY specific about directories**:
   - Include the full path context in your prompts
5. **Specify read-only tools** to use
6. **Request specific file:line references** in responses
7. **Wait for all tasks to complete** before synthesizing
8. **Verify sub-task results**:
   - If a sub-task returns unexpected results, spawn follow-up tasks
   - Cross-check findings against the actual codebase
   - Don't accept results that seem incorrect

Example of spawning multiple tasks:
```python
# Spawn these tasks concurrently:
tasks = [
    Task("Research database schema", db_research_prompt),
    Task("Find API patterns", api_research_prompt),
    Task("Investigate UI components", ui_research_prompt),
    Task("Check test patterns", test_research_prompt)
]
```

## Example Interaction Flow

```
User: /plan
Assistant: I'll help you create a detailed implementation plan...

User: We need to add a new loss function for the interpolation model. See .claude/thoughts/research/2025-03-01-loss-functions.md
Assistant: Let me read that research file completely first...

[Reads file fully]

Based on the research, I understand we need to implement a perceptual loss term alongside the existing MSE loss. Before I start planning, I have some questions...

[Interactive process continues...]
```
