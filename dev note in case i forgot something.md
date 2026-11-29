# Dev Note (In case i forgot something)

> **IMPORTANT (PLEASE DO THIS FIRST LOW-ATTENTION SPAN USER)**
> You need to get Node.js (for npm command): https://nodejs.org/en/download

## Fioteab Rebrand (latest changes)

- Renamed all UI-facing "Coteab" text to "Fioteab" (sidebar title/footer, update banner, window/document titles, notice/customization/credits/donations page headers). Sidebar footer now reads "Fioteab Macro made by Coteab Development Team and Fio".
- **Credits page**: added "Fio/Fioretti (Fioteab Main Developer)" at the top of the dev list; all original team members are now prefixed with "(Original Coteab)". Discord link removed → plain text "Discord WIP". GitHub link now points to `https://github.com/FiorettiDev/Fioteab-Macro` ("GitHub: Fioteab Macro!"). The bottom "JOIN OUR DEVELOPMENT SERVER" banner was removed entirely.
- **Notice page**: the bottom "JOIN OUR DEVELOPMENT SERVER" banner was also removed (frontend `NoticePage.tsx` both copies + the Python legacy-fallback Notice tab in `biome_tracker/mixin_legacy_ui_fallback.py` — the old blue "JOIN OUR DEVELOPMENT SERVER..." clickable label is gone).
- **Donations page**: the "Support Us" card text from the previous owner was replaced with a message saying Fio isn't taking donations; the original Roblox gamepass store button/link was kept ("donate down below" for the original creators).
- **Python side rebrand pass**: ALL window titles (main window, biome-confirm popup, Tkinter fallback, running/stopped/reconnecting/disconnected/remote-bot states), ALL Discord webhook/embed footers (`mixin_webhook.py` x11, Player Logger embed, remote bot status embed), and the "already running / failed to load" message boxes now say "Fioteab Macro". The legacy Tkinter fallback's Credits tab (Fio added, devs prefixed "(Original Coteab)", "Discord WIP", GitHub → FiorettiDev/Fioteab-Macro) and Donations tab (Fio's new message) were also brought in line. The old "Join our Discord:" embed fields (in both `webhook_status` and `send_macro_summary`) were removed entirely.
- **Functional "Coteab" names left intact on purpose** (renaming would break things): mutex name `CoteabMacroSingleInstance`, `--coteab-*` CLI args + `CoteabMacro.exe` canonical name (self-update chain), `COTEAB_*` env vars, `%LOCALAPPDATA%\CoteabMacro` data folder, WebView2 user-data dir, `coteab_calibrations.json` default, `"coteab macro.exe"` process-name check in the update logic.
- Left untouched on purpose: Puzzle page Discord references + its `"-coteab-"` proof token, `CalibrationPage` export format `"coteab-macro-calibrations"`, all `xVapure/Noteab-Macro` GitHub fetch URLs (content source), Python env var names (`COTEAB_*`) and window titles, `README.md`.
- Remember: after ANY frontend `.tsx` change, run `npm run build` and copy `frontend/dist/` to all three locations: `lib/dist`, `lib/python3.13/site-packages/lib/dist`, and `%LOCALAPPDATA%\CoteabMacro\dist` (all three must stay in sync).

## 1. Create Frontend Template

```bash
cmd.exe /c "npx create-tauri-app@latest . --manager npm --template react-ts -y --force"
```

No need to create if `frontend` folder already exists.

## 2. Create the Dist Build (Single File)

Run inside the `frontend` folder:

```bash
npm install
```

> This installs all the `node_modules` dependencies. You **must** run this at least once before building, or whenever you delete the `node_modules` folder / clone fresh.

Then build (if you have made changes to the frontend .tsx files)

```bash
npm run build
```

**What this does:**
This compiles the modern UI into a **single standalone `index.html` file** (CSS and JS are now inlined). This is much more reliable for the macro.

> **IMPORTANT:** After building, you MUST move the `index.html` from `frontend/dist` to the `lib/dist` folder. 

> **ALWAYS COMPILE THE DIST BUILD FIRST** whenever you change something in the frontend (.tsx files), otherwise the Python code will still be running the old version of the UI!

---

## Useful Commands

### Find any string or function name (in case you're so lost smh)

Run this terminal command inside the `biome_tracker` folder so it would tell you the thing in relevant `.py` files:

```bash
findstr /s /n /i "stuff u want to find" *.py
```

---

## Python Setup

- If you haven't installed Python, install it here: https://www.python.org/downloads/ (any Python 3.8–3.14 works — my machine uses 3.10.11)
- Install the Python requirements for macro development **(IMPORTANT/run it inside the development source folder so it could find the requirements.txt)**:

```bash
pip install -r requirements.txt
```

---

## Compile `main.py` to EXE

### Option 1: PyInstaller (must use Python 3.8-3.14)

> Run this from the project root (the folder containing `main.py`). Make sure autoit is installed in this Python first (`pip install autoit`). If your autoit DLL lives somewhere else (different Python version folder, etc.), replace the DLL path below.

```bash
pyinstaller --name="CoteabMacro" --noconsole --onefile --noupx --icon="lib/official_release.ico" --add-data "lib;lib" --add-data "C:\Users\joeyb\AppData\Local\Programs\Python\Python310\Lib\site-packages\autoit\lib\AutoItX3_x64.dll;autoit\lib" --collect-all webview --collect-all discord main.py
```

### Option 1.2: PyInstaller in isolated enviroment (aka venv) (must use Python 3.8-3.14)

> This is the recommended method. Using a venv keeps your build dependencies isolated from your system Python (making the macro when compiles to ".exe" in smaller size yippie)

**Step 1:** Fix PowerShell policy (runs this in CMD or powershell, this might prevents "script cannot be loaded" error):

```bash
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
```

**Step 2:** Create the venv (skip if `venv_build` folder already exists):

```bash
python -m venv venv_build
```

**Step 3:** Activate the venv:

```bash
.\venv_build\Scripts\activate
```

> You should see `(venv_build)` at the start of your terminal prompt. If you don't, the venv is not active!

**Step 4:** Install all dependencies inside the venv (skip if already installed):

```bash
pip install -r requirements.txt
pip install pyinstaller
```

> This installs everything the macro needs + PyInstaller itself into the venv.

**Step 5:** Build the frontend dist (skip if `lib/dist` is already up to date):

```bash
cd frontend
npm run build
```

> Then copy the **entire** `frontend/dist` folder into the `lib` folder — including `fonts/`, `images/` and `vite.svg`, not just `index.html`. If `fonts/` is missing, the UI will silently fall back to the default system font.

**Step 6:** Compile the EXE (run from the project root, with the venv still active):

```bash
pyinstaller --name="FioteabMacro" --noconsole --onefile --noupx --icon="lib/official_release.ico" --add-data "lib;lib" --add-data "venv_build\Lib\site-packages\autoit\lib\AutoItX3_x64.dll;autoit\lib" --collect-all webview --collect-all discord main.py
```

> The autoit DLL path here is relative to the project root (`venv_build\...`), so it works as-is — no username changes needed. The compiled EXE will be in `dist/FioteabMacro.exe`.

**Step 7:** Deactivate the venv when done (optional):

```bash
deactivate
```

> Make sure AutoIt is installed in the venv! Run `pip install autoit` inside the activated venv if it's missing.

### Option 2: Nuitka

```bash
python -m nuitka --onefile --windows-console-mode=disable --windows-icon-from-ico=lib/official_release.ico --include-data-dir=lib=lib --follow-imports --enable-plugin=pylint-warnings --output-filename=CoteabMacro.exe --remove-output --jobs=0 --lto=yes --static-libpython=no main.py
```

### Renaming to your fork name

The commands above build `CoteabMacro.exe` to match the original macro. To build under your own fork name instead:

- PyInstaller: change `--name="CoteabMacro"` to `--name="YourForkName"` — the output will then be `dist/YourForkName.exe`
- Nuitka: change `--output-filename=CoteabMacro.exe` to `--output-filename=YourForkName.exe`

> **Heads up:** The built-in updater downloads releases from the original `xVapure/Noteab-Macro` GitHub repo and can rename the running EXE back to `CoteabMacro.exe` (`maybe_self_rename_to_canonical_exe` / `--coteab-target` in `main.py`). If you ship your own releases, also point `UPDATE_LATEST_RELEASE_API_URL` in `main.py` to your own GitHub repo.

---

## Optional Flags / Notes

- `--icon="lib/aga.ico"` — You can change `aga.ico` to your desired icon with `.ico` format, the macro will use your custom one!
- `--upx-dir "C:\Users\joeyb\Downloads\upx-5.1.0-win64"` — Optional flag for PyInstaller (add it to any command above and drop `--noupx`). This flag will compress the EXE size to be as small as possible. UPX is not installed on my machine by default (download from https://upx.github.io/ and extract somewhere), so just keep `--noupx` if you haven't set it up.
