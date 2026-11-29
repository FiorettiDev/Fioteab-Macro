;===============================================================================
; FioteabMacro.ahk — Entry point for Fioteab Macro (AutoHotKey v1.1 remake)
;===============================================================================

#SingleInstance force
#NoEnv
#Persistent
#InstallKeybdHook
#InstallMouseHook
SetBatchLines, -1
DetectHiddenWindows, On
SetWorkingDir, %A_ScriptDir%

g_debugMode := true

DebugMsg("Script started! Version: v2.1.8-hotfix1")

current_version := "v2.1.8-hotfix1"

g_detectionRunning := false
g_currentBiome := ""
g_sessionStart := 0
g_config := {}
g_tesseractExe := ""
g_lastBiomeCheck := 0

DebugMsg(msg) {
    global g_debugMode
    if (g_debugMode)
        MsgBox, 0x40, Fioteab Macro — Debug, %msg%
}

#Include %A_ScriptDir%\lib\json.ahk
#Include %A_ScriptDir%\lib\config.ahk
#Include %A_ScriptDir%\lib\screenshot.ahk
#Include %A_ScriptDir%\lib\ocr.ahk
#Include %A_ScriptDir%\lib\webhook.ahk
#Include %A_ScriptDir%\lib\actions.ahk
#Include %A_ScriptDir%\lib\detection.ahk
#Include %A_ScriptDir%\lib\fishing.ahk
#Include %A_ScriptDir%\lib\gui.ahk
#Include %A_ScriptDir%\lib\recorder.ahk
#Include %A_ScriptDir%\lib\updater.ahk

Main() {
    global g_tesseractExe, g_config, g_detectionRunning, g_sessionStart

    tesseractPath := OCR_CheckTesseract()
    if (tesseractPath = "") {
        TesseractMissingError()
        ExitApp
    }
    g_tesseractExe := tesseractPath
    DebugMsg("Tesseract found: " . g_tesseractExe)

    if (!CheckSingleInstance()) {
        MsgBox, 0x30, Fioteab Macro, Fioteab Macro is already running!`n`nPlease close the existing instance before opening a new one.
        ExitApp
    }
    DebugMsg("Single instance check passed")

    g_config := ConfigInit()
    DebugMsg("Config initialized")

    Gui_Init()
    DebugMsg("GUI initialized")

    Hotkey, F1, OnHotkeyStart
    Hotkey, F2, OnHotkeyStop

    SetTimer, CheckBiomeTimer, 2000

    g_sessionStart := A_TickCount
    SetTimer, UpdateSessionTimer, 1000

    WinWait, Fioteab Macro, , 5
    if (ErrorLevel) {
        DebugMsg("GUI window did not appear within 5 seconds!")
        ExitApp
    }

    LogMessage("Fioteab Macro v" . current_version . " started.")
    LogMessage("Tesseract OCR: " . g_tesseractExe)
}

CheckSingleInstance() {
    hMutex := DllCall("kernel32\CreateMutexW", "Ptr", 0, "Int", 1, "Str", "FioteabMacroSingleInstance", "Ptr")
    lastError := DllCall("GetLastError", "Ptr")
    if (lastError = 183) {
        DllCall("CloseHandle", "Ptr", hMutex)
        return false
    }
    return true
}

TesseractMissingError() {
    MsgBox, 0x10, Fioteab Macro — Missing Dependency,
    ( LTrim
        Tesseract OCR is required but was not found on this computer.

        Please install Tesseract OCR:
        https://github.com/UB-Mannheim/tesseract/wiki

        After installation, ensure tesseract.exe is in your system PATH,
        or set "tesseract_path" in config.json to the full path of tesseract.exe.
    )
}

OnHotkeyStart() {
    global g_detectionRunning
    if (!g_detectionRunning) {
        StartDetection()
    }
}

OnHotkeyStop() {
    global g_detectionRunning
    if (g_detectionRunning) {
        StopDetection()
    }
}

StartDetection() {
    global g_detectionRunning
    g_detectionRunning := true
    Gui_UpdateStatus("Running")
    LogMessage("Detection started (F1).")
}

StopDetection() {
    global g_detectionRunning
    g_detectionRunning := false
    Gui_UpdateStatus("Idle")
    LogMessage("Detection stopped (F2).")
}

CheckBiomeTimer() {
    global g_detectionRunning, g_currentBiome, g_lastBiomeCheck

    if (!g_detectionRunning)
        return

    now := A_TickCount
    if ((now - g_lastBiomeCheck) < 2000)
        return
    g_lastBiomeCheck := now

    newBiome := Detection_CheckBiome()
    if (newBiome != "" && newBiome != g_currentBiome) {
        lastBiome := g_currentBiome
        g_currentBiome := newBiome
        Detection_HandleBiomeChange(newBiome, lastBiome)
        Gui_UpdateBiome(newBiome)
    }
}

UpdateSessionTimer() {
    global g_sessionStart
    elapsed := (A_TickCount - g_sessionStart) / 1000
    hours := Floor(elapsed / 3600)
    minutes := Floor(Mod(elapsed, 3600) / 60)
    seconds := Floor(Mod(elapsed, 60))
    timeStr := Format("{:02}:{:02}:{:02}", hours, minutes, seconds)
    Gui_UpdateSessionTime(timeStr)
}

LogMessage(msg) {
    timestamp := A_YYYY . "-" . A_MM . "-" . A_DD " " . A_Hour . ":" . A_Min . ":" . A_Sec
    logLine := "[" . timestamp . "] " . msg
    logFile := A_AppData . "\CoteabMacro\logs\macro_logs.txt"
    FileAppend, %logLine%`n, %logFile%
}

OnExit() {
    global g_detectionRunning, g_sessionStart, g_config

    g_detectionRunning := false

    if (g_sessionStart > 0) {
        elapsed := (A_TickCount - g_sessionStart) / 1000
        existing := ConfigGet("", "session_time", "0:00:00")
        totalSeconds := _ParseSessionTime(existing) + Round(elapsed)
        ConfigSet("", "session_time", _FormatSessionTime(totalSeconds))
    }

    ConfigSave()
    LogMessage("Fioteab Macro exited.")
    ExitApp
}

_ParseSessionTime(str) {
    parts := StrSplit(str, ":")
    if (parts.Count() = 3)
        return parts[1] * 3600 + parts[2] * 60 + parts[3]
    return 0
}

_FormatSessionTime(seconds) {
    h := Floor(seconds / 3600)
    m := Floor(Mod(seconds, 3600) / 60)
    s := Mod(seconds, 60)
    return Format("{:d}:{:02d}:{:02d}", h, m, s)
}

Main()

return