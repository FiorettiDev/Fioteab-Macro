;===============================================================================
; lib/updater.ahk — Auto-update logic (placeholder URL)
;===============================================================================

UPDATE_LATEST_RELEASE_API_URL := ""
UPDATES_DISABLED := true

CheckForUpdates() {
    global UPDATE_LATEST_RELEASE_API_URL, UPDATES_DISABLED

    if (UPDATES_DISABLED)
        return

    if (UPDATE_LATEST_RELEASE_API_URL = "")
        return

    try {
        whr := ComObjCreate("WinHttp.WinHttpRequest.5.1")
        whr.Open("GET", UPDATE_LATEST_RELEASE_API_URL, false)
        whr.Send()
        response := whr.ResponseText

        data := JSON_Decode(response)
        if (IsObject(data) && objKeyExists(data, "tag_name")) {
            latestVersion := data.tag_name
            if (latestVersion != current_version) {
                downloadUrl := ""
                if (IsObject(data.assets)) {
                    for each, asset in data.assets {
                        if (IsObject(asset) && objKeyExists(asset, "name") && SubStr(asset.name, -4) = ".exe") {
                            downloadUrl := asset.browser_download_url
                            break
                        }
                    }
                }

                if (downloadUrl != "") {
                    LogMessage("Update available: " . latestVersion)
                    Gui_ShowUpdateAvailable(latestVersion, downloadUrl)
                }
            }
        }
    } catch e {
        LogMessage("Update check failed: " . e.Message)
    }
}

Gui_ShowUpdateAvailable(version, url) {
    MsgBox, 0x4003, Fioteab Macro — Update Available,
    ( LTrim
        A new version is available: v%version%

        Current version: v%current_version%

        Download: %url%

        Auto-update is currently disabled. Please download manually.
    )
}

DownloadAndApply(downloadURL, version = "") {
    global current_version

    if (downloadURL = "")
        return false

    tempExe := A_Temp . "\FioteabMacro_Update.exe"

    try {
        LogMessage("Downloading update: " . downloadURL)
        UrlDownloadToFile, %downloadURL%, %tempExe%

        if (ErrorLevel = 0 && FileExist(tempExe)) {
            LogMessage("Update downloaded. Applying...")
            Run, %tempExe%
            ExitApp
        }
    } catch e {
        LogMessage("Update download failed: " . e.Message)
    }

    return false
}


