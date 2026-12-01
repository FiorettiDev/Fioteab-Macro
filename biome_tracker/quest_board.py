"""Auto Quest Board data loading and matching helpers."""

import json
import re
import difflib
from typing import Any, Callable

QUESTBOARD_URL = (
    "https://raw.githubusercontent.com/FiorettiDev/Fioteab-Macro/"
    "refs/heads/main/assets/questboard.json"
)

DECLINE_TITLES = [
    "Player Hunt #1",
    "Player Hunt #2",
    "Player Hunt #3",
    "Resonance of Wind",
    "Resonance of Frost",
    "Resonance of Sea",
    "Delivery I",
    "River Angler",
    "A symbol of luck #1",
    "A symbol of luck #2",
    "Resonance of Sand",
    "Resonance of Flame",
    "Resonance of Star",
    "Delivery II",
    "Minnow Rookie",
    "Resonance of Corruption",
    "Resonance of Darkness",
    "Delivery III",
    "Deep-Sea Hunter",
    "Delivery IV",
    "Delivery V",
    "Legendary Fisher",
]


def decline_board() -> dict[str, dict[str, str]]:
    return {title: {"quest_title": title} for title in DECLINE_TITLES}


DEFAULT_QUEST_TITLES = [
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
]


def default_enabled_map() -> dict[str, bool]:
    return {title: True for title in DEFAULT_QUEST_TITLES}


def _default_fetch(url: str) -> str:
    import requests

    response = requests.get(url, timeout=8)
    response.raise_for_status()
    return response.text


def load_questboard(fetch_fn: Callable[[str], str] | None = None) -> dict[str, Any]:
    fetch = fetch_fn or _default_fetch
    try:
        data = json.loads(fetch(QUESTBOARD_URL))
        if isinstance(data, dict):
            return data
    except Exception:
        pass
    return {}


def normalize_label(text: str) -> str:
    text = str(text or "").lower().replace("'", "").replace("\u2022", "")
    text = text.replace("1", "i")
    return re.sub(r"[^a-z0-9]+", " ", text).strip()


def match_quest_scored(ocr_text: str, questboard: dict[str, Any], threshold: float = 0.5) -> tuple[str | None, float]:
    if not ocr_text or not questboard:
        return None, 0.0
    norm = normalize_label(ocr_text)
    if not norm:
        return None, 0.0
    norm_sorted = " ".join(sorted(norm.split()))
    best_key = None
    best_score = 0.0
    for key, info in questboard.items():
        title = str((info or {}).get("quest_title") or key)
        cand = normalize_label(title)
        if not cand:
            continue
        cand_sorted = " ".join(sorted(cand.split()))
        if cand == norm or norm in cand or cand in norm or cand_sorted == norm_sorted:
            return key, 1.0
        ratio = difflib.SequenceMatcher(None, norm, cand).ratio()
        a, b = set(norm.split()), set(cand.split())
        overlap = (len(a & b) / float(len(a | b))) if (a and b) else 0.0
        score = max(ratio, overlap)
        nt, ct = norm.split(), cand.split()
        if nt and ct:
            short, long = (nt, ct) if len(nt) <= len(ct) else (ct, nt)
            token_score = sum(
                max((difflib.SequenceMatcher(None, s, l).ratio() for l in long), default=0.0)
                for s in short
            ) / len(short)
            score = max(score, token_score)
        if score > best_score:
            best_score, best_key = score, key
    if best_key is not None and best_score >= threshold:
        return best_key, best_score
    return None, best_score


def match_quest(ocr_text: str, questboard: dict[str, Any], threshold: float = 0.5) -> str | None:
    key, _ = match_quest_scored(ocr_text, questboard, threshold)
    return key