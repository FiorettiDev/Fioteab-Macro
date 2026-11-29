;===============================================================================
; lib/gui.ahk — Native AHK GUI for Fioteab Macro
;===============================================================================

Gui_Init() {
    global current_version

    Gui, New, +Resize +MinSize900x600, Fioteab Macro

    Gui, Add, Text, x10 y10 w200 h25, Fioteab Macro %current_version%
    Gui, Add, Button, x220 y10 w100 h30 gBtnStart, Start (F1)
    Gui, Add, Button, x330 y10 w100 h30 gBtnStop, Stop (F2)
    Gui, Add, Text, x440 y10 w100 h25 vStatusLabel, Status: Idle
    Gui, Add, Text, x550 y10 w150 h25 vBiomeLabel, Biome: --
    Gui, Add, Text, x710 y10 w120 h25 vSessionLabel, Session: 0:00:00

    Gui, Add, Tab2, x10 y50 w980 h640 vMainTab, Notice|Webhook|Calibrations|Misc|Fishing|Merchant|AutoPopBuff|Auras|Movements|PotionCraft|Stats|OtherFeatures|Customization|Credits|Donations

    Gui, Tab, Notice
    Gui, Add, Text, x30 y80 w940 h20, Welcome to Fioteab Macro v%current_version%
    Gui, Add, Text, x30 y105 w940 h100, Biome detection, auto potion popping, merchant detection,`nfishing automation, Discord webhooks, and macro recording.`nAll functionality translated from the original Python version to AutoHotKey v1.1.

    Gui, Tab, Webhook
    Gui, Add, Text, x30 y80 w200 h25, Discord Webhook URL(s):
    webhookUrlVal := ConfigGet("webhook_url", "")
    Gui, Add, Edit, x30 y105 w500 h80 vWebhookURL, %webhookUrlVal%
    Gui, Add, Button, x540 y105 w100 h30 gBtnSaveWebhook, Save

    Gui, Tab, Calibrations
    Gui, Add, Text, x30 y80 w300 h25, Mouse Coordinate Calibration
    Gui, Add, Button, x30 y105 w150 h30 gBtnCalibrate, Start Calibration
    Gui, Add, Text, x30 y145 w400 h100, Click on screen positions to calibrate`nmouse coordinates for automation actions.

    Gui, Tab, Misc
    Gui, Add, Checkbox, x30 y80 w200 h25 vCbAntiAFK, Anti-AFK
    Gui, Add, Checkbox, x30 y105 w200 h25 vCbIdleMode, Enable Idle Mode
    Gui, Add, Checkbox, x30 y130 w200 h25 vCbGlitchEffect, Enable Glitch Effect
    Gui, Add, Checkbox, x30 y155 w200 h25 vCbAutoChatClose, Auto Chat Close

    Gui, Tab, Fishing
    Gui, Add, Checkbox, x30 y80 w200 h25 vCbFishingMode, Fishing Mode
    Gui, Add, Text, x30 y105 w200 h25, Fishing coordinates (will be configurable)

    Gui, Tab, Merchant
    Gui, Add, Text, x30 y80 w100 h25, Mari:
    mariVal := ConfigGet("merchant_counts", "Mari", 0)
    jesterVal := ConfigGet("merchant_counts", "Jester", 0)
    rinVal := ConfigGet("merchant_counts", "Rin", 0)
    Gui, Add, Edit, x130 y80 w200 h25 vMerchantMari, %mariVal%
    Gui, Add, Text, x30 y110 w100 h25, Jester:
    Gui, Add, Edit, x130 y110 w200 h25 vMerchantJester, %jesterVal%
    Gui, Add, Text, x30 y140 w100 h25, Rin:
    Gui, Add, Edit, x130 y140 w200 h25 vMerchantRin, %rinVal%

    Gui, Tab, AutoPopBuff
    Gui, Add, Text, x30 y80 w300 h25, Auto-pop potion configuration per biome.
    Gui, Add, Text, x30 y105 w400 h200, Configure which potions to auto-pop`nin each detected biome.

    Gui, Tab, Auras
    Gui, Add, Text, x30 y80 w300 h25, Aura detection and recording settings.
    Gui, Add, Checkbox, x30 y105 w300 h25 vCbAuraRecord, Enable Aura Recording

    Gui, Tab, Movements
    Gui, Add, Text, x30 y80 w300 h25, Obby pathing and movement settings.

    Gui, Tab, PotionCraft
    Gui, Add, Text, x30 y80 w300 h25, Potion crafting macro files.
    Gui, Add, Text, x30 y105 w400 h100, Select and run potion crafting macros.

    Gui, Tab, Stats
    Gui, Add, Text, x30 y80 w300 h25, Session Statistics
    Gui, Add, Text, x30 y105 w200 h25 vStatsBiomeCounts, Biome Counts: --
    Gui, Add, Text, x30 y130 w200 h25 vStatsMerchantCounts, Merchant Counts: --

    Gui, Tab, OtherFeatures
    Gui, Add, Text, x30 y80 w400 h200, Additional features and toggles.

    Gui, Tab, Customization
    Gui, Add, Text, x30 y80 w200 h25, Theme:
    Gui, Add, DropDownList, x130 y80 w150 h200 vThemeDDL, solar|midnight|dark|light|cyborg|flatly|journal|lumen|paper|sandstone|simplex|united|yeti
    Gui, Add, Text, x30 y110 w200 h25, Background Image:
    Gui, Add, Edit, x130 y110 w300 h25 vBgImageEdit
    Gui, Add, Button, x440 y110 w80 h25 gBtnBrowseBg, Browse

    Gui, Tab, Credits
    Gui, Add, Text, x30 y80 w400 h300, Fioteab Macro Development Team`n`nFio/Fioretti - Fioteab Main Developer`n(Original Coteab) - Vapure/@criticize.`n(Original Coteab) - Maxstellar`n(Original Coteab) - Til/Comet`n`nDiscord WIP`nGitHub: Fioteab Macro!

    Gui, Tab, Donations
    Gui, Add, Text, x30 y80 w400 h200, Donations page`n`nFio is not accepting donations at this time.

    Gui, Tab

    Gui, Add, Text, x10 y700 w980 h20, Fioteab Macro — Roblox Sol's RNG Automation Tool

    Gui, +LabelGuiMain

    Gui, Show, w1000 h700

    Gui_UpdateStatus("Idle")
}

Gui_UpdateStatus(status) {
    GuiControl,, StatusLabel, Status: %status%
}

Gui_UpdateBiome(biome) {
    GuiControl,, BiomeLabel, Biome: %biome%
}

Gui_UpdateSessionTime(timeStr) {
    GuiControl,, SessionLabel, Session: %timeStr%
}

BtnStart() {
    StartDetection()
}

BtnStop() {
    StopDetection()
}

BtnSaveWebhook() {
    GuiControlGet, url, , WebhookURL
    ConfigSet("webhook_url", "", url)
    ConfigSave()
    LogMessage("Webhook URL saved.")
}

BtnCalibrate() {
    LogMessage("Calibration mode started.")
}

BtnBrowseBg() {
    FileSelectFile, bgFile, 3, , Select Background Image, Images (*.png; *.jpg; *.jpeg; *.bmp)
    if (bgFile != "")
        GuiControl,, BgImageEdit, %bgFile%
}

GuiMain:
GuiClose:
    StopDetection()
    ConfigSave()
    ExitApp
    return