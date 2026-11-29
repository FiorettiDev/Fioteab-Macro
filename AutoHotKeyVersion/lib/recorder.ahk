;===============================================================================
; lib/recorder.ahk — Macro record/playback (mouse + keyboard events)
;===============================================================================

g_isRecording := false
g_recordedEvents := []
g_recordStartTime := 0
g_lastMouseX := 0
g_lastMouseY := 0
g_recordTimerID := 0

StartRecording() {
    global g_isRecording, g_recordedEvents, g_recordStartTime, g_lastMouseX, g_lastMouseY, g_recordTimerID

    if (g_isRecording)
        return

    g_isRecording := true
    g_recordedEvents := []
    g_recordStartTime := A_TickCount

    MouseGetPos, g_lastMouseX, g_lastMouseY

    g_recordTimerID := SetTimer, RecordPoll, 50

    LogMessage("Recording started.")
}

RecordPoll() {
    global g_isRecording, g_recordedEvents, g_recordStartTime, g_lastMouseX, g_lastMouseY

    if (!g_isRecording)
        return

    now := A_TickCount
    elapsed := (now - g_recordStartTime) / 1000

    MouseGetPos, currX, currY
    if (currX != g_lastMouseX || currY != g_lastMouseY) {
        evt := {}
        evt.type := "mouse_move"
        evt.x := currX
        evt.y := currY
        evt.button := ""
        evt.key := ""
        evt.delta := 0
        evt.t := elapsed
        g_recordedEvents.Push(evt)
        g_lastMouseX := currX
        g_lastMouseY := currY
    }

    if (GetKeyState("LButton")) {
        evt := {}
        evt.type := "mouse_down"
        evt.x := currX
        evt.y := currY
        evt.button := "left"
        evt.key := ""
        evt.delta := 0
        evt.t := elapsed
        g_recordedEvents.Push(evt)
    }
    if (GetKeyState("RButton")) {
        evt := {}
        evt.type := "mouse_down"
        evt.x := currX
        evt.y := currY
        evt.button := "right"
        evt.key := ""
        evt.delta := 0
        evt.t := elapsed
        g_recordedEvents.Push(evt)
    }

    keys := []
    keys.Push("a")
    keys.Push("b")
    keys.Push("c")
    keys.Push("d")
    keys.Push("e")
    keys.Push("f")
    keys.Push("g")
    keys.Push("h")
    keys.Push("i")
    keys.Push("j")
    keys.Push("k")
    keys.Push("l")
    keys.Push("m")
    keys.Push("n")
    keys.Push("o")
    keys.Push("p")
    keys.Push("q")
    keys.Push("r")
    keys.Push("s")
    keys.Push("t")
    keys.Push("u")
    keys.Push("v")
    keys.Push("w")
    keys.Push("x")
    keys.Push("y")
    keys.Push("z")
    keys.Push("0")
    keys.Push("1")
    keys.Push("2")
    keys.Push("3")
    keys.Push("4")
    keys.Push("5")
    keys.Push("6")
    keys.Push("7")
    keys.Push("8")
    keys.Push("9")
    keys.Push("space")
    keys.Push("enter")
    keys.Push("tab")
    keys.Push("shift")
    keys.Push("ctrl")
    keys.Push("alt")
    for each, key in keys {
        if (GetKeyState(key)) {
            evt := {}
            evt.type := "key_down"
            evt.x := 0
            evt.y := 0
            evt.button := ""
            evt.key := key
            evt.delta := 0
            evt.t := elapsed
            g_recordedEvents.Push(evt)
        }
    }
}

StopRecording(filename = "recording", saveDir = "recorded_files") {
    global g_isRecording, g_recordedEvents, g_recordTimerID

    if (!g_isRecording)
        return "Not recording."

    g_isRecording := false
    SetTimer, %g_recordTimerID%, Delete

    FileCreateDir, %saveDir%
    filepath := saveDir . "\" . filename . ".json"

    data := { "events": g_recordedEvents }
    json := JSON_Encode(data)

    FileDelete, %filepath%
    FileAppend, %json%, %filepath%

    LogMessage("Recording saved to " . filepath . " (" . g_recordedEvents.Count() . " events).")
    return "OK"
}

ReplayRecording(filename, saveDir = "recorded_files") {
    filepath := saveDir . "\" . filename . ".json"

    if (!FileExist(filepath))
        return "Error: File not found: " . filepath

    FileRead, jsonContent, %filepath%
    data := JSON_Decode(jsonContent)
    if (!IsObject(data) || !objKeyExists(data, "events"))
        return "Error: Failed to load file."

    events := data.events
    g_actionCancel := false

    Hotkey, Esc, OnReplayCancel

    startTime := A_TickCount
    pressedKeys := {}

    for each, event in events {
        if (g_actionCancel) {
            LogMessage("Replay cancelled by user.")
            break
        }

        targetTime := startTime + (event.t * 1000)
        while (A_TickCount < targetTime) {
            if (g_actionCancel)
                break
            Sleep, 10
        }

        if (g_actionCancel)
            break

        typ := event.type
        if (typ = "mouse_move") {
            mx := event.x
            my := event.y
            MouseMove, %mx%, %my%, 0
        } else if (typ = "mouse_down" || typ = "mouse_up") {
            state := (typ = "mouse_down") ? "down" : "up"
            btn := event.button
            mx := event.x
            my := event.y
            Click, %btn%, , , %state%, , %mx%, %my%
        } else if (typ = "mouse_wheel") {
            direction := (event.delta > 0) ? "up" : "down"
            mx := event.x
            my := event.y
            Click, %direction%, , , , , %mx%, %my%
        } else if (typ = "key_down") {
            k := event.key
            if (k != "f1" && k != "f2" && k != "f3" && k != "f4" && k != "esc") {
                Send, {%k% down}
                pressedKeys[k] := true
            }
        } else if (typ = "key_up") {
            k := event.key
            if (k != "f1" && k != "f2" && k != "f3" && k != "f4" && k != "esc") {
                Send, {%k% up}
                pressedKeys[k] := false
            }
        }
    }

    for k, v in pressedKeys {
        if (v)
            Send, {%k% up}
    }

    Hotkey, Esc, Off
    g_actionCancel := false

    LogMessage("Replay " . (g_actionCancel ? "cancelled" : "finished") . ": " . filename)
    return (g_actionCancel ? "Cancelled" : "Finished")
}

OnReplayCancel() {
    global g_actionCancel
    g_actionCancel := true
}

