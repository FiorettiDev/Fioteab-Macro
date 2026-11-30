import { useConfig } from "../contexts/ConfigContext";
import { useEffect, useState } from "react";

export default function DebugTestingPage() {
    const { error } = useConfig();
    const [logs, setLogs] = useState<string[]>([]);
    const [sending, setSending] = useState(false);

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

    if (error) return <div style={{ padding: "20px", color: "red" }}>Error: {error}</div>;

    const testWebhook = async () => {
        setSending(true);
        try {
            await window.pywebview?.api?.test_quest_board_webhook?.();
        } catch (e) {
            console.error(e);
        } finally {
            setSending(false);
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
                    <div className="card-icon">🐛</div>
                    <div>
                        <h3>Testing Tools</h3>
                        <p>Run temporary tests</p>
                    </div>
                </div>
                <button className="btn btn-secondary" disabled={sending} onClick={testWebhook}>
                    {sending ? "Sending..." : "Test Webhook"}
                </button>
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