;===============================================================================
; lib/fishing.ahk — Fishing automation loop, selling, failsafe, BR/SC
;===============================================================================

g_fishingConfig := {}
g_fishingConfig.fishing_bar_region := [757, 762, 405, 21]
g_fishingConfig.fishing_detect_pixel := [1176, 836]
g_fishingConfig.fishing_click_position := [862, 843]
g_fishingConfig.fishing_midbar_sample_pos := [955, 767]
g_fishingConfig.fishing_close_button_pos := [1113, 342]
g_fishingConfig.fishing_flarg_dialogue_box := [1046, 782]
g_fishingConfig.fishing_shop_open_button := [616, 938]
g_fishingConfig.fishing_shop_sell_tab := [1285, 312]
g_fishingConfig.fishing_shop_close_button := [1458, 269]
g_fishingConfig.fishing_shop_first_fish := [827, 404]
g_fishingConfig.fishing_shop_sell_all_button := [662, 799]
g_fishingConfig.fishing_confirm_sell_all_button := [800, 619]
g_fishingConfig.collections_button := [33, 443]
g_fishingConfig.exit_collections_button := [385, 164]
g_fishingConfig.aura_menu := [1200, 500]
g_fishingConfig.aura_search_bar := [834, 364]
g_fishingConfig.first_aura_slot_pos := [0, 0]
g_fishingConfig.equip_aura_button := [0, 0]
g_fishingConfig.inventory_close_button := [1418, 298]

g_fishingState := {}
g_fishingState.fishCaughtCount := 0
g_fishingState.lastFishTime := 0
g_fishingState.sellThreshold := 50
g_fishingState.failsafeTimeout := 60000
g_fishingState.failsafeStartTime := 0

RunFishingLoop() {
    global g_fishingConfig, g_fishingState, g_config

    if (!ConfigGet("fishing_mode", "", false))
        return

    if (g_fishingState.fishCaughtCount >= g_fishingState.sellThreshold) {
        SellFish(g_fishingState.fishCaughtCount)
        g_fishingState.fishCaughtCount := 0
    }

    detectPixel := g_fishingConfig.fishing_detect_pixel
    pixelColor := Pixel_GetColor(detectPixel[1], detectPixel[2])

    if (IsFishDetected(pixelColor)) {
        clickPos := g_fishingConfig.fishing_click_position
        Global_MouseClick(clickPos[1], clickPos[2])
        g_fishingState.fishCaughtCount++
        g_fishingState.lastFishTime := A_TickCount
        g_fishingState.failsafeStartTime := A_TickCount
        LogMessage("Fish detected and reeled. Total: " . g_fishingState.fishCaughtCount)
    }

    failsafeTimeout := g_fishingState.failsafeTimeout
    if ((A_TickCount - g_fishingState.failsafeStartTime) > failsafeTimeout) {
        HandleFishingFailsafe()
    }

    if (ConfigGet("fishing_use_merchant_ocr_every_x_fish", "", false)) {
        CheckMerchantDuringFishing()
    }

    CheckBRSCSequence()
}

IsFishDetected(pixelColor) {
    return (pixelColor != "0x000000" && pixelColor != "")
}

SellFish(count) {
    global g_fishingConfig, g_config

    LogMessage("Selling " . count . " fish...")

    inventoryClickDelay := ConfigGet("inventory_click_delay", "", 0) / 1000.0

    shopBtn := g_fishingConfig.fishing_shop_open_button
    Global_MouseClick(shopBtn[1], shopBtn[2])
    Sleep, (500 + inventoryClickDelay * 1000)

    sellTab := g_fishingConfig.fishing_shop_sell_tab
    Global_MouseClick(sellTab[1], sellTab[2])
    Sleep, 300

    sellAllBtn := g_fishingConfig.fishing_shop_sell_all_button
    Global_MouseClick(sellAllBtn[1], sellAllBtn[2])
    Sleep, 300

    confirmBtn := g_fishingConfig.fishing_confirm_sell_all_button
    Global_MouseClick(confirmBtn[1], confirmBtn[2])
    Sleep, 300

    closeBtn := g_fishingConfig.fishing_shop_close_button
    Global_MouseClick(closeBtn[1], closeBtn[2])

    LogMessage("Fish sold successfully.")
}

HandleFishingFailsafe() {
    global g_config

    LogMessage("Fishing failsafe triggered — no fish detected for 60s")

    autoReconnect := ConfigGet("auto_reconnect", "", false)

    Process, Close, RobloxPlayerBeta.exe

    if (autoReconnect) {
        LogMessage("Auto-reconnect enabled — waiting for Roblox to restart...")
        Loop, 30 {
            Sleep, 2000
            if (WinExist("Roblox")) {
                LogMessage("Roblox reconnected.")
                break
            }
        }
    } else {
        LogMessage("Auto-reconnect not enabled. Fishing paused.")
    }

    g_fishingState.failsafeStartTime := A_TickCount
}

CheckMerchantDuringFishing() {
    merchantResult := OCR_CheckMerchant("")
    if (merchantResult != "") {
        LogMessage("Merchant detected during fishing: " . merchantResult)
        RunMerchantSequence(merchantResult)
    }
}

CheckBRSCSequence() {
    LogMessage("BR/SC sequence check (placeholder)")
}

