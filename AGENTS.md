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