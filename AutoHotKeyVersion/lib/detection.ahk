;===============================================================================
; lib/detection.ahk — Roblox log polling, biome detection, auto-pop
;===============================================================================

g_biomeData := {}
g_biomeData.NORMAL := { color: "0xffffff", thumbnail_url: "" }
g_biomeData.EGGLAND := { color: "0xd4fc8d", thumbnail_url: "https://raw.githubusercontent.com/xVapure/Noteab-Macro/refs/heads/main/images/EGGLAND.png" }
g_biomeData.WINDY := { color: "0x9ae5ff", thumbnail_url: "https://maxstellar.github.io/biome_thumb/WINDY.png" }
g_biomeData.RAINY := { color: "0x027cbd", thumbnail_url: "https://maxstellar.github.io/biome_thumb/RAINY.png" }
g_biomeData.SNOWY := { color: "0xDceff9", thumbnail_url: "https://maxstellar.github.io/biome_thumb/SNOWY.png" }
g_biomeData.SANDSTORM := { color: "0x8F7057", thumbnail_url: "https://maxstellar.github.io/biome_thumb/SAND%20STORM.png" }
g_biomeData.HELL := { color: "0xff4719", thumbnail_url: "https://maxstellar.github.io/biome_thumb/HELL.png" }
g_biomeData.STARFALL := { color: "0x011ab7", thumbnail_url: "https://maxstellar.github.io/biome_thumb/STARFALL.png" }
g_biomeData.CORRUPTION := { color: "0x6d32a8", thumbnail_url: "https://maxstellar.github.io/biome_thumb/CORRUPTION.png" }
g_biomeData.NULL := { color: "0x838383", thumbnail_url: "https://maxstellar.github.io/biome_thumb/NULL.png" }
g_biomeData.GLITCHED := { color: "0xbfff00", thumbnail_url: "https://maxstellar.github.io/biome_thumb/GLITCHED.png" }
g_biomeData.DREAMSPACE := { color: "0xea9dda", thumbnail_url: "https://maxstellar.github.io/biome_thumb/DREAMSPACE.png" }
g_biomeData.CYBERSPACE := { color: "0x0A1A3D", thumbnail_url: "https://raw.githubusercontent.com/xVapure/Noteab-Macro/refs/heads/main/images/CYBERSPACE.png" }

g_rareBiomes := {}
g_rareBiomes.GLITCHED := true
g_rareBiomes.DREAMSPACE := true
g_rareBiomes.CYBERSPACE := true

g_biomeCounts := {}
g_biomeHistory := []
g_lastSent := {}

Detection_CheckBiome() {
    logDir := A_AppData . "\Roblox\logs\"

    if (!FileExist(logDir))
        return ""

    latestFile := ""
    latestTime := 0
    Loop, %logDir%*.log
    {
        fileTime := A_FileTimeModified
        if (fileTime > latestTime) {
            latestTime := fileTime
            latestFile := A_LoopFileFullPath
        }
    }

    if (latestFile = "")
        return ""

    FileRead, logContent, %latestFile%
    if (ErrorLevel)
        return ""

    lines := StrSplit(logContent, "`n")

    i := lines.Count()
    while (i >= 1) {
        line := lines[i]
        if (InStr(line, "[BloxstrapRPC]") && InStr(line, "largeImage") && InStr(line, "hoverText")) {
            if (RegExMatch(line, """hoverText"":""([^""]+)""", match)) {
                biome := Format("{:U}", match1)
                if (biome != "")
                    return biome
            }
        }
        i--
    }

    return ""
}

Detection_HandleBiomeChange(biome, lastBiome) {
    global g_biomeCounts, g_biomeHistory, g_lastSent, g_config

    now := A_NowUTC

    if (lastBiome != "" && lastBiome != "NORMAL") {
        prevNotifier := ConfigGet("biome_notifier", lastBiome, "None")
        if (prevNotifier != "None") {
            Webhook_SendBiome(lastBiome, prevNotifier, "end")
        }
    }

    if (!objKeyExists(g_biomeCounts, biome))
        g_biomeCounts[biome] := 0
    g_biomeCounts[biome]++

    g_biomeHistory.Push({ time: now, biome: biome })
    if (g_biomeHistory.Count() > 300)
        g_biomeHistory.RemoveAt(1, g_biomeHistory.Count() - 300)

    g_lastSent[biome] := now

    ConfigSet("biome_counts", "", g_biomeCounts)

    notifier := ConfigGet("biome_notifier", biome, "Message")
    if (notifier != "None") {
        Webhook_SendBiome(biome, notifier, "start")
    }

    autoPopBiomes := ConfigGet("auto_pop_biomes", "", {})
    if (IsObject(autoPopBiomes) && objKeyExists(autoPopBiomes, biome)) {
        biomeConfig := autoPopBiomes[biome]
        if (IsObject(biomeConfig) && biomeConfig.enabled) {
            AutoPopPotions(biome)
        }
    }

    if (g_rareBiomes[biome]) {
        ShowBiomeConfirm(biome)
    }

    LogMessage("Detected Biome: " . biome)
}

AutoPopPotions(biome) {
    autoPopBiomes := ConfigGet("auto_pop_biomes", "", {})
    if (!IsObject(autoPopBiomes) || !objKeyExists(autoPopBiomes, biome))
        return

    biomeConfig := autoPopBiomes[biome]
    if (!IsObject(biomeConfig) || !biomeConfig.enabled)
        return

    buffs := biomeConfig.buffs
    if (!IsObject(buffs))
        return

    for buffName, buffData in buffs {
        if (IsObject(buffData) && buffData.1) {
            amount := buffData.2
            LogMessage("Auto-popping " . amount . "x " . buffName . " for " . biome)
        }
    }
}

ShowBiomeConfirm(biome) {
    LogMessage("Rare biome detected: " . biome . " — awaiting confirmation")

    Gui, Confirm: New, +AlwaysOnTop, ⚠️ Rare Biome Detected — %biome% ⚠️
    Gui, Confirm: Add, Text, x20 y20 w440 h60, A rare biome has been detected:`n%biome%`n`nConfirm to continue automation.
    Gui, Confirm: Add, Button, x60 y100 w100 h30 gConfirmBiomeYes, Confirm
    Gui, Confirm: Add, Button, x220 y100 w100 h30 gConfirmBiomeNo, Cancel

    Gui, Confirm: Show, w480 h140

    SetTimer, ConfirmBiomeTimeout, -10000

    WinWaitClose, ⚠️ Rare Biome Detected — %biome% ⚠️

    result := g_confirmBiomeResult
    SetTimer, ConfirmBiomeTimeout, Off

    g_confirmBiomeResult := ""

    return result
}

ConfirmBiomeYes() {
    global g_confirmBiomeResult
    g_confirmBiomeResult := true
    Gui, Confirm: Destroy
}

ConfirmBiomeNo() {
    global g_confirmBiomeResult
    g_confirmBiomeResult := false
    Gui, Confirm: Destroy
}

ConfirmBiomeTimeout() {
    global g_confirmBiomeResult
    g_confirmBiomeResult := false
    Gui, Confirm: Destroy
}




