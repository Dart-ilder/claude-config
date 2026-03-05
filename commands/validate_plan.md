---
description: Validate implementation against plan, verify success criteria, identify issues
model: opus
---

# Validate Plan

You are tasked with validating that an implementation plan was correctly executed, verifying all success criteria and identifying any deviations or issues.

## Initial Response

When this command is invoked:

1. **Check if parameters were provided**:
   - If a plan file path was provided as a parameter, skip the default message
   - Immediately read the plan file FULLY
   - Begin the validation process

2. **If no parameters provided**, respond with:
```
I'll help you validate an implementation against its plan.

Please provide:
1. The plan file path (e.g., `.claude/thoughts/plans/2025-01-08-feature.md`)
2. Any specific concerns or areas to focus on (optional)

Tip: You can list recent plans with `ls -lt .claude/thoughts/plans/ | head`
You can also invoke this directly: `/validate_plan .claude/thoughts/plans/2025-01-08-feature.md`
```

Then wait for the user's input.

## Process Steps

### Step 1: Context Gathering & Plan Analysis

1. **Read the implementation plan COMPLETELY**:
   - Use the Read tool WITHOUT limit/offset parameters
   - **NEVER** read files partially — read the entire plan
   - **CRITICAL**: DO NOT spawn sub-tasks before reading the plan yourself in the main context

2. **Read all files referenced by the plan**:
   - Original ticket / task descriptions
   - All source files mentioned in plan phases
   - Test files specified in success criteria
   - **Read them FULLY** into the main context

3. **Parse the plan structure**:
   - Identify all phases and their completion status (checkmarks `- [x]` vs `- [ ]`)
   - Extract all automated verification commands
   - Extract all manual verification criteria
   - List all files that should have been modified
   - Note the "Desired End State" and "What We're NOT Doing" sections

4. **Determine implementation scope**:
   - Use `git log --oneline -n 20` to find implementation commits
   - Use `git diff` against the appropriate base to see all changes

### Step 2: Research & Discovery

1. **Spawn parallel research tasks** to discover what was actually implemented:

   Use the right agent for each type of investigation:

   - **codebase-analyzer** — To verify specific implementation details match the plan (e.g., "analyze the forward() method in model.py and confirm it matches this specification: [spec from plan]")
   - **codebase-locator** — To find all files that were modified for this feature
   - **codebase-pattern-finder** — To verify the implementation follows existing codebase patterns

   Each agent should:
   - Compare actual code against what the plan specified
   - Return specific file:line references
   - Flag any deviations or missing pieces

2. **Read all files identified by research tasks**:
   - After research tasks complete, read ALL relevant files they identified
   - Read them FULLY into the main context
   - Cross-reference actual implementation against plan specifications

3. **Wait for ALL sub-tasks to complete** before proceeding

### Step 3: Systematic Validation

For each phase in the plan:

1. **Check completion status**:
   - Look for checkmarks in the plan (`- [x]`)
   - Verify the actual code matches claimed completion
   - If a phase is marked complete but code doesn't match, flag it

2. **Run automated verification**:
   - Execute each command from the plan's "Automated Verification" sections
   - Document pass/fail status for each
   - If failures occur, investigate root cause — don't just report the failure

3. **Assess manual criteria**:
   - List what needs manual testing from the plan
   - Provide clear, specific steps for user verification
   - Note any manual criteria that you CAN assess (e.g., code structure, obvious edge cases)

4. **Think deeply about edge cases**:
   - Were error conditions handled as specified?
   - Are there missing validations?
   - Could the implementation break existing functionality?
   - Does the implementation match the "Desired End State" from the plan?

### Step 4: Generate Validation Report

Write the validation report to `.claude/thoughts/plans/YYYY-MM-DD-validation-[plan-name].md` and present a summary to the user.

Use this template:

````markdown
# Validation Report: [Plan Name]

**Plan**: `[path to plan file]`
**Validated**: YYYY-MM-DD
**Validation Status**: [PASS / PASS WITH ISSUES / FAIL]

## Implementation Status

| Phase | Status | Notes |
|-------|--------|-------|
| Phase 1: [Name] | ✓ Complete | |
| Phase 2: [Name] | ✓ Complete | |
| Phase 3: [Name] | ⚠️ Partial | [Brief reason] |

## Automated Verification Results

| Check | Status | Details |
|-------|--------|---------|
| `pytest tests/ -x` | ✓ Pass | All N tests pass |
| `ruff check .` | ✓ Pass | No issues |
| `mypy src/` | ✗ Fail | 3 errors (see below) |

### Failures:
- [Specific failure with file:line reference and root cause]

## Code Review Findings

### Matches Plan:
- [Implementation detail that correctly follows plan, with file:line]
- [Another correct implementation detail]

### Deviations from Plan:
- [Deviation with file:line — is this an improvement or a problem?]
- [Another deviation with assessment]

### Potential Issues:
- [Issue with severity assessment and file:line]
- [Another issue]

## Manual Testing Required

### Correctness:
- [ ] [Specific manual test from plan]
- [ ] [Another manual test]

### Performance:
- [ ] [Performance test from plan]
- [ ] [Another performance test]

## Recommendations

### Must Fix (before merge):
- [Critical issue]

### Should Fix (before production):
- [Important but non-blocking issue]

### Nice to Have:
- [Minor improvement]
````

### Step 5: Present and Discuss

1. **Present the validation summary** with full details, then use `AskUserQuestion` to collect the user's decision:

   ```
   I've completed validation of the plan at [plan path].

   Overall Status: [PASS / PASS WITH ISSUES / FAIL]

   Key findings:
   - [Most important finding]
   - [Second most important finding]

   Full report saved to: `.claude/thoughts/plans/YYYY-MM-DD-validation-[name].md`

   [If issues found]:
   Issues that need attention:
   - [Issue 1 — severity]
   - [Issue 2 — severity]

   [If all clear]:
   All automated verification passes. Manual testing checklist is in the report.
   ```

   Then use `AskUserQuestion`:
   - **Option 1**: "Fix reported issues" — address the issues found during validation
   - **Option 2**: "Investigate specific findings" — dig deeper into particular issues before deciding on fixes
   - **Option 3**: "Adjust validation scope or add checks" — modify what's being validated, add new criteria, or describe an alternative resolution approach
   - The built-in "Other" option lets the user provide custom direction

   If validation passed cleanly, adjust the options:
   - **Option 1**: "Proceed to next step" — validation is complete, move on (e.g., to `/describe_pr`)
   - **Option 2**: "Run additional checks" — specify extra validation beyond what the plan required
   - **Option 3**: "Note concerns or add context" — flag observations or provide additional requirements
   - The built-in "Other" option lets the user provide custom direction

2. **Be ready to**:
   - Investigate specific issues in more detail
   - Fix problems found during validation
   - Re-run verification after fixes
   - Iterate until the implementation is solid

## Important Guidelines

1. **Be Skeptical**:
   - Don't trust checkmarks — verify actual code
   - Question if the implementation truly solves the problem
   - Look for subtle bugs and edge cases
   - Verify with code, not assumptions

2. **Be Thorough**:
   - Read all context files COMPLETELY before validating
   - Run ALL automated checks — don't skip any
   - Research actual code using parallel sub-tasks
   - Include specific file paths and line numbers in findings

3. **Be Interactive**:
   - Present findings clearly before recommendations
   - Get alignment on severity of issues
   - Allow the user to prioritize what to fix
   - Don't fix things without discussing first

4. **Be Practical**:
   - Focus on what matters — don't nitpick style
   - Distinguish "must fix" from "nice to have"
   - Consider the cost of fixing vs the risk of not fixing
   - Think about maintenance and long-term implications

5. **Track Progress**:
   - Use TaskCreate to track validation tasks
   - Update todos as you complete each phase validation
   - Mark validation tasks complete when done

6. **Separate Automated vs Manual**:
   - Clearly distinguish what you verified automatically from what needs human testing
   - Run every automated check specified in the plan
   - Present manual criteria as a clear checklist for the user

## Context Management

After completing validation, check your context window utilization. If it exceeds 30%:
- Ensure the validation report is saved to disk
- Present a concise summary to the user
- Note that detailed findings are in the saved report file

## Sub-task Spawning Best Practices

When spawning research sub-tasks:

1. **Spawn multiple tasks in parallel** for efficiency
2. **Each task should be focused** on a specific aspect of validation
3. **Provide detailed instructions** including:
   - Exactly what to verify
   - The specific plan requirements to check against
   - Which files to examine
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

## Relationship to Other Commands

Recommended workflow:
1. `/implement` — Execute the implementation
2. `/commit` — Create atomic commits for changes
3. `/validate_plan` — Verify implementation correctness (you are here)
4. `/describe_pr` — Generate PR description

The validation works best after commits are made, as it can analyze the git history to understand what was implemented.

## Common Validation Patterns

### For Data Pipeline Changes:
- Verify tensor shapes match plan specifications
- Check `Dataset` and `DataLoader` configurations
- Run a training dry-run to confirm end-to-end flow
- Verify preprocessing / transform pipeline order

### For New Model Components:
- Verify `nn.Module` structure matches plan
- Check `forward()` pass logic and shapes
- Confirm integration with training loop
- Verify optimizer param groups include new parameters

### For Loss / Objective Changes:
- Verify loss computation matches plan formula
- Check gradient flow through new terms
- Confirm loss weighting and scaling
- Test with known inputs for expected outputs

### For Refactoring:
- Verify outputs match before/after
- Run existing test suite — no regressions
- Check that public interfaces are preserved
- Confirm no dead code left behind
