;===============================================================================
; lib/actions.ahk — Mouse/keyboard automation, merchant, potion crafting, inventory
;===============================================================================

g_actionCancel := false

Global_MouseClick(x, y, clickCount = 1) {
    Loop, %clickCount%
        Click, %x%, %y%
}

_SafeTypeText(text) {
    azerty := ConfigGet("azerty_mode", "", false)
    if (azerty) {
        Clipboard := text
        SendInput, ^v
    } else {
        SendInput, %text%
    }
}

_SleepWithCancel(seconds) {
    global g_actionCancel
    endTime := A_TickCount + (seconds * 1000)
    while (A_TickCount < endTime) {
        if (g_actionCancel)
            return false
        Sleep, 50
    }
    return true
}

CancelAction() {
    global g_actionCancel
    g_actionCancel := true
}

ResetActionCancel() {
    global g_actionCancel
    g_actionCancel := false
}

Initialize_PathsAndFiles() {
    pathsFolder := A_ScriptDir . "\paths"
    FileCreateDir, %pathsFolder%

    baseUrl := "https://raw.githubusercontent.com/xVapure/Noteab-Macro/refs/heads/main/paths/"

    filenames := []
    filenames.Push("obby.json")
    filenames.Push("eden.json")
    filenames.Push("egg_route1.json")
    filenames.Push("egg_route2.json")
    filenames.Push("egg_route3.json")

    for each, filename in filenames {
        filePath := pathsFolder . "\" . filename
        if (!FileExist(filePath)) {
            UrlDownloadToFile, %baseUrl%%filename%, %filePath%
            if (ErrorLevel = 0)
                LogMessage("Downloaded " . filename)
            else
                LogMessage("Failed to download " . filename)
        } else {
            LogMessage(filename . " already exists")
        }
    }
}

RunObbyPath(pathName) {
    pathsFolder := A_ScriptDir . "\paths"
    filePath := pathsFolder . "\" . pathName . ".json"

    if (!FileExist(filePath)) {
        LogMessage("Path file not found: " . pathName)
        return false
    }

    FileRead, jsonContent, %filePath%
    data := JSON_Decode(jsonContent)
    if (!IsObject(data) || !objKeyExists(data, "events")) {
        LogMessage("Invalid path file: " . pathName)
        return false
    }

    events := data.events
    startTime := A_TickCount

    for each, event in events {
        if (g_actionCancel) {
            LogMessage("Obby path cancelled.")
            return false
        }

        eventType := event.type
        eventTime := event.t * 1000

        targetTime := startTime + eventTime
        while (A_TickCount < targetTime) {
            if (g_actionCancel)
                return false
            Sleep, 10
        }

        if (eventType = "mouse_move") {
            mx := event.x
            my := event.y
            MouseMove, %mx%, %my%, 0
        } else if (eventType = "mouse_down" || eventType = "mouse_up") {
            button := event.button
            state := (eventType = "mouse_down") ? "down" : "up"
            mx := event.x
            my := event.y
            Click, %button%, , , %state%, , %mx%, %my%
        } else if (eventType = "mouse_wheel") {
            delta := event.delta
            direction := (delta > 0) ? "up" : "down"
            mx := event.x
            my := event.y
            Click, %direction%, , , , , %mx%, %my%
        } else if (eventType = "key_down") {
            key := event.key
            if (key != "f1" && key != "f2" && key != "f3" && key != "f4" && key != "esc") {
                Send, {%key% down}
            }
        } else if (eventType = "key_up") {
            key := event.key
            if (key != "f1" && key != "f2" && key != "f3" && key != "f4" && key != "esc") {
                Send, {%key% up}
            }
        }
    }

    LogMessage("Obby path completed: " . pathName)
    return true
}

RunMerchantSequence(merchantName) {
    global g_config

    LogMessage("Starting merchant sequence: " . merchantName)

    WinActivate, Roblox

    inventoryMenu := ConfigGet("inventory_menu", "", [36, 535])
    Global_MouseClick(inventoryMenu[1], inventoryMenu[2])

    Sleep, 220

    itemsTab := ConfigGet("items_tab", "", [1272, 329])
    Global_MouseClick(itemsTab[1], itemsTab[2])
    Sleep, 230
    Global_MouseClick(itemsTab[1], itemsTab[2])
    Sleep, 230

    searchBar := ConfigGet("search_bar", "", [855, 358])
    Global_MouseClick(searchBar[1], searchBar[2], 2)
    Sleep, 230

    _SafeTypeText(merchantName)
    Sleep, 220

    firstSlot := ConfigGet("first_item_inventory_slot_pos", "", [845, 460])
    Global_MouseClick(firstSlot[1], firstSlot[2])

    LogMessage("Merchant sequence completed: " . merchantName)
    return true
}

RunPotionCrafting(macroFile) {
    craftDir := A_ScriptDir . "\crafting_files_do_not_open"
    filePath := craftDir . "\" . macroFile

    if (!FileExist(filePath)) {
        LogMessage("Potion macro file not found: " . macroFile)
        return false
    }

    FileRead, jsonContent, %filePath%
    data := JSON_Decode(jsonContent)
    if (!IsObject(data) || !objKeyExists(data, "events")) {
        LogMessage("Invalid potion macro file: " . macroFile)
        return false
    }

    events := data.events
    startTime := A_TickCount

    for each, event in events {
        if (g_actionCancel) {
            LogMessage("Potion crafting cancelled.")
            return false
        }

        eventType := event.type
        eventTime := event.t * 1000

        targetTime := startTime + eventTime
        while (A_TickCount < targetTime) {
            if (g_actionCancel)
                return false
            Sleep, 10
        }

        if (eventType = "mouse_move") {
            mx := event.x
            my := event.y
            MouseMove, %mx%, %my%, 0
        } else if (eventType = "mouse_down" || eventType = "mouse_up") {
            button := event.button
            state := (eventType = "mouse_down") ? "down" : "up"
            mx := event.x
            my := event.y
            Click, %button%, , , %state%, , %mx%, %my%
        } else if (eventType = "key_down") {
            key := event.key
            if (key != "f1" && key != "f2" && key != "f3" && key != "f4" && key != "esc") {
                Send, {%key% down}
            }
        } else if (eventType = "key_up") {
            key := event.key
            if (key != "f1" && key != "f2" && key != "f3" && key != "f4" && key != "esc") {
                Send, {%key% up}
            }
        }
    }

    LogMessage("Potion crafting completed: " . macroFile)
    return true
}

Remote_UseItem(itemName, amount) {
    global g_config

    inventoryClickDelay := ConfigGet("inventory_click_delay", "", 0) / 1000.0

    WinActivate, Roblox

    inventoryMenu := ConfigGet("inventory_menu", "", [36, 535])
    Global_MouseClick(inventoryMenu[1], inventoryMenu[2])
    Sleep, (220 + inventoryClickDelay * 1000)

    itemsTab := ConfigGet("items_tab", "", [1272, 329])
    Global_MouseClick(itemsTab[1], itemsTab[2])
    Sleep, 230
    Global_MouseClick(itemsTab[1], itemsTab[2])
    Sleep, 230

    searchBar := ConfigGet("search_bar", "", [855, 358])
    Global_MouseClick(searchBar[1], searchBar[2], 2)
    Sleep, (230 + inventoryClickDelay * 1000)

    _SafeTypeText(itemName)
    Sleep, (220 + inventoryClickDelay * 1000)

    firstItemSlot := ConfigGet("first_item_inventory_slot_pos", "", [845, 460])
    Global_MouseClick(firstItemSlot[1], firstItemSlot[2])

    LogMessage("Used item: " . itemName . " x" . amount)
    return true
}


