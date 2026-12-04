# Agent rules for this repo

## Branches
- `migrated` is the active Fioteab fork (the default working branch).
- `main` is a separate branch with UNRELATED history, used only to host the Notice file (`assets/noticetabcontents.txt`).
- You may switch between `main` and `migrated` in this folder. The other branch's files are hidden via `.git/info/exclude`, so switching stays clean (no untracked flood).
- Do NOT merge `main` and `migrated` into each other. They must stay separate.
- Do not run `git clean -fdx` — it would delete the other branch's ignored files and the build output.

## Making changes
- When asked to make changes, first switch to the `in-dev` branch.
- Verify `in-dev` and `migrated` are the same (same tip / no divergence). If they are not the same, determine which one is newer and alert the user before proceeding.
- If they are the same, proceed with the changes, and notify the user of the branch check and its result.

## Build
- After any frontend (`.tsx` / `.css`) change, rebuild the UI: `cd frontend; npm install; npm run build`, then copy `frontend/dist/*` into `lib/dist`.
- `lib/dist` and `frontend/dist` are gitignored. If they are missing, the app falls back to a remote Coteab page — rebuild instead of assuming the rebrand is lost.

## Temporary testing features
- Whenever a temporary testing feature is added, add a note about it to `TEMP.md` and put the feature inside the "Debug Testing" tab.
- Whenever asked to turn off auto updates, also add a note about it to `TEMP.md`.
- When asked to build an exe, if `TEMP.md` contains any testing features, halt the build and tell the user testing features still exist, then ask whether to remove the temporary testing feature or keep them as a permanent testing feature. Do not build until the user decides.
- When asked to build to an exe, if `DEBUG_TESTING_ENABLED` is set to `True` in `main.py`, halt the build and tell the user it is enabled, then ask whether it needs to be disabled. Do not build until the user decides.
- When a testing feature is kept permanently or removed, remove its entry from `TEMP.md`.

## Git
- Do not push unless explicitly asked.

---

# Additional AI development instructions (Fioteab Macro)

> Everything above this line is the original, authoritative rule set and must remain intact.
> This section is additive guidance for AI agents working in this repository. It does not
> replace or relax any rule above; where they conflict, the rules above win.

## Architecture awareness
- Read `docs/ARCHITECTURE.md` before implementing significant changes.
- Understand the existing architecture before modifying code (Python + pywebview + React).
- Inspect related files, dependencies and callers before editing; the JS↔Python bridge and
  the mixin composition are contracts, not suggestions.
- Reuse existing implementations (mixins, `ActionScheduler`, `ConfigVar`, shared
  components, `useConfig`) where appropriate instead of writing new ones.

## Backend development
- Keep the existing mixin-based architecture (`BiomeTracker` → `LegacyBiomeTracker` → mixins).
- Put new functionality in the appropriate existing module (see the file-reference table in
  `docs/ARCHITECTURE.md`); do not create parallel modules for existing concerns.
- Avoid unnecessarily expanding `main.py`; prefer the relevant `biome_tracker` mixin.
- Respect existing threading, locking and event patterns (e.g. `ActionScheduler`,
  `_detection_start_lock`, `_fishing_action_lock`, `threading.Event` flags). Do not add new
  threads when an existing worker or scheduled action suffices.
- Follow existing `ConfigVar` conventions for any new setting; wire it into
  `mixin_lifecycle.py` and the save mapping in `mixin_config.py`.

## Frontend development
- Follow existing React 19 + TypeScript conventions and file layout (`pages/`,
  `components/`, `contexts/`, `hooks/`, `utils/`).
- Reuse existing components and shared context (`useConfig`) rather than duplicating UI.
- Preserve CSS variable theming (`data-theme` + CSS custom properties); do not hardcode
  colours that bypass the theme system.
- Respect the existing Vite single-file build configuration (`vite-plugin-singlefile`).

## Python/React communication
- Preserve the existing `window.pywebview.api` bridge contract.
- When adding or changing API methods, inspect and update their frontend callers (grep for
  `pywebview.api.<name>`); the method name is the contract.
- Preserve JSON-serializable return values; return `{"success": bool, "error": str}`-style
  objects for operations that can fail.
- Respect existing Python-to-JavaScript event conventions (`window.onXxx` handlers +
  `_emit_*` emitters via `evaluate_js`).

## Configuration
- Never modify runtime `config.json` directly.
- Follow existing configuration loading, saving and normalization patterns
  (`biome_tracker/config.py`, atomic writes, `auto_pop_biomes` normalization).
- Add new configuration variables to the appropriate existing lifecycle and persistence
  implementations (defaults, `ConfigVar`, save mapping, normalization).

## Safe development
- Investigate before implementing.
- Avoid unrelated refactoring and do not duplicate existing functionality.
- Do not introduce dependencies without approval.
- Never silently change application behaviour.
- Never invent functionality or assume an implementation exists.
- Distinguish confirmed facts from assumptions; say when something is unverified.
- Verify changes before declaring tasks complete.

## Compatibility and sensitive areas
- Do not rename Coteab identifiers involved in executable naming, auto-updates,
  single-instance behaviour or AppData paths without explicit approval (see
  `docs/ARCHITECTURE.md` §8).
- Treat authentication secrets as sensitive; never expose or log embedded secrets
  (e.g. in `beta_auth.py`, `secret_method_to_get_free_robux.py`, remote bot tokens).
- Preserve existing build and Git restrictions (no `git push`, no `git clean -fdx`, no
  merging `main`/`migrated`, no publishing via `scripts/publish-public.ps1` without
  approval).

## Known project inconsistencies
- `.gitignore` lists `CHANGESLOG.MD` and `TEMP.md`, yet both exist in the tree and `TEMP.md`
  drives the build-safety workflow above; edits to `TEMP.md` are not tracked by Git. Do not
  silently change `.gitignore` or the documentation workflow.
- There is currently no configured Python test or lint framework (frontend has ESLint via
  `npm run lint`; Python has none). Do not assume a Python test/lint command exists.