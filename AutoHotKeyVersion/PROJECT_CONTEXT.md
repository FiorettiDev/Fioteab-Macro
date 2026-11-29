# Fioteab Macro — AutoHotKey v1.1 Remake
## Project Context for LLM Handoff

### 1. Project Overview
- **Original**: Python-based Fioteab Macro (fork of Noteab's Biome Macro) for Roblox Sol's RNG
- **Target**: AutoHotKey v1.1 remake with identical functionality
- **Location**: All new code lives in `AutoHotKeyVersion/` (everything outside is read-only)
- **Language**: English only (all UI text, webhook embeds, error messages)

### 2. File Structure
```
AutoHotKeyVersion/
├── FioteabMacro.ahk          # Entry point: mutex, Tesseract check, hotkeys, main loop
├── config.json               # User config (runtime, interchangeable with Python version)
├── config_schema.json        # Reference: documented config schema
├── PROJECT_CONTEXT.md        # THIS FILE — LLM handoff document (updated each phase)
├── assets/
│   └── icon.ico              # App icon
└── lib/
    ├── json.ahk              # JSON decoder/encoder (interchangeable with Python json module)
    ├── config.ahk            # Config load/save, defaults, normalization
    ├── ocr.ahk               # Tesseract CLI wrapper: capture region → run → parse → cleanup
    ├── screenshot.ahk        # Screen capture to temp PNG files
    ├── webhook.ahk           # Discord webhooks with multipart image attachments (WinHttp COM)
    ├── gui.ahk               # Native AHK GUI: all tabs, controls, status updates
    ├── detection.ahk         # Roblox log polling, biome detection, auto-pop, rare biome popup
    ├── actions.ahk           # Mouse/keyboard automation, merchant, potion crafting, inventory, aura
    ├── fishing.ahk           # Fishing automation loop, selling, failsafe, BR/SC, merchant OCR
    ├── recorder.ahk          # Macro record/playback (mouse + keyboard events with timing)
    └── updater.ahk           # Auto-update logic (placeholder URL, user-configurable)
```


### 3. Module Responsibilities

| Module | Inputs | Outputs | Key Functions |
|--------|--------|---------|---------------|
| `FioteabMacro.ahk` | Config, Roblox logs, user hotkeys | GUI updates, webhooks, automation | `Main()`, `StartDetection()`, `StopDetection()`, `OnExit()` |
| `lib/json.ahk` | JSON string or AHK object | Parsed object or JSON string | `JSON_Decode(str)`, `JSON_Encode(obj)`, `JSON_Escape(str)` |
| `lib/config.ahk` | `config.json` file | In-memory config object | `ConfigLoad()`, `ConfigSave()`, `ConfigGet(section,key,default)`, `ConfigSet(section,key,value)` |
| `lib/ocr.ahk` | Image region/path, Tesseract path | Recognized text string | `OCR_CheckTesseract()`, `OCR_RecognizeRegion(x,y,w,h,lang)`, `OCR_CheckMerchant(imagePath)`, `OCR_CheckItemName(imagePath,itemName)` |
| `lib/screenshot.ahk` | Region coordinates | PNG file on disk | `Screenshot_Region(x,y,w,h,outputPath)`, `Screenshot_FullScreen(outputPath)`, `Pixel_GetColor(x,y)` |
| `lib/webhook.ahk` | Webhook URLs, content, embeds, attachments | HTTP POST to Discord | `Webhook_Send(urls,content,embeds,attachments)`, `Webhook_SendBiome(biome,type,action)`, `Webhook_SendStatus(message,color)`, `Webhook_SendMerchant(name,items,screenshotPath)`, `Webhook_SendEgg(name,screenshotPath)` |
| `lib/gui.ahk` | Config, detection state | Native AHK window | `CreateGUI()`, `UpdateStatus(status)`, `UpdateBiome(biome)`, `ShowBiomeConfirm(biome)` |
| `lib/detection.ahk` | Roblox log files | Biome change events | `CheckBiomeInLogs()`, `HandleBiomeDetection(biome,lastBiome)`, `AutoPopPotions(biome)` |
| `lib/actions.ahk` | Config, coordinates | Mouse/keyboard simulation | `Global_MouseClick(x,y,clickCount)`, `_SafeTypeText(text)`, `_SleepWithCancel(seconds)`, `RunMerchantSequence(name)`, `RunPotionCrafting(macroFile)`, `Remote_UseItem(itemName,amount)` |
| `lib/fishing.ahk` | Config, screen pixels | Fishing automation | `RunFishingLoop()`, `SellFish(count)`, `RunBRSCSequence()`, `RunMerchantSequence()` |
| `lib/recorder.ahk` | Mouse/keyboard hooks | JSON event file | `StartRecording()`, `StopRecording(filename)`, `ReplayRecording(filename)` |
| `lib/updater.ahk` | Update URL (placeholder) | Downloaded EXE | `CheckForUpdates()`, `DownloadAndApply(url)` |

### 4. Key Design Decisions

| Decision | Value |
|----------|-------|
| Target directory | `AutoHotKeyVersion/` only |
| Read-only outside target | Everything outside `AutoHotKeyVersion/` is untouched |
| Language | English only |
| OCR Engine | Tesseract CLI (`tesseract.exe`) — required at startup |
| Tesseract discovery | Auto-search common install locations; if missing → error dialog + instructions |
| Config format | JSON (interchangeable with Python version) |
| Discord remote control | Skipped entirely |
| Webhook images | Included (multipart/form-data via WinHttp COM) |
| Auto-update URL | Placeholder (user must configure; `xVapure/Noteab-Macro` removed) |
| GUI | Native AHK GUI (tabs, buttons, checkboxes, status labels) |
| AHK Version | v1.1 |
| 1 | `FioteabMacro.ahk`, `lib/json.ahk`, `lib/config.ahk` | Complete |
| 2 | `lib/screenshot.ahk`, `lib/ocr.ahk` | In progress |
| 3 | `lib/detection.ahk`, `lib/gui.ahk` | Pending |
| 2 | `lib/screenshot.ahk`, `lib/ocr.ahk` | Complete |
| 3 | `lib/detection.ahk`, `lib/gui.ahk` | In progress |
| 4 | `lib/actions.ahk` | Pending |
| 3 | `lib/detection.ahk`, `lib/gui.ahk` | Complete |
| 4 | `lib/actions.ahk` | In progress |
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | Pending |
| 4 | `lib/actions.ahk` | Complete |
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | In progress |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Pending |
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | Complete |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | In progress |
| 7 | `lib/gui.ahk` (completion) | Pending |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Complete |
| 7 | `lib/gui.ahk` (completion) | Complete |
| 8 | All (testing + validation) | In progress |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Phase 8 — Testing and validation: verify config interchangeability with Python version, test each module end-to-end, verify Tesseract startup check behavior.
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 6 — create `lib/recorder.ahk` (macro record/playback) and `lib/updater.ahk` (auto-update placeholder).
| 7 | `lib/gui.ahk` (completion) | Pending |
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 5 — create `lib/fishing.ahk` (fishing loop, selling, failsafe) and `lib/webhook.ahk` (Discord webhooks with image attachments).
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Pending |
| 7 | `lib/gui.ahk` (completion) | Pending |
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 4 — create `lib/actions.ahk` (mouse/keyboard automation, merchant sequence, potion crafting, inventory management).
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | Pending |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Pending |
| 7 | `lib/gui.ahk` (completion) | Pending |
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 3 — create `lib/detection.ahk` (Roblox log polling, biome detection, auto-pop) and `lib/gui.ahk` (native AHK GUI with all tabs).
| 4 | `lib/actions.ahk` | Pending |
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | Pending |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Pending |
| 7 | `lib/gui.ahk` (completion) | Pending |
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 2 — create `lib/screenshot.ahk` (screen capture to temp PNG) and `lib/ocr.ahk` (Tesseract CLI wrapper with capture → run → parse → cleanup).
| Single instance | Mutex `FioteabMacroSingleInstance` via `DllCall` |
| Config location | `%A_AppData%\CoteabMacro\config.json` |



### 5. Python → AHK Translation Map

| Python | AHK v1.1 |
|--------|----------|
| `autoit.send(text)` | `SendInput, %text%` |
| `autoit.mouse_click("left", x, y)` | `Click, %x%, %y%` |
| `autoit.mouse_move(x, y)` | `MouseMove, %x%, %y%` |
| `keyboard.press(key)` | `Send, {key down}` |
| `keyboard.release(key)` | `Send, {key up}` |
| `pyautogui.click(x, y)` | `Click, %x%, %y%` |
| `pyautogui.screenshot(region)` | `Screenshot_Region(x, y, w, h, path)` |
| `time.sleep(seconds)` | `Sleep, seconds * 1000` |
| `json.loads(raw)` | `JSON_Decode(raw)` |
| `json.dump(data, f)` | `JSON_Encode(data)` → `FileAppend` |
| `os.path.exists(path)` | `FileExist(path)` |
| `os.makedirs(path)` | `FileCreateDir, path` |
| `requests.post(url, data, files)` | `WinHttp.WinHttpRequest.5.1` COM multipart |
| `ctypes.windll.user32.MessageBoxW` | `DllCall("user32\MessageBoxW", ...)` |
| `ctypes.windll.kernel32.CreateMutexW` | `DllCall("kernel32\CreateMutexW", ...)` |
| `win32api.GetSystemMetrics(0)` | `DllCall("user32\GetSystemMetrics", "Int", 0)` |

### 6. Implementation Status

| Phase | Module | Status |
|-------|--------|--------|
| 0 | `PROJECT_CONTEXT.md` | Complete |
| 1 | `FioteabMacro.ahk`, `lib/json.ahk`, `lib/config.ahk` | Pending |
| 2 | `lib/screenshot.ahk`, `lib/ocr.ahk` | Pending |
| 3 | `lib/detection.ahk`, `lib/gui.ahk` | Pending |
| 4 | `lib/actions.ahk` | Pending |
| 5 | `lib/fishing.ahk`, `lib/webhook.ahk` | Pending |
| 6 | `lib/recorder.ahk`, `lib/updater.ahk` | Pending |
| 7 | `lib/gui.ahk` (completion) | Pending |
| 8 | All (testing + validation) | Pending |

### 7. Next Steps (Resume From Here)
**Immediate next action:** Implement Phase 1 — create `FioteabMacro.ahk` (entry point with Tesseract check, mutex, hotkeys), `lib/json.ahk` (JSON parser/encoder), and `lib/config.ahk` (config load/save).

### 8. Dependencies
- AutoHotKey v1.1 (installed on target machine)
- Tesseract OCR (`tesseract.exe`) — REQUIRED; macro will not start without it
- Windows 10 or later

### 9. Config Schema (`config.json`)
Interchangeable with the original Python version. Key sections:
- `webhook_url` — Discord webhook URL(s)
- `biome_notifier` — Per-biome notification type (Message/None)
- `biome_counts` — Biome detection counters
- `merchant_counts` — Mari/Jester/Rin counters
- `session_time` — Total session duration
- `fishing_mode` — Fishing automation toggle
- `auto_pop_biomes` — Per-biome auto-pop potion configuration
- `tesseract_path` — Optional override for Tesseract executable location

