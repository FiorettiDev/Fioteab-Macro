;===============================================================================
; lib/config.ahk â€” Configuration load/save with defaults and normalization
;===============================================================================

g_configFile := ""
g_config := {}
g_configDirty := false

g_defaultAutoPopBuffs := []
for each, _buff in [ "Fortune Potion I", "Fortune Potion II", "Fortune Potion III", "Godlike Potion", "Haste Potion I", "Haste Potion II", "Haste Potion III", "Heavenly Potion", "Lucky Potion", "Oblivion Potion", "Potion of bound", "Rune of Everything", "Speed Potion", "Stella's Candle", "Strange Potion I", "Strange Potion II", "Transcendent Potion", "Warp Potion", "Xyz Potion" ]
    g_defaultAutoPopBuffs.Push(_buff)

g_defaultAutoPopBiomes := []
for each, _biome in [ "WINDY", "RAINY", "SNOWY", "SAND STORM", "HELL", "STARFALL", "CORRUPTION", "NULL", "GLITCHED", "DREAMSPACE", "CYBERSPACE", "AURORA", "HEAVEN", "EGGLAND", "SINGULARITY" ]
    g_defaultAutoPopBiomes.Push(_biome)

g_rareBiomes := { "GLITCHED": true, "DREAMSPACE": true, "CYBERSPACE": true }

ConfigInit() {
    global g_configFile, g_config

    appdata := A_AppData . "\CoteabMacro"
    FileCreateDir, %appdata%
    FileCreateDir, %appdata%\logs
    FileCreateDir, %appdata%\images
    FileCreateDir, %appdata%\resources\paths

    g_configFile := appdata . "\config.json"

    loaded := ConfigLoad()
    if (loaded = "") {
        g_config := ConfigGetDefaults()
        ConfigSave()
    } else {
        g_config := loaded
        g_config := ConfigNormalize(g_config)
    }

    return g_config
}

ConfigLoad() {
    global g_configFile

    if (!FileExist(g_configFile))
        return ""

    FileRead, raw, %g_configFile%
    if (ErrorLevel)
        return ""

    raw := Trim(raw)
    if (raw = "")
        return ""

    decoded := JSON_Decode(raw)
    if (!IsObject(decoded))
        return ""

    return decoded
}

ConfigSave() {
    global g_configFile, g_config, g_configDirty

    if (!g_configDirty)
        return

    g_config := ConfigNormalize(g_config)
    json := JSON_Encode(g_config)

    tempFile := g_configFile . ".tmp"
    FileDelete, %tempFile%
    FileAppend, %json%, %tempFile%
    if (ErrorLevel) {
        g_configDirty := false
        return false
    }
    }

ConfigGetDefaults() {
    global g_defaultAutoPopBuffs, g_defaultAutoPopBiomes, g_rareBiomes

    cfg := {}

    cfg.webhook_url := ""
    cfg.private_server_link := ""
    cfg.roblox_username := ""
    cfg.auto_reconnect := false
    cfg.biome_notifier := {}
    cfg.biome_pings := {}
    cfg.biome_counts := {}
    cfg.merchant_counts := { "Mari": 0, "Jester": 0, "Rin": 0 }
    cfg.custom_biome_overrides := {}
    cfg.session_time := "0:00:00"
    cfg.session_window_start := ""
    cfg.macro_last_start := ""
    cfg.selected_theme := "solar"
    cfg.dont_ask_for_update := false
    cfg.auto_update_enabled := true
    cfg.anti_afk := true
    cfg.enable_idle_mode := false
    cfg.auto_roblox_fullscreen := false
    cfg.enable_glitch_effect := false
    cfg.auto_chat_close := false
    cfg.azerty_mode := false
    cfg.fishing_mode := false
    cfg.fishing_use_merchant_ocr_every_x_fish := false
    cfg.tesseract_path := ""

    auto_pop_buffs := {}
    for each, buff in g_defaultAutoPopBuffs
        auto_pop_buffs[buff] := [false, 1]
    cfg.auto_pop_buffs := auto_pop_buffs

    auto_pop_biomes := {}
    for each, biome in g_defaultAutoPopBiomes {
        biomeBuffs := {}
        for each, buff in g_defaultAutoPopBuffs
            biomeBuffs[buff] := [false, 1]
        auto_pop_biomes[biome] := { "enabled": false, "buffs": biomeBuffs }
    }
    cfg.auto_pop_biomes := auto_pop_biomes

    for each, biome in g_defaultAutoPopBiomes {
        if (g_rareBiomes[biome]) {
            rareBuffs := {}
            for each, buff in g_defaultAutoPopBuffs
                rareBuffs[buff] := [false, 1]
            cfg.auto_pop_biomes[biome] := { "enabled": true, "buffs": rareBuffs }
        }
    }

    cfg.window_positions := {}
    cfg.calibration_data := {}

    return cfg
}

objKeyExists(obj, key) {
    for k in obj
        if (k = key)
            return true
    return false
}

ConfigNormalize(cfg) {
    global g_defaultAutoPopBuffs, g_defaultAutoPopBiomes, g_rareBiomes

    defaults := ConfigGetDefaults()

    for k, v in defaults {
        if (!objKeyExists(cfg, k))
            cfg[k] := v
    }

    if (!IsObject(cfg.biome_notifier))
        cfg.biome_notifier := {}
    for each, biome in g_defaultAutoPopBiomes {
        if (!objKeyExists(cfg.biome_notifier, biome))
            cfg.biome_notifier[biome] := "Message"
    }

    if (!IsObject(cfg.merchant_counts))
        cfg.merchant_counts := {}
    for each, m in [ "Mari", "Jester", "Rin" ] {
        if (!objKeyExists(cfg.merchant_counts, m))
            cfg.merchant_counts[m] := 0
    }

    g_configDirty := true
    return cfg
}

ConfigGet(section, key, default = "") {
    global g_config

    if (section = "") {
        return (objKeyExists(g_config, key)) ? g_config[key] : default
    }

    if (IsObject(g_config[section]) && objKeyExists(g_config[section], key))
        return g_config[section][key]

    return default
}

ConfigSet(section, key, value) {
    global g_config, g_configDirty

    if (section = "") {
        g_config[key] := value
    } else {
        if (!IsObject(g_config[section]))
            g_config[section] := {}
        g_config[section][key] := value
    }
    g_configDirty := true
    return true
}

ConfigGetAll() {
    global g_config
    return g_config
}

ConfigSetAll(cfg) {
    global g_config, g_configDirty
    g_config := cfg
    g_configDirty := true
}

