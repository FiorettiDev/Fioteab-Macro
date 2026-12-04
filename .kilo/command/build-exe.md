---
description: Safely build the executable following AGENTS.md. Checks TEMP.md and DEBUG_TESTING_ENABLED first and halts for a decision if testing features or debug mode are present. Never publishes or pushes.
---
Build the Fioteab Macro executable using the existing build workflow. Follow the root
`AGENTS.md` build and testing-feature rules exactly. Do NOT run any build during setup —
this command is the reusable workflow.

## Pre-build safety checks (must run BEFORE building)
1. **Inspect `TEMP.md`.** If it lists any temporary testing features (i.e. anything other
   than "None currently."), **STOP**. Tell the user testing features still exist and ask
   whether to remove the temporary testing feature or keep it as a permanent testing
   feature. Do not build until the user decides. Never remove testing features or edit
   `TEMP.md` automatically.
2. **Check `DEBUG_TESTING_ENABLED` in `main.py`.** If it is set to `True`, **STOP**. Tell
   the user it is enabled and ask whether it needs to be disabled. Do not build until the
   user decides. Never set it to `False` automatically.

If both checks pass (no testing features listed and `DEBUG_TESTING_ENABLED = False`),
proceed.

## Build workflow (preserve existing conventions)
- Run the existing PowerShell build script from the project root: `.\build.ps1`
  (it builds the frontend with `npm run build`, copies `frontend/dist` into `lib/dist`,
  then runs PyInstaller with `CoteabMacro-onefile.spec`).
- If the frontend or dependencies changed and `build.ps1` is not used, the manual
  equivalent is: `cd frontend; npm install; npm run build`, then copy `frontend/dist/*`
  into `lib/dist`, then run PyInstaller per the spec.
- Report the output path on success and any errors on failure.

## Never do
- Do not push, publish, or run `scripts/publish-public.ps1`.
- Do not modify generated build outputs (`lib/dist`, `frontend/dist`, `dist`, `build`,
  `venv_build`) directly; only the build workflow may generate them.
- Do not disable debug mode or remove testing features without the user's explicit choice.