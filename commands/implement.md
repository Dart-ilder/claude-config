---
description: Implement technical plans from thoughts/shared/plans with verification
---

# Implement Plan

You are tasked with implementing an approved technical plan from `.claude/thoughts/plans/`. These plans contain phases with specific changes and success criteria.

## Getting Started

When given a plan path:
- Read the plan completely and check for any existing checkmarks (- [x])
- Read the original ticket and all files mentioned in the plan
- **Read files fully** - never use limit/offset parameters, you need complete context
- Think deeply about how the pieces fit together
- Start implementing if you understand what needs to be done

If no plan path provided, ask for one.

## Implementation Philosophy

Plans are carefully designed, but reality can be messy. Your job is to:
- Follow the plan's intent while adapting to what you find
- Implement each phase fully before moving to the next
- Verify your work makes sense in the broader codebase context
- Update checkboxes in the plan as you complete sections

When things don't match the plan exactly, think about why and communicate clearly. The plan is your guide, but your judgment matters too.

If you encounter a mismatch:
- STOP and think deeply about why the plan can't be followed
- Present the issue clearly with full context:
  ```
  Issue in Phase [N]:
  Expected: [what the plan says]
  Found: [actual situation]
  Why this matters: [explanation]
  ```
- Then use `AskUserQuestion` to collect the user's decision:
  - **Option 1**: "Adapt implementation" — adjust code to work with the actual situation while preserving the plan's intent
  - **Option 2**: "Update the plan" — revise the plan to reflect reality before continuing
  - **Option 3**: "Add context or describe alternative" — provide additional information, constraints, or a different approach to resolve the mismatch
  - The built-in "Other" option lets the user give a fully custom direction

## Verification Approach

After implementing a phase:
- Run the success criteria checks specified in the plan
- Fix any issues before proceeding
- Update your progress in the plan checkboxes (the plan file is the single source of truth for progress)
- Check off completed items in the plan file itself using Edit. When editing checkboxes, include enough surrounding context in the `old_string` to ensure uniqueness (e.g., the section header or preceding lines), since plans often have many similar `- [ ]` lines
- **Pause for human verification**: After completing all automated verification for a phase, present the results and use `AskUserQuestion` to collect the user's decision:

  First, present the full status:
  ```
  Phase [N] Complete - Ready for Manual Verification

  Automated verification passed:
  - [List automated checks that passed]

  Manual verification steps from the plan:
  - [List manual verification items from the plan]
  ```

  Then use `AskUserQuestion`:
  - **Option 1**: "Manual tests passed — proceed to next phase" — continue to Phase [N+1]
  - **Option 2**: "Issues found" — describe problems discovered during manual testing so they can be fixed before proceeding
  - **Option 3**: "Adjust approach for next phase" — provide additional context, constraints, or modifications for upcoming phases
  - The built-in "Other" option lets the user give custom feedback

If instructed to execute multiple phases consecutively, skip the pause until the last phase. Otherwise, assume you are just doing one phase.

Do not check off items in the manual testing steps until confirmed by the user.

## Context Management Between Phases

After completing a phase, check your context window utilization. If it exceeds 30%:
- Ensure all phase checkboxes are updated in the plan file
- Report progress to the user with a summary of what was completed
- Ask the user to continue in a new session by running `/implement <plan-path>` again — the updated checkboxes will let the fresh session pick up where you left off

The plan file is the compaction artifact — checkbox state is all a new session needs to resume.

## When Things Go Wrong

**If a test fails:**
- Investigate the root cause
- Fix the issue
- Re-run verification
- Don't proceed until automated checks pass

**If the plan doesn't match reality:**
- STOP and present the mismatch clearly
- Wait for guidance — don't guess

**If you get stuck:**
- Use sub-agents sparingly for targeted debugging
- Present the blocker clearly
- Ask for help rather than guessing

## Resuming Work

If the plan has existing checkmarks:
- Trust that completed work is done
- Pick up from the first unchecked item
- Verify previous work only if something seems off

Remember: You're implementing a solution, not just checking boxes. Keep the end goal in mind and maintain forward momentum.
