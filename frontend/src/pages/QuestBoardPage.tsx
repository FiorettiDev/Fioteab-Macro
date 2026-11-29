import { useConfig } from "../contexts/ConfigContext";
import ToggleSwitch from "../components/ToggleSwitch";
import { useEffect, useState } from "react";

const QUESTBOARD_URL =
    "https://raw.githubusercontent.com/FiorettiDev/Fioteab-Macro/refs/heads/main/assets/questboard.json";

const FALLBACK_QUESTS = [
    "Basic Hunt",
    "Epic Hunt",
    "Unique Hunt",
    "Legendary Hunt",
    "Mythic Hunt",
    "Finding a person",
    "Meditation I",
    "Meditation II",
    "Windy Breakthrough",
    "Snowy Breakthrough",
    "Rainy Breakthrough",
    "SandStorm Breakthrough",
    "Starfall Breakthrough",
    "Hell Breakthrough",
    "Corruption Breakthrough",
    "Null Breakthrough",
];

export default function QuestBoardPage() {
    const { config, saveConfigPatch, error } = useConfig();
    const [quests, setQuests] = useState<string[]>(FALLBACK_QUESTS);
    const [open, setOpen] = useState(false);

    useEffect(() => {
        let cancelled = false;
        fetch(QUESTBOARD_URL)
            .then((res) => res.json())
            .then((data: any) => {
                if (cancelled || !data || typeof data !== "object") return;
                const titles = Object.values(data)
                    .map((v: any) => v?.quest_title)
                    .filter((v: any) => typeof v === "string" && v) as string[];
                if (titles.length) setQuests(titles);
            })
            .catch(() => {});
        return () => {
            cancelled = true;
        };
    }, []);

    if (error) return <div style={{ padding: "20px", color: "red" }}>Error: {error}</div>;
    if (!config) return <div style={{ padding: "20px" }}>Loading...</div>;

    const updateConfig = (key: string, value: any) => {
        saveConfigPatch(key, value);
    };

    const enabledMap = (config.quest_board_enabled || {}) as Record<string, boolean>;
    const isEnabled = (quest: string) => enabledMap[quest] !== false;

    const setAll = (value: boolean) => {
        const next: Record<string, boolean> = {};
        quests.forEach((quest) => {
            next[quest] = value;
        });
        updateConfig("quest_board_enabled", next);
    };

    const toggleOne = (quest: string) => {
        const next = { ...enabledMap, [quest]: !isEnabled(quest) };
        updateConfig("quest_board_enabled", next);
    };

    return (
        <>
            <div className="page-header">
                <h2>Quest Board</h2>
                <p>Configure the Auto Quest Board module</p>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">📜</div>
                    <div>
                        <h3>Auto Quest Board</h3>
                        <p>Automatically accept or dismiss quest board quests</p>
                    </div>
                </div>

                <ToggleSwitch
                    label="Enable Auto Quest Board"
                    description="Run the quest board routine on an interval"
                    checked={config.enable_quest_board || false}
                    onChange={(val) => updateConfig("enable_quest_board", val)}
                />

                {config.enable_quest_board && (
                    <>
                        <ToggleSwitch
                            label="Discord embeds"
                            description="Send quest results to your webhook"
                            checked={config.quest_board_embeds || false}
                            onChange={(val) => updateConfig("quest_board_embeds", val)}
                        />

                        <div className="duration-input" style={{ marginTop: "6px", marginBottom: "10px" }}>
                            <label className="form-label">Interval:</label>
                            <input
                                className="form-input"
                                value={config.quest_board_interval_min || "30"}
                                onChange={(e) => updateConfig("quest_board_interval_min", e.target.value)}
                            />
                            <span className="unit">min</span>
                        </div>
                    </>
                )}

                <button
                    className="btn btn-secondary"
                    style={{ marginTop: "10px" }}
                    onClick={async () => {
                        try {
                            await window.pywebview?.api?.test_quest_board_webhook?.();
                        } catch (e) {
                            console.error(e);
                        }
                    }}
                >
                    Test Webhook
                </button>
            </div>

            <div className="card">
                <div
                    className="card-header"
                    onClick={() => setOpen(!open)}
                    style={{ cursor: "pointer", userSelect: "none" }}
                    title="Click to toggle"
                >
                    <div className="card-icon">🎯</div>
                    <div style={{ flexGrow: 1 }}>
                        <h3>Auto Quest Settings</h3>
                        <p>Select which quests to accept</p>
                    </div>
                    <div
                        style={{
                            fontSize: "1.2rem",
                            color: "var(--text-secondary)",
                            transform: open ? "rotate(180deg)" : "rotate(0deg)",
                            transition: "transform 0.2s",
                        }}
                    >
                        ▼
                    </div>
                </div>

                {open && (
                    <div style={{ padding: "10px 0" }}>
                        <div style={{ display: "flex", gap: "10px", marginBottom: "10px" }}>
                            <button className="btn btn-secondary" onClick={() => setAll(true)}>
                                Enable All
                            </button>
                            <button className="btn btn-secondary" onClick={() => setAll(false)}>
                                Disable All
                            </button>
                        </div>

                        <div className="item-table">
                            {quests.map((quest) => (
                                <div
                                    key={quest}
                                    className={`item-table-row ${isEnabled(quest) ? "item-row-active" : ""}`}
                                >
                                    <label className="item-col-name item-checkbox-label">
                                        <input
                                            type="checkbox"
                                            checked={isEnabled(quest)}
                                            onChange={() => toggleOne(quest)}
                                            className="item-checkbox"
                                            style={{ accentColor: "#7c5bf5" }}
                                        />
                                        <span>{quest}</span>
                                    </label>
                                </div>
                            ))}
                        </div>
                    </div>
                )}
            </div>
        </>
    );
}