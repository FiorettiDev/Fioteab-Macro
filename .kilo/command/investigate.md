---
description: Investigate existing functionality before implementing. Traces files, data flow, dependencies, callers and constraints. Read-only; makes no modifications.
---
Investigate the existing implementation relevant to: $ARGUMENTS

Goal: build an accurate picture of how the current code works BEFORE any change is made.
Make no modifications of any kind.

Do all of the following and report findings:

1. **Locate relevant files** — use `grep`/`glob` to find the modules, functions and
   components involved (search `main.py`, `biome_tracker/`, and `frontend/src/`).
2. **Trace data flow** — follow inputs to outputs (e.g. a `window.pywebview.api.<method>`
   call into `Api` in `main.py`, then into the relevant `biome_tracker` mixin, and any
   `window.onXxx` events emitted back).
3. **Inspect dependencies and callers** — find every caller of the functions/methods
   involved and note what depends on them.
4. **Find existing implementations** — identify helpers, mixins, `ConfigVar`s,
   `ActionScheduler` usage, shared components or `useConfig` state that already solve the
   problem, so they can be reused instead of duplicated.
5. **Identify architectural constraints** — note mixin ownership, threading/locks,
   config persistence, the JS↔Python bridge contract, theming, and any Coteab
   compatibility identifiers that must not change (see `docs/ARCHITECTURE.md`).
6. **Report uncertainties** — explicitly list anything you could not verify from the
   source.

Output: a concise findings report with `file_path:line` references, the data-flow summary,
reusable pieces, constraints, and open questions. Do not propose or apply edits.