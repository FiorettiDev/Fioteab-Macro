# Frontend — AI agent instructions

Scope: everything under `frontend/`. Read the root `AGENTS.md` and
`docs/ARCHITECTURE.md` first. These rules are additive and do not replace them.

## Stack & conventions
- React 19 + TypeScript (strict via `tsconfig`), bundled by Vite.
- Follow the existing file layout: `src/pages/`, `src/components/`, `src/contexts/`,
  `src/hooks/`, `src/utils/`, `src/paths/`, `src/assets/`.
- Match the style of neighbouring files (function components, hooks, existing naming).
- Keep components focused; extract shared UI into `components/` only when it is reused.

## Build architecture
- `vite.config.ts` uses `vite-plugin-singlefile`: the build inlines JS/CSS into a single
  `index.html` (`assetsInlineLimit` is raised so assets inline too).
- Output goes to `frontend/dist/`. `frontend/dist` and `lib/dist` are gitignored.
- Do not change the single-file build configuration or `base` without a clear reason.

## Pages, components and routing
- Tabs are registered in the `pages` map in `src/App.tsx`; the active tab renders the
  matching page component. Add a tab by creating a page in `pages/` and registering it
  there (and in `Sidebar` if it needs a nav entry).
- `App.tsx` also owns global `window.onXxx` listeners, theme application, and special
  window routing (`window=recorder`, `window=biome_confirm`, calibration overlays).
- Reuse shared components (`Sidebar`, `HeaderBar`, `ToggleSwitch`, `UpdateBanner`,
  `GlitchOverlay`, `CalibrationOverlay`) instead of re-implementing.

## Configuration & state
- Access config through `useConfig()` from `contexts/ConfigContext.tsx`
  (`config`, `saveConfig`, `saveConfigPatch`, `biomeColors`, `isMacroRunning`, …).
- Do not call `window.pywebview.api` for config when `useConfig` already covers it.
- `ConfigContext` serialises saves through a queue; preserve that behaviour.

## Theming
- Colours come from CSS variables (`App.css`, `index.css`, `fonts.css`) and the active
  `data-theme` attribute. Custom themes inject CSS variables from
  `config.custom_theme_data`.
- Do not hardcode colours that bypass the theme system.

## Python bridge (frontend/backend contract)
- Call the backend with `await window.pywebview.api.<method>(...args)`.
- The method name is the contract: when you add or rename a backend method, update every
  caller here, and coordinate the change with the Python side (`Api` in `main.py`).
- Backend calls return JSON-serializable values; handle `{"success": false, "error": ...}`.
- Python pushes events by calling `window.onXxx(...)`; register handlers with the exact
  same name. Do not rename existing handlers.
- In safe mode (`?safe_mode=1`) a `Proxy` forwards `pywebview.api.*` to the emergency HTTP
  server automatically — no extra work is needed for new methods.

## Build & sync procedure
- After any `.tsx`/`.css` change: `npm install` (once / when deps change), then
  `npm run build` from `frontend/`.
- Copy `frontend/dist/*` into `lib/dist` so the Python host serves the new UI (see root
  `AGENTS.md`). Keep `lib/dist` in sync — a stale/missing build silently falls back to a
  remote page.
- Lint with `npm run lint` (ESLint) before declaring work complete.

## Avoid
- Do not add npm dependencies without approval.
- Do not do unrelated UI refactors or restyle untouched components.
- Do not change application behaviour silently.