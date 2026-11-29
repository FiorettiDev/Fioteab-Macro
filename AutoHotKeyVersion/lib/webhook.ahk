;===============================================================================
; lib/webhook.ahk â€” Discord webhooks with multipart image attachments
;===============================================================================

g_webhookFooter := "Fioteab Macro v2.1.8-hotfix1"
g_webhookIcon := "https://i.postimg.cc/rsXpGncL/Noteab-Biome-Tracker.png"

Webhook_Send(urls, content, embeds, attachments) {
    for each, url in urls {
        if (url = "")
            continue

        payload := {}
        if (content != "")
            payload.content := content

        if (IsObject(embeds) && embeds.MaxIndex() > 0)
            payload.embeds := embeds

        jsonPayload := JSON_Encode(payload)

        boundary := "----AHKWebhookBoundary" . A_TickCount . SubStr(A_NowUTC, 1, 14)

        body := "--" . boundary . "`r`n"
        body .= "Content-Disposition: form-data; name=""payload_json""`r`n"
        body .= "Content-Type: application/json`r`n`r`n"
        body .= jsonPayload . "`r`n"

        if (IsObject(attachments)) {
            for each, filePath in attachments {
                if (!FileExist(filePath))
                    continue
                SplitPath, filePath, fileName
                FileRead, fileContent, *c %filePath%
                body .= "--" . boundary . "`r`n"
                body .= "Content-Disposition: form-data; name=""file""; filename=""" . fileName . """" . "`r`n"
                body .= "Content-Type: image/png`r`n`r`n"
                body .= fileContent . "`r`n"
            }
        }

        body .= "--" . boundary . "--`r`n"

        whr := ComObjCreate("WinHttp.WinHttpRequest.5.1")
        whr.Open("POST", url, false)
        whr.SetRequestHeader("Content-Type", "multipart/form-data; boundary=" . boundary)
        whr.SetRequestHeader("User-Agent", "FioteabMacro/2.1.8")

        try {
            whr.Send(body)
            status := whr.Status
            if (status = 200 || status = 204) {
                LogMessage("Webhook sent successfully to " . url)
            } else {
                LogMessage("Webhook failed with status " . status . " for " . url)
            }
        } catch e {
            LogMessage("Webhook exception: " . e.Message)
        }
    }
}

Webhook_SendBiome(biome, messageType, action) {
    urls := GetWebhookURLs()
    if (!IsObject(urls) || urls.MaxIndex() = 0)
        return

    embed := {}
    if (action = "start") {
        embed.title := "ðŸŒ Biome Detected: " . biome
    } else if (action = "end") {
        embed.title := "ðŸ Biome Ended: " . biome
    } else {
        return
    }
    embed.color := GetBiomeColor(biome)
    embed.timestamp := A_YYYY . "-" . A_MM . "-" . A_DD "T" . A_Hour . ":" . A_Min . ":" . A_Sec . "Z"
    embed.footer := {}
    embed.footer.text := g_webhookFooter
    embed.footer.icon_url := g_webhookIcon
    Webhook_Send(urls, "", [embed], [])
}

Webhook_SendStatus(message, color) {
    if (color = "")
        color := 0xffffff

    urls := GetWebhookURLs()
    if (!IsObject(urls) || urls.MaxIndex() = 0)
        return

    embed := {}
    embed.description := "> " . message
    embed.color := color
    embed.timestamp := A_YYYY . "-" . A_MM . "-" . A_DD "T" . A_Hour . ":" . A_Min . ":" . A_Sec . "Z"
    embed.footer := {}
    embed.footer.text := g_webhookFooter
    embed.footer.icon_url := g_webhookIcon
    Webhook_Send(urls, "", [embed], [])
}

Webhook_SendMerchant(merchantName, items, screenshotPath) {
    urls := GetWebhookURLs()
    if (!IsObject(urls) || urls.MaxIndex() = 0)
        return

    attachments := []
    if (screenshotPath != "" && FileExist(screenshotPath))
        attachments.Push(screenshotPath)

    embed := {}
    embed.title := "ðŸ›’ Merchant Detected: " . merchantName
    embed.description := "Items found: " . items
    embed.color := 0x00ff00
    embed.timestamp := A_YYYY . "-" . A_MM . "-" . A_DD "T" . A_Hour . ":" . A_Min . ":" . A_Sec . "Z"
    embed.footer := {}
    embed.footer.text := g_webhookFooter
    embed.footer.icon_url := g_webhookIcon
    Webhook_Send(urls, "", [embed], attachments)
}

Webhook_SendEgg(eggName, screenshotPath) {
    urls := GetWebhookURLs()
    if (!IsObject(urls) || urls.MaxIndex() = 0)
        return

    attachments := []
    if (screenshotPath != "" && FileExist(screenshotPath))
        attachments.Push(screenshotPath)

    embed := {}
    embed.title := "ðŸ¥š Egg Detected: " . eggName
    embed.color := 0xffd700
    embed.timestamp := A_YYYY . "-" . A_MM . "-" . A_DD "T" . A_Hour . ":" . A_Min . ":" . A_Sec . "Z"
    embed.footer := {}
    embed.footer.text := g_webhookFooter
    embed.footer.icon_url := g_webhookIcon
    Webhook_Send(urls, "", [embed], attachments)
}

Webhook_SendPlayerLogger(player, action) {
    urls := GetWebhookURLs()
    if (!IsObject(urls) || urls.MaxIndex() = 0)
        return

    embed := {}
    embed.title := "ðŸ‘¥ Player " . action
    embed.description := player
    embed.color := 0x0099ff
    embed.timestamp := A_YYYY . "-" . A_MM . "-" . A_DD "T" . A_Hour . ":" . A_Min . ":" . A_Sec . "Z"
    embed.footer := {}
    embed.footer.text := g_webhookFooter
    embed.footer.icon_url := g_webhookIcon
    Webhook_Send(urls, "", [embed], [])
}

GetWebhookURLs() {
    urls := []
    raw := ConfigGet("webhook_url", "", "")

    if (raw = "")
        return urls

    if (SubStr(raw, 1, 1) = "[") {
        parsed := JSON_Decode(raw)
        if (IsObject(parsed)) {
            for each, url in parsed
                urls.Push(url)
        }
    } else {
        urls.Push(raw)
    }

    return urls
}

GetBiomeColor(biome) {
    global g_biomeData
    if (IsObject(g_biomeData) && objKeyExists(g_biomeData, biome)) {
        colorStr := g_biomeData[biome].color
        if (SubStr(colorStr, 1, 2) = "0x")
            return SubStr(colorStr, 3) + 0
    }
    return 0xffffff
}
