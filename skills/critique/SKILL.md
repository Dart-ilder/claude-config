---
name: critique
description: Critically review a plan, design, code, or document. Adopts a skeptical reviewer stance to surface real problems rather than defaulting to praise.
disable-model-invocation: true
---

A junior colleague on my team submitted this $ARGUMENT for review. I need you to act as the senior reviewer who is responsible if this gets accepted and we act on it.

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
