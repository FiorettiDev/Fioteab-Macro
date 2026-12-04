# Fioteab Macro — Architecture

This document describes how Fioteab Macro is actually built. It is intended for both
human developers and AI agents. Read it before making significant changes, and keep it
up to date when the architecture changes.

> Scope note: this is a practical map of the code, not an exhaustive API reference.
> When in doubt, read the referenced source files — they are the source of truth.

## 1. High-level shape

Fioteab Macro is a Windows-only desktop application that automates actions inside a
Roblox game. It is a **hybrid Python + web UI** application:

- **Backend (Python 3.8–3.14):** automation, computer-vision, OCR, input simulation,
  scheduling, configuration persistence, auto-update, and Discord integrations.
- **Frontend (React 19 + TypeScript + Vite):** the entire user interface, rendered in a
  native window.
- **Host (pywebview / WebView2):** a native Windows window that hosts the React UI and
  exposes the Python `Api` object to JavaScript.

```
+-------------------------------------------------------------+
|  pywebview window (WebView2 / EdgeChromium)                 |
|  +-------------------------------------------------------+  |
|  |  React 19 + TypeScript UI (single-file index.html)    |  |
|  |  - pages/  - components/  - contexts/ConfigContext    |  |
|  |  - window.pywebview.api  (JS -> Python calls)         |  |
|  |  - window.onXxx()        (Python -> JS events)        |  |
|  +-------------------------------------------------------+  |
+---------------------------|---------------------------------+
                            | js_api bridge (JSON-serializable)
+---------------------------v---------------------------------+
|  main.py                                                     |
|  - single-instance mutex, CLI flags, AppData bootstrap       |
|  - class Api: the JS bridge + window control + event emitters|
|  - emergency HTTP server (safe mode) + F1/F2 hotkeys         |
|  - launches webview with BiomeTracker created in background  |
+---------------------------|---------------------------------+
                            |
+---------------------------v---------------------------------+
|  biome_tracker/  (BiomeTracker, mixin architecture)          |
|  - lifecycle, config, detection, actions, webhook, remote,   |
|  - recorder, memory match, fishing, scheduler, base_support  |
|  - config.py: AppData config.json persistence + normalization|
+-------------------------------------------------------------+
```

## 2. Entry point — `main.py`

`main.py` is the process entry point (`if __name__ == "__main__": raise SystemExit(main())`).
Its responsibilities, in order:

1. **Version + environment.** Sets `current_version` (single source of truth for the
   version, surfaced to the UI via `get_macro_version()`), exports `COTEAB_*` env vars,
   toggles `DEBUG_TESTING_ENABLED` (controls the "Debug Testing" tab) and update behaviour.
2. **Single-instance lock.** Creates a named mutex (`CoteabMacroSingleInstance`) via
   `kernel32.CreateMutexW`. A second instance shows a message box and exits; a restart
   hand-off (`--coteab-old-pid`) waits for the old process to release the mutex.
3. **Runtime bootstrap.** Changes the working directory to `%LOCALAPPDATA%\CoteabMacro`
   (`APPDATA_BASE`), redirects stdout/stderr to `macro_logs.txt` (`LoggerWriter`), and
   prepares a per-session WebView2 user-data folder.
4. **Frontend resolution — `get_frontend_entry()`.** Finds the built `index.html` by
   probing a list of candidate `dist` directories (AppData, `frontend/dist`, `lib/dist`,
   etc.). If none is found it downloads a fallback page from the Fioteab GitHub `main`
   branch and caches it in AppData. This is why a missing local build silently falls back
   to a remote page — rebuild instead of assuming the rebrand is lost.
5. **`class Api`.** The bridge object handed to pywebview as `js_api`. See section 4.
6. **Emergency safe mode.** `_setup_emergency_server()` starts a localhost
   `ThreadingHTTPServer` that serves the same frontend and proxies `POST /api/<method>`
   to `Api` methods; `_setup_emergency_hotkey()` binds `ctrl+shift+f10` to open the UI in
   a browser. This is a recovery path when WebView2 fails.
7. **Window creation + background init.** `main()` creates the window immediately, then
   `webview.start(func=_background_init, ...)` constructs the `BiomeTracker` on a
   background thread, wires tracker callbacks to `Api` event emitters, and may self-rename
   the EXE or apply a startup auto-update (destroying the window to restart).
8. **Global hotkeys.** A polling thread maps F1 = start, F2 = stop.
9. **Shutdown.** `finally` stops detection, syncs config, and signals the hotkey thread.

`launch_app()` is an alternate/legacy launch path that builds the tracker and window
synchronously; `main()` is the path used in production.

## 3. `biome_tracker` — the backend package

### 3.1 Mixin composition

`BiomeTracker` is assembled from mixins. The chain is intentionally thin:

- `biome_tracker/core.py` → `class BiomeTracker(LegacyBiomeTracker)` (empty subclass).
- `biome_tracker/legacy_tracker.py` → `class LegacyBiomeTracker(...)` inherits, in order:
  `LifecycleMixin`, `ConfigMixin`, `DetectionMixin`, `ActionsMixin`, `WebhookMixin`,
  `RemoteMixin`, `RecorderMixin`, `MemoryMatchMixin`.

Each mixin is a plain class (no metaclass) that adds methods and expects shared state to
be initialised by `LifecycleMixin.__init__`. `LifecycleMixin.__init__` is the de-facto
constructor: it loads config, sets up `ConfigVar`s, locks, queues, threads, and counters
that every other mixin relies on. **New shared state belongs in `LifecycleMixin.__init__`.**

> Note: `mixin_gui.py` and `mixin_legacy_ui_fallback.py` both define a `GuiMixin` for the
> legacy Tkinter UI, but neither is part of `LegacyBiomeTracker`'s bases. The Tkinter GUI
> is a fallback only; the React UI is the real interface.

### 3.2 Module responsibilities

| Module | Responsibility |
|---|---|
| `core.py` | Thin `BiomeTracker` subclass. |
| `legacy_tracker.py` | Declares the mixin inheritance order. |
| `mixin_lifecycle.py` | Constructor: config load, `ConfigVar` creation, locks/queues/threads, counters, startup monitors. |
| `mixin_config.py` | `save_config()` and config merge/import logic; maps `ConfigVar`s and runtime state back into the persisted dict. |
| `mixin_detection.py` | Main detection loop, biome/aura detection, reconnect, OCR failsafe. |
| `mixin_actions.py` | Largest module: BR/SC/Biome Selector, merchant teleport, auto-pop buffs, Eden/Obby/Egg paths, daily quests, potion crafting, screenshots. |
| `mixin_webhook.py` | Discord webhook sending, embeds, status/summary messages, queue sender loop. |
| `mixin_remote.py` | Discord remote-control bot lifecycle and command handling. |
| `mixin_recorder.py` | Path recording / replay (obby + potion routes). |
| `memory_match.py` | Memory Match minigame mixin + logic. |
| `fishing.py` | Fishing mode loop and movement/sell helpers. |
| `egg_collect.py` | Egg route loading and replay. |
| `quest_board.py` | Quest board data loading and fuzzy matching. |
| `merchant_logs.py` | Merchant log parsing / cache monitor. |
| `base_support.py` | Shared primitives: `ConfigVar`, `ActionScheduler`, `CalibrationManager`, `SnippingWidget`, fuzzy-match helpers, constants. |
| `scheduler.py` | Re-exports `ActionScheduler`. |
| `config.py` | AppData `config.json` load/save, atomic writes, `auto_pop_biomes` normalization, workspace bootstrap. |
| `remote.py` | `RemoteCommand` data type. |
| `beta_auth.py` | Beta whitelist OAuth flow — **disabled / not wired in `main()`**; contains embedded auth material (sensitive). |
| `secret_method_to_get_free_robux.py` | Sensitive/irrelevant stub — do not touch or expose. |
| `fastflags.py`, `snipping.py`, `gui.py` | Small helpers / re-exports. |

### 3.3 Threading, scheduling and shared state

Concurrency is central. Key primitives:

- **`ActionScheduler`** (`base_support.py`): a single daemon worker thread with a
  `PriorityQueue`. Actions are serialised through `_action_lock` (an `RLock`) so only one
  scheduled action runs at a time; `_transition_lock` guards pause/cancel transitions.
  Use `self._action_scheduler.enqueue_action(fn, name=..., priority=...)` for mutually
  exclusive automation steps.
- **Detection threads:** `start_detection()` / `stop_detection()` manage
  `_detection_threads` and `_detection_stop_event`, guarded by `self.lock` and
  `_detection_start_lock`.
- **Fishing worker:** owned by `Api` (`_start_fishing_worker` / `_stop_fishing_worker`),
  coordinated with `_fishing_lock`, `_fishing_action_lock` (an `RLock`), an action queue,
  and `_fishing_stop_event`.
- **Other long-lived threads:** potion crafting, remote bot, daily-reward clock, merchant
  cache monitor, biome webhook sender, player-log sender, hotkey poll, emergency HTTP
  server.
- **`threading.Event` flags** are used pervasively for cross-thread signalling
  (`_anti_afk_wake_event`, `_daily_reward_*`, `_biome_confirm_evt`, etc.).

**Rule of thumb:** respect the existing lock when touching shared state; do not introduce
new threads when an `ActionScheduler` action or an existing worker will do.

### 3.4 Configuration persistence

- `config.py` owns the on-disk format. The live file is
  `%LOCALAPPDATA%\CoteabMacro\config.json` (`APPDATA_CONFIG`); a legacy
  `config.json`/`config_folder/config.json` is migrated on first run by
  `ensure_workspace_files()`.
- `load_config()` / `save_config()` take `_config_lock` and write **atomically**
  (temp file + `os.replace`). `save_config()` merges into the existing file rather than
  overwriting it, and always re-normalizes `auto_pop_biomes` via
  `normalize_auto_pop_biomes()`.
- `ConfigVar(config, key, default)` (in `base_support.py`) is a lightweight Tkinter-Var
  replacement: `.get()` reads `config[key]`, `.set(v)` writes it. Detection threads read
  settings through these without needing a UI thread. The React UI changes values by
  calling `Api.save_config` / `Api.save_config_patch`, which update `tracker.config` and
  persist.
- `Api.config_snapshot()` / `mark_config_dirty()` track whether the running config differs
  from the baseline (used to force a restart when a change requires it).

**Never edit `config.json` directly.** Add new settings through the existing
`ConfigVar` + `save_config` lifecycle so defaults, normalization, and persistence stay
consistent.

## 4. The `Api` bridge (Python ⇄ React contract)

`Api` (in `main.py`) is the single object exposed to JS as `window.pywebview.api`. It is
the contract between the two halves of the app.

### 4.1 JS → Python (method calls)

- Frontend calls `await window.pywebview.api.<method>(...args)`.
- Every public method must return a **JSON-serializable** value (dict / list / str /
  number / bool / None). pywebview marshals the return value back to JS.
- Methods that can fail return a status object (e.g. `{"success": bool, "error": str}`)
  rather than raising across the bridge.
- In safe mode there is no pywebview; `App.tsx` installs a `Proxy` that forwards each call
  to `POST /api/<method>` on the emergency HTTP server, which dispatches to the same `Api`
  method. **Any new `Api` method automatically works in safe mode** because of this proxy.

### 4.2 Python → JS (event callbacks)

- The backend pushes events by evaluating JS that calls a global function, guarded by an
  existence check, e.g.
  `window.onMacroStatus("RUNNING")`, `window.onConfigUpdated()`,
  `window.onStatsUpdated()`, `window.onBiomeUpdate("<BIOME>")`,
  `window.onShortcutEvent("START"|"STOP")`, `window.onUpdateAvailable(v, url)`,
  `window.onUpdateStatus(status)`, `window.onFishingFailsafeWarning(msg)`,
  `window.onCalibrationResult(data)`, `window.onNavigateTab(tabId)`.
- Emitters live in `Api` (`_emit_*` / `_safe_eval_js` → `window.evaluate_js`). The
  frontend registers the matching `window.onXxx` handlers in `App.tsx` /
  `ConfigContext.tsx`.
- Payloads are string-formatted into JS; complex payloads are `json.dumps`-ed first. Keep
  this convention when adding events.

### 4.3 Contract checklist when changing the bridge

1. Add/change the method on `Api` and keep the return JSON-serializable.
2. Update every frontend caller (`grep` for `pywebview.api.<name>`).
3. If adding an event, add the `window.onXxx` handler on the frontend and the `_emit_*`
   emitter on the backend.
4. Do not rename existing methods/identifiers without updating all callers — the name is
   the contract.

## 5. Frontend (React 19 + TypeScript + Vite)

- **Build:** Vite with `vite-plugin-singlefile` (`frontend/vite.config.ts`) inlines JS/CSS
  into a **single `index.html`**; `assetsInlineLimit` is raised so assets inline too.
  Output is `frontend/dist/`.
- **Structure (`frontend/src`):**
  - `main.tsx` — React root.
  - `App.tsx` — tab→page map, global `window.onXxx` listeners, safe-mode proxy, theme
    application, window-type routing (`recorder`, `biome_confirm`, calibration overlay).
  - `pages/` — one component per tab (Notice, Webhook, Calibrations, Misc, Fishing,
    Merchant, QuestBoard, MemoryMatch, AutoPopBuff, Auras, Movements, PotionCraft, Stats,
    Status, OtherFeatures, Customization, ThemeDesign, Credits, Donations, RemoteAccess,
    DebugTesting, plus `RecorderWindow`, `BiomeConfirmWindow`, `CalibrationOverlay`).
  - `components/` — shared UI: `Sidebar`, `HeaderBar`, `ToggleSwitch`, `UpdateBanner`,
    `GlitchOverlay`, `CalibrationOverlay`.
  - `contexts/ConfigContext.tsx` — loads/saves config via the bridge, holds macro run
    state and biome colors; exposes `useConfig()`.
  - `hooks/`, `utils/` (`webhookGuard.ts`), `paths/` (recorded routes), `assets/`.
  - `pywebview.d.ts` — minimal `window.pywebview` typing.
- **Theming:** CSS variables (`App.css`, `index.css`, `fonts.css`) drive all colours; the
  active theme is applied via `document.body[data-theme]` and, for custom themes, by
  injecting CSS variables from `config.custom_theme_data`. Preserve the CSS-variable
  theming model.
- **Config access:** components use `useConfig()` (`config`, `saveConfig`,
  `saveConfigPatch`, `biomeColors`, `isMacroRunning`, …). Do not call the bridge directly
  for config when `useConfig` already covers it.

## 6. Build & distribution

- **Frontend build (after any `.tsx`/`.css` change):**
  `cd frontend; npm install; npm run build`, then copy `frontend/dist/*` into `lib/dist`
  (see root `AGENTS.md`). `lib/dist` and `frontend/dist` are gitignored; the app falls
  back to a remote page if they are missing.
- **Executable build:** `build.ps1` builds the frontend, copies `frontend/dist` →
  `lib/dist`, then runs PyInstaller with `CoteabMacro-onefile.spec`. PyInstaller spec
  files: `CoteabMacro-onefile.spec` (used by `build.ps1`) and `FioteabMacro.spec`.
  The development note also documents a venv-based PyInstaller flow and a Nuitka option.
- **Publishing:** `scripts/publish-public.ps1` copies the compiled EXE into a separate
  public repo (`mattstellar/Coteab`) and pushes it. It is a publish step — never run it
  without explicit approval.
- **Auto-update:** the running app checks GitHub Releases
  (`FiorettiDev/Fioteab-Macro`) and can self-rename the EXE to the canonical name and
  apply an update, then restart.

## 7. External integrations

- **GitHub:** release checks + downloads (auto-update); raw content for biome/aura data and
  the frontend fallback page (`xVapure/Noteab-Macro` / Fioteab URLs).
- **Discord:** webhooks for status/summary/quest-board/merchant events; an optional
  remote-control bot (`py-cord`) driven by `remote_bot_token`.
- **Roblox / Windows:** window control and input via `pywin32`, `pyautogui`, `keyboard`,
  `mouse`, `pynput`, `AutoIt`; process termination for rejoin/failsafe.
- **OCR / vision:** `rapidocr_onnxruntime`, `opencv-python`, `numpy`, `mss`, `Pillow`.
- **Beta auth (disabled):** `beta_auth.py` + a Vercel endpoint; not wired into `main()`.

## 8. Compatibility-sensitive identifiers (do not rename)

These "Coteab" names are load-bearing for the update chain, single-instance behaviour, and
data paths. Renaming them breaks functionality:

- Mutex name `CoteabMacroSingleInstance`.
- CLI flags `--coteab-*` (e.g. `--coteab-old-pid`, `--coteab-target`,
  `--coteab-start-after-restart`) and the canonical `CoteabMacro.exe` target name.
- Environment variables `COTEAB_MACRO_VERSION`, `COTEAB_UPDATE_API_URL`,
  `COTEAB_UPDATES_DISABLED`, `WEBVIEW2_*`.
- Data folder `%LOCALAPPDATA%\CoteabMacro` and the WebView2 user-data folder under it.
- Default export filename `coteab_calibrations.json`; calibration export format strings.
- The `"coteab macro.exe"` process-name check in update logic.
- Content-source GitHub URLs (`xVapure/Noteab-Macro`, Fioteab repos).

Treat embedded authentication material (e.g. in `beta_auth.py`) as sensitive: never
expose, log, or commit it.

## 9. Where to make changes — file reference

| I want to change… | Edit here |
|---|---|
| App version / update URL / debug-testing toggle | `main.py` (top constants) |
| A backend method callable from the UI | `Api` in `main.py` (+ update frontend caller) |
| A Python→JS event | add `_emit_*` in `Api` (`main.py`) + `window.onXxx` in `App.tsx`/`ConfigContext.tsx` |
| A persisted setting / default | `ConfigVar` in `mixin_lifecycle.py` + save mapping in `mixin_config.py` + normalization in `config.py` |
| Config file format / atomic save / migration | `biome_tracker/config.py` |
| Detection loop / reconnect / OCR failsafe | `biome_tracker/mixin_detection.py` |
| BR/SC/selector, merchant, auto-pop, paths, quests, potions | `biome_tracker/mixin_actions.py` |
| Fishing behaviour | `biome_tracker/fishing.py` (+ `Api` fishing worker in `main.py`) |
| Discord webhooks/embeds | `biome_tracker/mixin_webhook.py` |
| Remote-control bot | `biome_tracker/mixin_remote.py` (+ `remote.py`) |
| Path recording/replay | `biome_tracker/mixin_recorder.py` |
| Memory Match | `biome_tracker/memory_match.py` |
| A new shared lock/queue/thread/counter | `LifecycleMixin.__init__` in `mixin_lifecycle.py` |
| A new React page/tab | `frontend/src/pages/*` + register in `App.tsx` `pages` map + `Sidebar` |
| Shared UI component | `frontend/src/components/*` |
| Theming / CSS variables | `frontend/src/App.css`, `index.css`, `fonts.css` |
| Config in the UI | `frontend/src/contexts/ConfigContext.tsx` via `useConfig()` |
| Frontend build config | `frontend/vite.config.ts` |
| EXE build | `build.ps1`, `CoteabMacro-onefile.spec`, `FioteabMacro.spec` |
| Publishing the EXE | `scripts/publish-public.ps1` (approval required) |

## 10. Known inconsistencies (documented, not fixed here)

- `.gitignore` lists `CHANGESLOG.MD` and `TEMP.md`, yet both files exist in the working
  tree and `TEMP.md` is part of the documented build-safety workflow in `AGENTS.md`. The
  result is that edits to `TEMP.md` are not tracked by Git. This is intentional for now —
  do not "fix" `.gitignore` or the documentation workflow without explicit approval.
- There is currently **no configured Python test or lint framework**; the frontend has
  ESLint (`npm run lint`) but the Python side has none. Do not assume a Python test/lint
  command exists.