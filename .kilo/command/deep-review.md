---
description: Review current code modifications for bugs, regressions, convention breaks, frontend/backend contract issues and unintended changes. Read-only; modifies nothing.
---
Review the current code modifications.

Make no modifications of any kind. Use read/search tools and read-only `git`
(`git status`, `git diff`, `git log`, `git show`).

Steps:
1. Inspect the working tree changes: `git status` and `git diff` (include staged,
   unstaged, and relevant untracked files). Summarize the scope first.
2. For each change, read the surrounding code and its callers before judging.
3. Look for:
   - Bugs and logic errors.
   - Regressions to existing behaviour.
   - Project-convention violations (mixin architecture, module ownership, `ConfigVar`,
     `ActionScheduler`, config persistence, React/TS conventions, CSS-variable theming —
     see `docs/ARCHITECTURE.md` and the `AGENTS.md` files).
   - Frontend/backend compatibility: `window.pywebview.api` method names, JSON-serializable
     returns, `{"success": bool, "error": str}` shapes, and matching `window.onXxx` events.
   - Unsafe threading or shared-state changes.
   - Missing error handling.
   - Unintended or unrelated modifications, duplicated functionality, and secret exposure.
4. Report findings grouped by severity (Critical / High / Medium / Low), each with
   `file_path:line`, the relevant function, and a concise explanation. Separate confirmed
   bugs from potential risks.

Do not modify, stage, or commit anything.