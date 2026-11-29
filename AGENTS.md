# Agent rules for this repo

## Branches
- `migrated` is the active Fioteab fork (the default working branch).
- `main` is a separate branch with UNRELATED history, used only to host the Notice file (`assets/noticetabcontents.txt`).
- You may switch between `main` and `migrated` in this folder. The other branch's files are hidden via `.git/info/exclude`, so switching stays clean (no untracked flood).
- Do NOT merge `main` and `migrated` into each other. They must stay separate.
- Do not run `git clean -fdx` — it would delete the other branch's ignored files and the build output.

## Build
- After any frontend (`.tsx` / `.css`) change, rebuild the UI: `cd frontend; npm install; npm run build`, then copy `frontend/dist/*` into `lib/dist`.
- `lib/dist` and `frontend/dist` are gitignored. If they are missing, the app falls back to a remote Coteab page — rebuild instead of assuming the rebrand is lost.

## Git
- Do not push unless explicitly asked.