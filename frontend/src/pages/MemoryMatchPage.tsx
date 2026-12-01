import { useConfig } from "../contexts/ConfigContext";
import ToggleSwitch from "../components/ToggleSwitch";
import { useEffect, useState } from "react";

export default function MemoryMatchPage() {
    const { config, saveConfigPatch, error } = useConfig();
    const [rewards, setRewards] = useState<string[]>([]);
    const [open, setOpen] = useState(false);

    useEffect(() => {
        let cancelled = false;
        window.pywebview?.api?.get_memory_rewards?.().then((data: any) => {
            if (!cancelled && Array.isArray(data)) setRewards(data);
        }).catch(() => {});
        return () => { cancelled = true; };
    }, []);

    if (error) return <div style={{ padding: "20px", color: "red" }}>Error: {error}</div>;
    if (!config) return <div style={{ padding: "20px" }}>Loading...</div>;

    const updateConfig = (key: string, value: any) => saveConfigPatch(key, value);
    const skip: string[] = Array.isArray(config.memory_skip) ? config.memory_skip : [];
    const isSkipped = (name: string) => skip.includes(name);
    const toggleSkip = (name: string) => {
        const next = isSkipped(name) ? skip.filter((n) => n !== name) : [...skip, name];
        updateConfig("memory_skip", next);
    };

    return (
        <>
            <div className="page-header">
                <h2>Memory Match</h2>
                <p>Configure the Auto Memory Match module</p>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🧠</div>
                    <div>
                        <h3>Auto Memory Match</h3>
                        <p>Walk to the stand and play every pair from memory</p>
                    </div>
                </div>

                <ToggleSwitch
                    label="Enable Auto Memory Match"
                    description="Run the memory match routine on an interval"
                    checked={config.enable_memory_match || false}
                    onChange={(val) => updateConfig("enable_memory_match", val)}
                />

                {config.enable_memory_match && (
                    <div className="duration-input" style={{ marginTop: "6px", marginBottom: "10px" }}>
                        <label className="form-label">Interval:</label>
                        <input
                            className="form-input"
                            value={config.memory_match_interval_min || "720"}
                            onChange={(e) => updateConfig("memory_match_interval_min", e.target.value)}
                        />
                        <span className="unit">min</span>
                    </div>
                )}
            </div>

            <div className="card">
                <div
                    className="card-header"
                    onClick={() => setOpen(!open)}
                    style={{ cursor: "pointer", userSelect: "none" }}
                    title="Click to toggle"
                >
                    <div className="card-icon">🎁</div>
                    <div style={{ flexGrow: 1 }}>
                        <h3>Skip Rewards</h3>
                        <p>Choose rewards not worth spending a chance on</p>
                    </div>
                    <div style={{ fontSize: "1.2rem", color: "var(--text-secondary)", transform: open ? "rotate(180deg)" : "rotate(0deg)", transition: "transform 0.2s" }}>
                        ▼
                    </div>
                </div>

                {open && (
                    <div style={{ padding: "10px 0" }}>
                        <div className="item-table">
                            {rewards.map((name) => (
                                <div key={name} className={`item-table-row ${isSkipped(name) ? "item-row-active" : ""}`}>
                                    <label className="item-col-name item-checkbox-label">
                                        <input
                                            type="checkbox"
                                            checked={isSkipped(name)}
                                            onChange={() => toggleSkip(name)}
                                            className="item-checkbox"
                                            style={{ accentColor: "#7c5bf5" }}
                                        />
                                        <span>{name.replace(".png", "")}</span>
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