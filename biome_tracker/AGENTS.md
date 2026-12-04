# Backend (`biome_tracker`) — AI agent instructions

Scope: everything under `biome_tracker/`. Read the root `AGENTS.md` and
`docs/ARCHITECTURE.md` first. These rules are additive and do not replace them.

## Mixin architecture
- `BiomeTracker` (`core.py`) → `LegacyBiomeTracker` (`legacy_tracker.py`) → mixins:
  `LifecycleMixin`, `ConfigMixin`, `DetectionMixin`, `ActionsMixin`, `WebhookMixin`,
  `RemoteMixin`, `RecorderMixin`, `MemoryMatchMixin`.
- Mixins are plain classes that rely on shared state created in
  `LifecycleMixin.__init__`. Add new shared state (locks, queues, events, counters,
  `ConfigVar`s) there.
- Put new functionality in the mixin that owns the concern (see the module table in
  `docs/ARCHITECTURE.md`); do not create parallel modules for existing concerns.

## Module responsibilities (summary)
- `mixin_lifecycle.py` — constructor, shared state, startup monitors.
- `mixin_config.py` — `save_config()` and mapping of state/`ConfigVar`s into the persisted
  dict.
- `mixin_detection.py` — detection loop, reconnect, OCR failsafe.
- `mixin_actions.py` — BR/SC/selector, merchant, auto-pop, paths, quests, potions,
  screenshots.
- `mixin_webhook.py` — Discord webhooks/embeds and the sender queue.
- `mixin_remote.py` — Discord remote-control bot.
- `mixin_recorder.py`, `memory_match.py`, `fishing.py`, `egg_collect.py`,
  `quest_board.py`, `merchant_logs.py` — feature logic.
- `base_support.py` — `ConfigVar`, `ActionScheduler`, `CalibrationManager`, fuzzy-match
  helpers, shared constants.
- `config.py` — AppData `config.json` persistence and `auto_pop_biomes` normalization.

## Threading, locks & shared state
- Serialise mutually exclusive work through `self._action_scheduler.enqueue_action(...)`.
- Respect existing locks (`self.lock`, `_detection_start_lock`, `_fishing_lock`,
  `_fishing_action_lock` (RLock), `_config_lock`, `_action_lock`) and `threading.Event`
  flags; do not bypass them or add ad-hoc locks for the same state.
- Do not spawn new threads when an existing worker, scheduled action, or event suffices.
- Always consider cross-thread visibility when reading/writing shared attributes.

## `ConfigVar` conventions
- Define new settings as `ConfigVar(self.config, "key", default)` alongside the others in
  `mixin_lifecycle.py`, and read them via `self.<name>_var.get()`.
- Add the key to the save mapping in `mixin_config.py` so it persists, and to any
  normalization needed in `config.py`.
- Do not read/write `self.config` directly for values that already have a `ConfigVar`.

## Configuration persistence rules
- Never edit the runtime `config.json` by hand.
- Persist only through `config.py`'s `load_config` / `save_config` (atomic write, lock,
  merge, `auto_pop_biomes` normalization) or `Api.save_config*` in `main.py`.
- Preserve the merge-not-overwrite behaviour and the "skip save when config looks empty"
  guard in `mixin_config.py`.

## Error handling
- Follow the existing pattern: catch expected exceptions locally, log via
  `self.append_log(...)` / `self.error_logging(...)`, and keep the loop/thread alive.
- Do not let exceptions escape background threads silently; use the surrounding
  try/except/log conventions already present in the module.

## JavaScript bridge considerations
- Backend state changes that the UI must reflect go through `Api` emitters
  (`_emit_*` → `window.onXxx`) or the tracker callbacks wired in `main.py`
  (`on_stats_update`, `on_biome_update`, `on_update_available`, `on_status_change`,
  `on_merchant_cache_event`, …).
- Keep bridge payloads JSON-serializable; complex payloads must be `json.dumps`-ed.
- The method/event names are contracts — coordinate renames with the frontend.

## Sensitive authentication files
- `beta_auth.py` and `secret_method_to_get_free_robux.py` may contain embedded secrets or
  tokens. Never print, log, copy, or commit their contents. Do not wire `beta_auth` in
  without explicit approval.
- Remote bot tokens and webhook URLs are sensitive; never expose them.

## Coteab compatibility requirements
- Do not rename compatibility identifiers: mutex `CoteabMacroSingleInstance`, `--coteab-*`
  CLI flags, `CoteabMacro.exe` canonical name, `COTEAB_*` env vars,
  `%LOCALAPPDATA%\CoteabMacro` paths, `coteab_calibrations.json`, the `"coteab macro.exe"`
  process check, and content-source GitHub URLs (see `docs/ARCHITECTURE.md` §8).

## Avoid
- Do not add third-party dependencies without approval.
- Do not do unrelated refactors or duplicate existing helpers.
- Do not silently change behaviour; verify changes before declaring work complete.