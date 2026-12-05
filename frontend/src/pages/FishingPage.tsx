import { useConfig } from "../contexts/ConfigContext";
import ToggleSwitch from "../components/ToggleSwitch";
import { BIOME_DRIVE_MAP, BIOME_COLORS } from "./MiscPage";

type FishingCalibrationItem = {
    key: string;
    label: string;
    isRegion?: boolean;
    fallback: number[];
};

const FISHING_CALIBRATIONS: FishingCalibrationItem[] = [
    { key: "fishing_detect_pixel", label: "Fishing Detect Pixel", fallback: [1176, 836] },
    { key: "fishing_click_position", label: "Start Fishing Button", fallback: [862, 843] },
    { key: "fishing_midbar_sample_pos", label: "Mid Bar Sample Position", fallback: [955, 767] },
    { key: "fishing_close_button_pos", label: "Fishing Close Button", fallback: [1113, 342] },
    { key: "fishing_bar_region", label: "Fishing Bar Region", isRegion: true, fallback: [757, 762, 405, 21] },
    { key: "fishing_flarg_dialogue_box", label: "Captain Flarg Dialogue Box", fallback: [1046, 782] },
    { key: "fishing_shop_open_button", label: "Open Fishing Shop", fallback: [616, 938] },
    { key: "fishing_shop_sell_tab", label: "Fishing Shop Sell Tab", fallback: [1285, 312] },
    { key: "fishing_shop_close_button", label: "Close Fishing Shop", fallback: [1458, 269] },
    { key: "fishing_shop_first_fish", label: "First Fish In Shop", fallback: [827, 404] },
    { key: "fishing_shop_sell_all_button", label: "Sell All Button", fallback: [662, 799] },
    { key: "fishing_confirm_sell_all_button", label: "Confirm Sell All Button", fallback: [800, 619] },
    { key: "fishing_bugged_ui_pos", label: "Bugged Fishing UI (click when stuck)", fallback: [1167, 477] },
];

function formatPoint(value: any, fallback: number[]) {
    const arr = Array.isArray(value) ? value : fallback;
    return `[${Number(arr[0]) || 0}, ${Number(arr[1]) || 0}]`;
}

function formatRegion(value: any, fallback: number[]) {
    const arr = Array.isArray(value) ? value : fallback;
    return `[${Number(arr[0]) || 0}, ${Number(arr[1]) || 0}, ${Number(arr[2]) || 0}, ${Number(arr[3]) || 0}]`;
}

export default function FishingPage() {
    const { config, saveConfig, error } = useConfig();

    if (error) return <div style={{ padding: "20px", color: "red" }}>Error: {error}</div>;
    if (!config) return <div style={{ padding: "20px" }}>Loading...</div>;

    const updateConfig = (key: string, value: any) => {
        saveConfig({ ...config, [key]: value });
    };

    const handleFishingFailsafeToggle = (enabled: boolean) => {
        if (!enabled) {
            updateConfig("fishing_failsafe_rejoin", false);
            return;
        }

        const reconnectEnabled = Boolean(config.auto_reconnect);
        if (!reconnectEnabled) {
            updateConfig("fishing_failsafe_rejoin", false);
            alert("you need to enable reconnect feature for fishing failsafe to work");
            if (typeof (window as any).onNavigateTab === "function") {
                (window as any).onNavigateTab("misc");
            }
            return;
        }

        updateConfig("fishing_failsafe_rejoin", true);
    };

    const handleFishingMerchantMTPToggle = (enabled: boolean) => {
        updateConfig("fishing_auto_merchant", enabled);
    };

    const fishingMode = config.fishing_mode || false;
    const pathToFishingOnStart = config.fishing_path_on_start !== false;
    const sellFishOnRejoin = config.fishing_sell_on_rejoin !== false;
    const fishingFailsafe = config.fishing_failsafe_rejoin || false;
    const fishSellingEnabled = config.fishing_enable_selling || false;
    const equipAuraBeforeMovement = config.fishing_equip_aura_before_movement || false;
    const fishingMerchantEnabled = config.fishing_auto_merchant || false;
    const fishingQuestBoardEnabled = config.fishing_quest_board || false;
    const fishingMemoryMatchEnabled = config.fishing_memory_match || false;
    const buggedUiFailsafe = config.fishing_bugged_ui_rejoin_failsafe !== false;

    const displayAllCalibrationsOnScreen = async () => {
        try {
            if ((window as any).pywebview?.api?.display_all_fishing_calibrations_on_screen) {
                await (window as any).pywebview.api.display_all_fishing_calibrations_on_screen(3500);
            }
        } catch (e) {
            console.error("Failed to display fishing calibrations on screen:", e);
            alert("Failed to display fishing calibrations on screen: " + e);
        }
    };

    return (
        <>
            <div className="page-header">
                <h2>Fishing</h2>
                <p>Run fishing logic while suppressing other automatic feature loops</p>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🎣</div>
                    <div>
                        <h3>Fishing Mode</h3>
                        <p>When enabled, the macro runs fishing logic and pauses most other automations</p>
                    </div>
                </div>

                <ToggleSwitch
                    label="Enable Fishing Mode"
                    description="Auto Pop Buff still has priority and will interrupt fishing. Remote Control stays enabled."
                    checked={fishingMode}
                    onChange={(val) => updateConfig("fishing_mode", val)}
                />

                <ToggleSwitch
                    label="Path to fishing upon macro start"
                    description="Walk to the fishing spot when fishing first starts. Later returns from selling or reconnecting still use the path."
                    checked={pathToFishingOnStart}
                    onChange={(val) => updateConfig("fishing_path_on_start", val)}
                />

                <div className="form-row" style={{ marginTop: "8px" }}>
                    <div className="form-group">
                        <label className="form-label">Fishing actions delay (in miliseconds)</label>
                        <p style={{ margin: "2px 0 6px 0", fontSize: "0.82em", color: "var(--text-color)", opacity: 0.7 }}>
                            Use negative values (e.g. -200) to speed up fishing actions beyond default timing
                        </p>
                        <input
                            className="form-input"
                            type="number"
                            value={config.fishing_actions_delay_ms ?? "100"}
                            onChange={(e) => updateConfig("fishing_actions_delay_ms", e.target.value)}
                            style={{ width: "90px" }}
                        />
                    </div>
                </div>

                <div className="form-row" style={{ marginTop: "15px", marginLeft: "10px", paddingBottom: "10px" }}>
                    <div className="form-group">
                        <label className="form-label" style={{ fontWeight: "bold" }}>Fishing Path Playback Multiplier (FPS Compensation)</label>
                        <p style={{ margin: "2px 0 8px 0", fontSize: "0.85em", color: "var(--text-color)", opacity: 0.8 }}>
                            If you get stuck or fall short while walking during fishing or fish selling (due to low FPS), increase this (e.g. 1.1 or 1.25). Higher multiplier = character walks for longer (otherwise keep it at 1.0 if you got consistent fps around 60+)
                        </p>
                        <input
                            className="form-input"
                            type="number"
                            step="0.01"
                            min="1.0"
                            max="2.0"
                            value={config.fishing_playback_multiplier ?? "1.0"}
                            onChange={(e) => updateConfig("fishing_playback_multiplier", e.target.value)}
                            onBlur={(e) => {
                                let val = parseFloat(e.target.value);
                                if (isNaN(val) || val < 1.0) updateConfig("fishing_playback_multiplier", "1.0");
                            }}
                            style={{ width: "90px" }}
                        />
                    </div>
                </div>
                {Number(config.fishing_playback_multiplier) < 1 && (
                    <div className="info-banner" style={{ marginTop: "5px", color: "var(--warning-color, #ffaa00)" }}>
                        ⚠️ If you set fish path multiplier below 1.0, the macro will automatically default it back to 1.0 :aga:
                    </div>
                )}

                <ToggleSwitch
                    label="Fishing failsafe (rejoin if timeout)"
                    description="If no fishing minigame is detected for 60 seconds after the last Start Fishing click, close Roblox so reconnect logic can take over."
                    checked={fishingFailsafe}
                    onChange={handleFishingFailsafeToggle}
                />

                <ToggleSwitch
                    label="Bugged fishing UI failsafe (on by default)"
                    description="On timeout, click the Bugged Fishing UI calibration point first. If still no fish after 60s, then trigger rejoin. Disable to skip the bugged UI click step."
                    checked={buggedUiFailsafe}
                    onChange={(val) => updateConfig("fishing_bugged_ui_rejoin_failsafe", val)}
                />

                <ToggleSwitch
                    label="Enable fish selling"
                    description="Automatically run fish selling flow after enough catches."
                    checked={fishSellingEnabled}
                    onChange={(val) => updateConfig("fishing_enable_selling", val)}
                />
                {fishSellingEnabled && (
                    <ToggleSwitch
                        label="Sell fish upon rejoining"
                        description="Sell the configured number of fish after reconnecting. If disabled, keep the catch count and sell when the threshold is reached."
                        checked={sellFishOnRejoin}
                        onChange={(val) => updateConfig("fishing_sell_on_rejoin", val)}
                    />
                )}
                {fishSellingEnabled && (
                    <div className="form-row" style={{ marginTop: "8px" }}>
                        <div className="form-group">
                            <label className="form-label">Sell after x fish</label>
                            <input
                                className="form-input"
                                value={config.fishing_sell_after_x_fish ?? "30"}
                                onChange={(e) => updateConfig("fishing_sell_after_x_fish", e.target.value)}
                                style={{ width: "90px" }}
                            />
                        </div>
                        <div className="form-group">
                            <label className="form-label">Sell how many fish</label>
                            <input
                                className="form-input"
                                value={config.fishing_sell_how_many_fish ?? "1"}
                                onChange={(e) => updateConfig("fishing_sell_how_many_fish", e.target.value)}
                                style={{ width: "90px" }}
                            />
                        </div>
                    </div>
                )}

                <ToggleSwitch
                    label="Equip an aura before movement"
                    description="Before walking to fish or sell fish, equip the aura name below using Aura calibration points."
                    checked={equipAuraBeforeMovement}
                    onChange={(val) => updateConfig("fishing_equip_aura_before_movement", val)}
                />
                {equipAuraBeforeMovement && (
                    <div className="form-row" style={{ marginTop: "8px" }}>
                        <div className="form-group">
                            <label className="form-label">Aura name to equip</label>
                            <input
                                className="form-input"
                                value={config.fishing_movement_aura_name || ""}
                                onChange={(e) => updateConfig("fishing_movement_aura_name", e.target.value)}
                                style={{ width: "220px" }}
                                placeholder="Enter aura name"
                            />
                        </div>
                    </div>
                )}

                <ToggleSwitch
                    label="Auto merchant while fishing"
                    description="Runs the auto-merchant routine when a merchant appears in Roblox logs."
                    checked={fishingMerchantEnabled}
                    onChange={handleFishingMerchantMTPToggle}
                />

                <ToggleSwitch
                    label="Auto Quest Board while fishing"
                    description="Runs the auto quest board routine while fishing is enabled."
                    checked={fishingQuestBoardEnabled}
                    onChange={(val) => updateConfig("fishing_quest_board", val)}
                />

                <ToggleSwitch
                    label="Auto Memory Match while fishing"
                    description="Runs the auto memory match routine while fishing is enabled."
                    checked={fishingMemoryMatchEnabled}
                    onChange={(val) => updateConfig("fishing_memory_match", val)}
                />

                {fishingMerchantEnabled && (
                    <div style={{ marginTop: "10px" }}>
                        <label style={{ marginBottom: "8px", display: "block", fontFamily: '"Sarpanch", sans-serif', textTransform: "uppercase", fontSize: "11px", letterSpacing: "0.05em", color: "var(--text-secondary)" }}>
                            Teleport to these merchants:
                        </label>
                        <div style={{ display: "flex", flexWrap: "wrap", gap: "6px" }}>
                            {["Mari", "Jester", "Rin"].map((m) => {
                                const selected = (config.standalone_merchant_log_merchants || []).includes(m);
                                const colors: Record<string, string> = { Mari: "#FFFFFF", Jester: "#8e59e9", Rin: "#ea7d3d" };
                                const color = colors[m] || "#ffffff";
                                const r = parseInt(color.slice(1, 3), 16), g = parseInt(color.slice(3, 5), 16), b = parseInt(color.slice(5, 7), 16);
                                return (
                                    <button
                                        key={m}
                                        onClick={() => {
                                            const cur = config.standalone_merchant_log_merchants || [];
                                            updateConfig("standalone_merchant_log_merchants",
                                                selected ? cur.filter((x: string) => x !== m) : [...cur, m]);
                                        }}
                                        className="btn btn-secondary"
                                        style={{
                                            border: `1px solid ${selected ? color : `rgba(${r},${g},${b},0.15)`}`,
                                            background: selected ? `rgba(${r},${g},${b},0.15)` : "rgba(0,0,0,0.3)",
                                            color: selected ? color : `rgba(${r},${g},${b},0.5)`,
                                        }}
                                    >
                                        {m}
                                    </button>
                                );
                            })}
                        </div>
                    </div>
                )}

                <ToggleSwitch
                    label="Use BR/SC/BS while fishing"
                    description="Run Biome Randomizer, Strange Controller and Biome Selector during fishing downtimes."
                    checked={config.fishing_use_br_sc_bs || false}
                    onChange={(val) => updateConfig("fishing_use_br_sc_bs", val)}
                />

                {config.fishing_use_br_sc_bs && (
                    <ToggleSwitch
                        label="Change settings for fishing only"
                        description="Use separate BR/SC/BS switches and biome exclusions for fishing."
                        checked={config.fishing_br_sc_bs_fishing_only || false}
                        onChange={(val) => updateConfig("fishing_br_sc_bs_fishing_only", val)}
                    />
                )}

                {config.fishing_use_br_sc_bs && config.fishing_br_sc_bs_fishing_only && (
                    <>
                        <ToggleSwitch
                            label="Biome Randomizer"
                            description="Enable BR during fishing."
                            checked={config.fishing_br || false}
                            onChange={(val) => updateConfig("fishing_br", val)}
                        />
                        <ToggleSwitch
                            label="Strange Controller"
                            description="Enable SC during fishing."
                            checked={config.fishing_sc || false}
                            onChange={(val) => updateConfig("fishing_sc", val)}
                        />
                        <ToggleSwitch
                            label="Biome Selector"
                            description="Enable BS during fishing."
                            checked={config.fishing_bs || false}
                            onChange={(val) => updateConfig("fishing_bs", val)}
                        />

                        <div style={{ marginTop: "10px" }}>
                            <label style={{ marginBottom: "8px", display: "block", fontFamily: '"Sarpanch", sans-serif', textTransform: "uppercase", fontSize: "11px", letterSpacing: "0.05em", color: "var(--text-secondary)" }}>
                                Do NOT use BR/SC/BS during these biomes:
                            </label>
                            <div style={{ display: "flex", flexWrap: "wrap", gap: "4px" }}>
                                {["WINDY", "RAINY", "SNOWY", "SAND STORM", "HELL", "STARFALL", "CORRUPTION", "NULL", "AURORA", "HEAVEN", "EGGLAND", "SINGULARITY"].map((biome) => {
                                    const selected = (config.fishing_disabled_biomes_br_sc || []).includes(biome);
                                    const biomeColors: Record<string, string> = { "WINDY": "#F2F6FF", "RAINY": "#027cbd", "SNOWY": "#Dceff9", "SAND STORM": "#8F7057", "HELL": "#ff4719", "STARFALL": "#011ab7", "CORRUPTION": "#6d32a8", "NULL": "#838383", "AURORA": "#0047ab", "HEAVEN": "#FFE8A0", "EGGLAND": "#d4fc8d", "SINGULARITY": "#cf4023" };
                                    const color = biomeColors[biome] || "#ffffff";
                                    const r = parseInt(color.slice(1, 3), 16), g = parseInt(color.slice(3, 5), 16), b = parseInt(color.slice(5, 7), 16);
                                    return (
                                        <button
                                            key={biome}
                                            onClick={() => {
                                                const cur = config.fishing_disabled_biomes_br_sc || [];
                                                updateConfig("fishing_disabled_biomes_br_sc",
                                                    selected ? cur.filter((x: string) => x !== biome) : [...cur, biome]);
                                            }}
                                            className="btn btn-secondary"
                                            style={{
                                                border: `1px solid ${selected ? color : `rgba(${r},${g},${b},0.15)`}`,
                                                background: selected ? `rgba(${r},${g},${b},0.15)` : "rgba(0,0,0,0.3)",
                                                color: selected ? color : `rgba(${r},${g},${b},0.5)`,
                                            }}
                                        >
                                            {biome}
                                        </button>
                                    );
                                })}
                            </div>
                        </div>

                        {config.fishing_bs && (
                            <div style={{ marginTop: "10px" }}>
                                <label style={{ marginBottom: "8px", display: "block", fontFamily: '"Sarpanch", sans-serif', textTransform: "uppercase", fontSize: "11px", letterSpacing: "0.05em", color: "var(--text-secondary)" }}>
                                    Biome Selector Drive:
                                </label>
                                <div style={{ display: "flex", flexWrap: "wrap", gap: "4px" }}>
                                    {Object.entries(BIOME_DRIVE_MAP).map(([biome, drive]) => {
                                        const selected = (config.fishing_biome_selector_drive || "Raging Gale Drive") === drive;
                                        const color = BIOME_COLORS[biome] || "#ffffff";
                                        const r = parseInt(color.slice(1, 3), 16), g = parseInt(color.slice(3, 5), 16), b = parseInt(color.slice(5, 7), 16);
                                        return (
                                            <button
                                                key={biome}
                                                onClick={() => updateConfig("fishing_biome_selector_drive", drive)}
                                                className="btn btn-secondary"
                                                style={{
                                                    border: `1px solid ${selected ? color : `rgba(${r},${g},${b},0.15)`}`,
                                                    background: selected ? `rgba(${r},${g},${b},0.15)` : "rgba(0,0,0,0.3)",
                                                    color: selected ? color : `rgba(${r},${g},${b},0.5)`,
                                                }}
                                            >
                                                {biome}
                                            </button>
                                        );
                                    })}
                                </div>
                                <div style={{ marginTop: "10px" }}>
                                    <ToggleSwitch
                                        label="Auto craft drive if missing"
                                        description="When the selected drive isn't found, craft it at Jake's Workshop then retry"
                                        checked={config.fishing_auto_craft_drive || false}
                                        onChange={(val) => updateConfig("fishing_auto_craft_drive", val)}
                                    />
                                </div>
                            </div>
                        )}
                    </>
                )}

                {fishingMode && (
                    <div className="info-banner" style={{ marginTop: "10px" }}>
                        Fishing mode is active. Movements, potion crafting, periodic screenshots, aura screenshots, daily quest claiming, and other non-essential mouse actions are paused. Fishing auto merchant, auto quest board and auto memory match can still run if enabled above.
                    </div>
                )}
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">📍</div>
                    <div>
                        <h3>Fishing Calibration Values</h3>
                        <p>Edit these in Macro Calibrations &gt; Fishing Calibration</p>
                    </div>
                </div>

                <div style={{ marginBottom: "12px" }}>
                    <button
                        className="btn btn-sm"
                        style={{ whiteSpace: "nowrap", padding: "6px 12px" }}
                        onClick={displayAllCalibrationsOnScreen}
                    >
                        Display On Screen Calibration
                    </button>
                </div>

                <div className="settings-grid">
                    {FISHING_CALIBRATIONS.map((item) => (
                        <div
                            key={item.key}
                            className="setting-row"
                            style={{ display: "grid", gridTemplateColumns: "1fr auto", alignItems: "center", gap: "8px" }}
                        >
                            <span className="setting-label">{item.label}</span>
                            <code>
                                {item.isRegion
                                    ? formatRegion((config as any)[item.key], item.fallback)
                                    : formatPoint((config as any)[item.key], item.fallback)}
                            </code>
                        </div>
                    ))}
                </div>
            </div>
        </>
    );
}