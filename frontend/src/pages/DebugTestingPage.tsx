import { useConfig } from "../contexts/ConfigContext";
import ToggleSwitch from "../components/ToggleSwitch";
import { useEffect, useState } from "react";

export default function DebugTestingPage() {
    const { config, error } = useConfig();
    const [logs, setLogs] = useState<string[]>([]);
    const [path, setPath] = useState("fishing");
    const [vip, setVip] = useState(false);
    const [testing, setTesting] = useState(false);
    const [repeat, setRepeat] = useState(1);
    const [ocrResult, setOcrResult] = useState<any>(null);
    const [ocrLoading, setOcrLoading] = useState(false);
    const [failsafeExpected, setFailsafeExpected] = useState("");
    const [failsafeResult, setFailsafeResult] = useState<any>(null);
    const [failsafeLoading, setFailsafeLoading] = useState(false);
    const [moduleVip, setModuleVip] = useState(false);
    const [mmEnable, setMmEnable] = useState(false);
    const [mmInterval, setMmInterval] = useState("720");
    const [mmSkip, setMmSkip] = useState("");
    const [moduleResult, setModuleResult] = useState<any>(null);
    const [moduleLoading, setModuleLoading] = useState(false);

    useEffect(() => {
        let cancelled = false;
        const refresh = async () => {
            try {
                const data = await window.pywebview?.api?.get_debug_log?.();
                if (!cancelled && Array.isArray(data)) setLogs(data);
            } catch (e) {
                /* ignore */
            }
        };
        refresh();
        const id = setInterval(refresh, 1000);
        return () => {
            cancelled = true;
            clearInterval(id);
        };
    }, []);

    useEffect(() => {
        if (config) {
            setMmEnable(config.enable_memory_match || false);
            setMmInterval(config.memory_match_interval_min || "720");
            setMmSkip(Array.isArray(config.memory_skip) ? config.memory_skip.join(", ") : "");
        }
    }, [config]);

    if (error) return <div style={{ padding: "20px", color: "red" }}>Error: {error}</div>;

    const testPath = async () => {
        setTesting(true);
        try {
            const n = Math.max(1, repeat || 1);
            for (let i = 0; i < n; i++) {
                await window.pywebview?.api?.test_path?.(path, !vip);
            }
        } catch (e) {
            console.error(e);
        } finally {
            setTesting(false);
        }
    };

    const testOcr = async () => {
        setOcrLoading(true);
        try {
            const res = await window.pywebview?.api?.test_quest_ocr?.();
            setOcrResult(res || null);
        } catch (e) {
            console.error(e);
            setOcrResult({ success: false, error: String(e) });
        } finally {
            setOcrLoading(false);
        }
    };

    const testFailsafe = async () => {
        setFailsafeLoading(true);
        try {
            const res = await window.pywebview?.api?.test_ocr_failsafe?.(failsafeExpected);
            setFailsafeResult(res || null);
        } catch (e) {
            console.error(e);
            setFailsafeResult({ success: false, error: String(e) });
        } finally {
            setFailsafeLoading(false);
        }
    };

    const testMemoryMatch = async () => {
        setModuleLoading(true);
        try {
            const skip = mmSkip.split(",").map((s) => s.trim()).filter(Boolean);
            const res = await window.pywebview?.api?.test_module?.("memory_match", {
                enable_memory_match: mmEnable,
                memory_match_interval_min: mmInterval,
                memory_skip: skip,
            }, moduleVip);
            setModuleResult(res || null);
        } catch (e) {
            setModuleResult({ success: false, error: String(e) });
        } finally {
            setModuleLoading(false);
        }
    };

    return (
        <>
            <div className="page-header">
                <h2>Debug Testing</h2>
                <p>Temporary testing features and debug log</p>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🧭</div>
                    <div>
                        <h3>Path Testing</h3>
                        <p>Test a movement path in Roblox</p>
                    </div>
                </div>

                <div className="duration-input" style={{ marginBottom: "10px" }}>
                    <label className="form-label">Path:</label>
                    <select
                        className="form-input"
                        value={path}
                        onChange={(e) => setPath(e.target.value)}
                    >
                        <option value="fishing">Fishing Walk</option>
                        <option value="sell">Sell Fish Walk</option>
                        <option value="questboard">Quest Board Walk</option>
                        <option value="memory">Memory Match Walk</option>
                        <option value="egg">Egg Route</option>
                        <option value="obby">Obby Path</option>
                        <option value="eden">Eden Path</option>
                    </select>
                </div>

                <ToggleSwitch
                    label="VIP Pathing"
                    description="On = VIP, Off = NON-VIP (1.22x walk speed)"
                    checked={vip}
                    onChange={(val) => setVip(val)}
                />

                <div className="duration-input" style={{ marginBottom: "10px" }}>
                    <label className="form-label">Repeats:</label>
                    <input
                        className="form-input"
                        type="number"
                        min={1}
                        value={repeat}
                        onChange={(e) => setRepeat(parseInt(e.target.value, 10) || 1)}
                    />
                </div>

                <button className="btn btn-secondary" disabled={testing} onClick={testPath}>
                    {testing ? "Testing..." : "Test Path"}
                </button>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🔤</div>
                    <div>
                        <h3>Quest Board OCR</h3>
                        <p>Read the quest board OCR region</p>
                    </div>
                </div>
                <button className="btn btn-secondary" disabled={ocrLoading} onClick={testOcr}>
                    {ocrLoading ? "Reading..." : "Test OCR"}
                </button>
                {ocrResult && (
                    <div style={{ marginTop: "10px", fontFamily: "monospace", fontSize: "12px", whiteSpace: "pre-wrap" }}>
                        {ocrResult.success ? (
                            <>
                                <div>Decision: <strong>{ocrResult.decision}</strong></div>
                                <div>Raw OCR: {ocrResult.raw || "(empty)"}</div>
                                <div>Fuzzy: {ocrResult.title} (score {ocrResult.score})</div>
                            </>
                        ) : (
                            <div style={{ color: "red" }}>Error: {ocrResult.error}</div>
                        )}
                    </div>
                )}
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🛡️</div>
                    <div>
                        <h3>OCR Failsafe</h3>
                        <p>Test automated actions OCR failsafe</p>
                    </div>
                </div>
                <div className="duration-input" style={{ marginBottom: "10px" }}>
                    <label className="form-label">Expected item:</label>
                    <input
                        className="form-input"
                        value={failsafeExpected}
                        onChange={(e) => setFailsafeExpected(e.target.value)}
                    />
                </div>
                <button className="btn btn-secondary" disabled={failsafeLoading} onClick={testFailsafe}>
                    {failsafeLoading ? "Reading..." : "Test OCR Failsafe"}
                </button>
                {failsafeResult && (
                    <div style={{ marginTop: "10px", fontFamily: "monospace", fontSize: "12px", whiteSpace: "pre-wrap" }}>
                        {failsafeResult.success ? (
                            <>
                                <div>Raw OCR: {failsafeResult.raw || "(empty)"}</div>
                                <div>Result: <strong>{failsafeResult.result}</strong></div>
                            </>
                        ) : (
                            <div style={{ color: "red" }}>Error: {failsafeResult.error}</div>
                        )}
                    </div>
                )}
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">🧩</div>
                    <div>
                        <h3>Module Testing</h3>
                        <p>Run a full module (walk + function) with overridden settings</p>
                    </div>
                </div>

                <ToggleSwitch
                    label="VIP Pathing"
                    description="Applies to all module tests (Off = NON-VIP, 1.22x walk speed)"
                    checked={moduleVip}
                    onChange={(val) => setModuleVip(val)}
                />

                <div style={{ marginTop: "12px", paddingTop: "12px", borderTop: "1px solid var(--border, #333)" }}>
                    <h4 style={{ margin: "0 0 8px 0" }}>Auto Memory Match</h4>
                    <ToggleSwitch
                        label="Enable"
                        description="enable_memory_match"
                        checked={mmEnable}
                        onChange={(val) => setMmEnable(val)}
                    />
                    <div className="duration-input" style={{ marginBottom: "10px" }}>
                        <label className="form-label">Interval (min):</label>
                        <input
                            className="form-input"
                            value={mmInterval}
                            onChange={(e) => setMmInterval(e.target.value)}
                        />
                    </div>
                    <div className="duration-input" style={{ marginBottom: "10px" }}>
                        <label className="form-label">Skip rewards (comma-separated):</label>
                        <input
                            className="form-input"
                            value={mmSkip}
                            onChange={(e) => setMmSkip(e.target.value)}
                        />
                    </div>
                    <button className="btn btn-secondary" disabled={moduleLoading} onClick={testMemoryMatch}>
                        {moduleLoading ? "Testing..." : "Test Auto Memory Match"}
                    </button>
                    {moduleResult && (
                        <div style={{ marginTop: "10px", fontFamily: "monospace", fontSize: "12px", whiteSpace: "pre-wrap" }}>
                            {moduleResult.success ? (
                                <div>Result: {JSON.stringify(moduleResult.result)}</div>
                            ) : (
                                <div style={{ color: "red" }}>Error: {moduleResult.error}</div>
                            )}
                        </div>
                    )}
                </div>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="card-icon">📝</div>
                    <div>
                        <h3>Debug Log</h3>
                        <p>Live macro log (newest first)</p>
                    </div>
                </div>
                <div
                    style={{
                        maxHeight: "400px",
                        overflowY: "auto",
                        background: "rgba(0,0,0,0.25)",
                        borderRadius: "6px",
                        padding: "10px",
                        fontFamily: "monospace",
                        fontSize: "12px",
                        whiteSpace: "pre-wrap",
                    }}
                >
                    {logs.length === 0 ? "No logs yet." : logs.slice().reverse().join("\n")}
                </div>
            </div>
        </>
    );
}