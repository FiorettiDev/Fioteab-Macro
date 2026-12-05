import { useEffect, useState } from "react";
import "../App.css";

type OcrDriveResult = {
    drive: string;
    biome: string;
    color: string;
    click: [number, number] | null;
    found: boolean;
};

type OcrDebugData = {
    mode?: "single" | "all";
    image: string;
    region: [number, number, number, number];
    screen: [number, number];
    click?: [number, number] | null;
    found?: boolean;
    drive?: string;
    biome?: string;
    drives?: OcrDriveResult[];
};

export default function OcrDebugWindow() {
    const [data, setData] = useState<OcrDebugData | null>(null);
    const [error, setError] = useState<string | null>(null);

    useEffect(() => {
        let cancelled = false;
        let attempts = 0;
        let timer: number | undefined;

        const finishError = (msg: string) => {
            if (!cancelled) setError(msg);
        };

        const fetchData = async () => {
            if (cancelled) return;
            const api = window.pywebview?.api;
            if (!api || typeof api.get_ocr_debug_data !== "function") {
                if (attempts++ < 50) {
                    timer = window.setTimeout(fetchData, 100);
                    return;
                }
                finishError("pywebview API not ready. Reopen the debug window from the Debug Testing tab.");
                return;
            }
            try {
                const res = await api.get_ocr_debug_data();
                if (cancelled) return;
                if (res && res.image) {
                    setData(res as OcrDebugData);
                    return;
                }
                if (attempts++ < 20) {
                    timer = window.setTimeout(fetchData, 100);
                    return;
                }
                finishError("No debug data available. Run the test from the Debug Testing tab first.");
            } catch (e) {
                finishError(String(e));
            }
        };

        void fetchData();
        return () => {
            cancelled = true;
            if (timer !== undefined) window.clearTimeout(timer);
        };
    }, []);

    if (error) {
        return (
            <div style={{ padding: 24, color: "#ef4444", fontFamily: "monospace", fontSize: 13 }}>
                {error}
            </div>
        );
    }

    if (!data) {
        return (
            <div style={{ padding: 24, color: "var(--text-secondary)", fontFamily: "monospace", fontSize: 13 }}>
                Loading screenshot...
            </div>
        );
    }

    const [sw, sh] = data.screen;
    const [rx, ry, rw, rh] = data.region;
    const pct = (value: number, total: number) => `${(value / total) * 100}%`;

    const renderArrow = (x: number, y: number, color: string, label: string, key: string) => (
        <div key={key}>
            <div
                style={{
                    position: "absolute",
                    left: pct(x, sw),
                    top: pct(y, sh),
                    transform: "translate(-50%, -100%)",
                    width: 0,
                    height: 0,
                    borderLeft: "11px solid transparent",
                    borderRight: "11px solid transparent",
                    borderTop: `20px solid ${color}`,
                    pointerEvents: "none",
                    filter: "drop-shadow(0 0 3px rgba(0,0,0,0.95))",
                }}
            />
            <div
                style={{
                    position: "absolute",
                    left: pct(x, sw),
                    top: pct(y, sh),
                    transform: "translate(-50%, calc(-100% - 22px))",
                    background: "rgba(0,0,0,0.75)",
                    color,
                    padding: "1px 6px",
                    borderRadius: 4,
                    fontFamily: "monospace",
                    fontSize: 11,
                    fontWeight: 700,
                    whiteSpace: "nowrap",
                    pointerEvents: "none",
                }}
            >
                {label}
            </div>
        </div>
    );

    const notFound = (data.drives || []).filter((d) => !d.found);

    return (
        <div style={{ width: "100vw", height: "100vh", overflow: "auto", background: "#000", position: "relative" }}>
            <div style={{ position: "relative", width: "100%" }}>
                <img src={data.image} alt="screen" style={{ width: "100%", display: "block" }} />
                <div
                    style={{
                        position: "absolute",
                        left: pct(rx, sw),
                        top: pct(ry, sh),
                        width: pct(rw, sw),
                        height: pct(rh, sh),
                        border: "2px solid #00ff88",
                        boxSizing: "border-box",
                        pointerEvents: "none",
                    }}
                />

                {data.mode === "all" ? (
                    (data.drives || []).map((d) =>
                        d.found && d.click
                            ? renderArrow(d.click[0], d.click[1], d.color, d.biome, d.drive)
                            : null
                    )
                ) : (
                    <>
                        {data.found && data.click
                            ? renderArrow(data.click[0], data.click[1], "#ff2d2d", data.biome || "", "single")
                            : null}
                        {!data.found && (
                            <div
                                style={{
                                    position: "absolute",
                                    top: 12,
                                    left: "50%",
                                    transform: "translateX(-50%)",
                                    background: "rgba(200,30,30,0.92)",
                                    color: "#fff",
                                    padding: "8px 16px",
                                    borderRadius: 6,
                                    fontFamily: "monospace",
                                    fontSize: 14,
                                    fontWeight: 700,
                                }}
                            >
                                NOT FOUND — would click Close
                            </div>
                        )}
                    </>
                )}
            </div>

            {data.mode === "all" && notFound.length > 0 && (
                <div
                    style={{
                        position: "fixed",
                        bottom: 8,
                        right: 8,
                        maxWidth: "46%",
                        background: "rgba(0,0,0,0.78)",
                        color: "#fff",
                        padding: "6px 10px",
                        borderRadius: 6,
                        fontFamily: "monospace",
                        fontSize: 12,
                    }}
                >
                    <div style={{ fontWeight: 700, marginBottom: 4 }}>Not found:</div>
                    {notFound.map((d) => (
                        <div key={d.drive} style={{ color: d.color }}>
                            {d.biome} ({d.drive})
                        </div>
                    ))}
                </div>
            )}

            <div
                style={{
                    position: "fixed",
                    bottom: 8,
                    left: 8,
                    background: "rgba(0,0,0,0.7)",
                    color: "#fff",
                    padding: "4px 8px",
                    borderRadius: 4,
                    fontFamily: "monospace",
                    fontSize: 12,
                }}
            >
                {data.mode === "all"
                    ? `Test All · ${(data.drives || []).filter((d) => d.found).length}/${(data.drives || []).length} found`
                    : `Drive: ${data.drive} · Click: ${data.click ? `(${data.click[0]}, ${data.click[1]})` : "none"}`}
            </div>
        </div>
    );
}