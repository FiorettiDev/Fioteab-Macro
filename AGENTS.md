# Agent rules for this repo

## Branches and worktrees (IMPORTANT)
- `migrated` is the active Fioteab fork. Do all fork work in the primary checkout (the folder containing this file).
- `main` is a separate branch with UNRELATED history, used only to host the Notice file. It is checked out in a dedicated git worktree — find it with `git worktree list`.
- NEVER switch to `main` (`git checkout main` / `git switch main`) inside the primary `migrated` checkout. Because the histories are unrelated, switching dumps thousands of untracked files into the working tree.
- To edit `main` (e.g., `assets/noticetabcontents.txt`), use the dedicated `main` worktree, or run `git -C <main-worktree-path> <cmd>`.
- Do NOT merge `main` and `migrated` into each other. They must stay separate.
- Do not run `git clean -fdx` or `git add -A` on `main` from the primary checkout.

## Build
- After any frontend (`.tsx` / `.css`) change, rebuild the UI: `cd frontend; npm install; npm run build`, then copy `frontend/dist/*` into `lib/dist`.
- `lib/dist` and `frontend/dist` are gitignored. If they are missing, the app falls back to a remote Coteab page — rebuild instead of assuming the rebrand is lost.

## Git
- Do not push unless explicitly asked.