"""Auto Memory Match (ported from MMacro, using Fioteab helpers)."""

import difflib
import os
import re
import sys
import time
from datetime import datetime, timedelta
from time import strftime

import cv2
import numpy as np
from PIL import Image
import autoit
import pyautogui
import win32gui

from .fishing import (
    NON_VIP_WALK_SPEED_MULTIPLIER,
    _autoit_key_tap,
    _run_recorded_events,
)

OPEN_S = 4.0
START_WAIT_S = 2.0
START_S = 10.0
STILL_S = 1.0
FLIP_S = 3.0
SETTLE_S = 2.5
SHOWN_S = 0.6
FADE_S = 0.65
READ_S = 1.0
BLANK_S = 4.0
TURN_S = 8.0
END_S = 10.0
GAME_S = 300.0
TRIES = 3
FLIPS = 5
STEP = 0.15
CARDS = 20
CHANCES = 10
LIMIT = 1.0
SIZE = 64
INK = 40
BACK = 0.03
SAME = 0.015
HELD = 0.01
PICTURE = 0.1
TINT = 10
GREEN = 50
LABEL = 0.79
WAIT = re.compile(r'(\d+)\s*([hms])')
UNIT = {'h': 3600, 'm': 60, 's': 1}

MEMORY_EVENTS: list[dict[str, object]] = [
    {"type": "key_down", "key": "w", "t": 0.0},
    {"type": "key_down", "key": "a", "t": 0.8},
    {"type": "key_up", "key": "a", "t": 9.0},
    {"type": "key_up", "key": "w", "t": 9.0},
    {"type": "key_down", "key": "s", "t": 9.2},
    {"type": "key_up", "key": "s", "t": 9.35},
    {"type": "key_down", "key": "d", "t": 9.45},
    {"type": "key_up", "key": "d", "t": 12.0},
    {"type": "key_down", "key": "w", "t": 12.1},
    {"type": "key_up", "key": "w", "t": 12.9},
]


def _fit(w, h, ratio):
    return min(w, h * ratio), min(h, w / ratio)


def _mid(box):
    return (box[0] + box[2]) // 2, (box[1] + box[3]) // 2


def _wait_left(text):
    text = re.sub(r'(?<=\d)o|o(?=\d)', '0', text.lower())
    return sum(int(n) * UNIT[u] for n, u in WAIT.findall(text)) or None


def _like(text, words):
    return difflib.SequenceMatcher(None, text, words).ratio() >= 0.7


def _small(img):
    img = cv2.resize(np.ascontiguousarray(img), (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    return cv2.GaussianBlur(img, (5, 5), 0)


def _moved(a, b):
    d = cv2.absdiff(a, b)
    return np.count_nonzero(np.maximum(np.maximum(d[..., 0], d[..., 1]), d[..., 2]) > INK) / (d.shape[0] * d.shape[1])


def _off(a, b):
    h, w = a.shape[:2]
    return min(_moved(a[max(0, y):h + min(0, y), max(0, x):w + min(0, x)],
                      b[max(0, -y):h + min(0, -y), max(0, -x):w + min(0, -x)]) for y in (-1, 0, 1) for x in (-1, 0, 1))


def _near(a, b, limit):
    rough = _moved(a, b)
    return rough < limit or (rough < 5 * limit and _off(a, b) < limit)


def _same(a, b):
    if cv2.absdiff(a[4::8, 4::8], b[4::8, 4::8]).mean() > 20:
        return False
    cut = int(SIZE * LABEL)
    return _off(a[:cut], b[:cut]) < SAME and _off(a[cut:], b[cut:]) < SAME


def _same_picture(a, b):
    top, cut = SIZE // 10, int(SIZE * LABEL)
    a, b = a[top:cut], b[top:cut]
    return cv2.absdiff(a[4::8, 4::8], b[4::8, 4::8]).mean() <= 40 and _off(a, b) < PICTURE


def _tint(raw):
    s = cv2.resize(np.ascontiguousarray(raw), (50, 50), interpolation=cv2.INTER_AREA)
    px = s[21:31, 19:31].reshape(-1, 3).astype(float)
    mid = np.median(px, axis=0)
    if (np.abs(px - mid).max(1) > 30).mean() < 0.1:
        return mid
    bright = px.sum(1)
    return np.stack([mid, px[bright >= np.percentile(bright, 75)].mean(axis=0)])


def _same_tint(a, b, most=TINT):
    if a is None or b is None:
        return True
    rows = 2 if a.ndim == b.ndim == 2 else 1
    return float(np.abs(a.reshape(-1, 3)[:rows] - b.reshape(-1, 3)[:rows]).max(axis=-1).min()) <= most


def _blank(look):
    top, cut = SIZE // 10, int(SIZE * LABEL)
    pic = look[top:cut].astype(int)
    return (np.abs(pic - np.median(pic.reshape(-1, 3), axis=0)).max(axis=2) > INK).mean() < 0.01


def _green(look):
    k = SIZE // 10
    c = np.concatenate([look[:k, :k], look[:k, -k:]]).reshape(-1, 3).mean(axis=0)
    return c[1] - max(c[0], c[2]) > GREEN


def _red(img):
    r, g, b = (img[..., k].astype(int) for k in range(3))
    return float(((r > 180) & (g < 120) & (b < 120)).mean()) > 0.02


class MemoryMatchMixin:
    def _mm_items_dir(self):
        here = os.path.dirname(os.path.abspath(__file__))
        return os.path.join(os.path.dirname(here), "lib", "memory_items")

    def _mm_client_box(self, box):
        try:
            hwnds = self._find_roblox_hwnds()
        except Exception:
            hwnds = []
        if not hwnds:
            return (0, 0, 0, 0)
        try:
            l, t, r, b = win32gui.GetClientRect(hwnds[0])
            sx, sy = win32gui.ClientToScreen(hwnds[0], (0, 0))
            l += sx
            t += sy
            r += sx
            b += sy
        except Exception:
            return (0, 0, 0, 0)
        fx0, fy0, fx1, fy1 = box
        return (
            round(l + (r - l) * fx0),
            round(t + (b - t) * fy0),
            round(l + (r - l) * fx1),
            round(t + (b - t) * fx1),
        )

    def _mm_grab(self, box):
        l, t, r, b = box
        return np.asarray(pyautogui.screenshot(region=(int(l), int(t), max(1, int(r - l)), max(1, int(b - t)))))

    def _mm_click(self, x, y, park=False):
        try:
            autoit.mouse_click("left", int(x), int(y), 1, speed=3)
        except Exception:
            try:
                self.Global_MouseClick(int(x), int(y))
            except Exception:
                pass

    def _mm_paced(self, s):
        time.sleep(max(0.0, float(s)))

    def _mm_tap(self, key):
        _autoit_key_tap(key)

    def _mm_text(self, region):
        try:
            l, t, r, b = region
            image = pyautogui.screenshot(region=(int(l), int(t), max(1, int(r - l)), max(1, int(b - t)))).convert("RGB")
            image = image.resize((image.width * 3, image.height * 3), Image.Resampling.BICUBIC)
            texts = self._recognize_ocr_images([image], use_cls=False)
            return str(texts[0] if texts else "")
        except Exception:
            return ""

    def _mm_ocr(self, img):
        try:
            return [t for t in self._recognize_ocr_images([Image.fromarray(img)], use_cls=False) if t]
        except Exception:
            return []

    def _mm_rewards(self):
        try:
            return sorted(n for n in os.listdir(self._mm_items_dir()) if n.endswith(".png"))
        except OSError:
            return []

    def _mm_path_of(self, name):
        return os.path.join(self._mm_items_dir(), name)

    def _mm_look_of(self, name):
        cache = getattr(self, "_mm_looks", None)
        if cache is None:
            cache = {}
            self._mm_looks = cache
        if name not in cache:
            try:
                raw = np.asarray(Image.open(self._mm_path_of(name)).convert("RGB"))
                cache[name] = (_small(raw), _tint(raw))
            except (OSError, ValueError):
                cache[name] = None
        return cache[name]

    def _mm_keep(self, name, rgb):
        try:
            misses = os.path.join(self._mm_app_dir(), "memory mismatches")
            os.makedirs(misses, exist_ok=True)
            cv2.imwrite(os.path.join(misses, strftime("%Y%m%d_%H%M%S_") + name), cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR))
            for old in sorted(os.listdir(misses))[:-30]:
                os.remove(os.path.join(misses, old))
        except (OSError, cv2.error):
            pass

    def _mm_app_dir(self):
        try:
            from .config import get_base_path
            return str(get_base_path())
        except Exception:
            return os.getcwd()

    def mm_layout(self):
        l, t, r, b = self._mm_client_box((0.0, 0.0, 1.0, 1.0))
        W, H = r - l, b - t
        o = {}
        mw, mh = _fit(0.5 * W, 0.5 * H, 1.4)
        mx, my = l + (W - mw) / 2, t + (H - mh) / 2
        gx, gy, gw, gh = mx + 0.245 * mw, my + 0.09 * mh, 0.75 * mw, 0.9 * mh
        cw, ch = 0.199 * gw, 0.25 * gh
        w, h = round(0.76 * cw), round(0.76 * ch)
        o['cards'] = [(x, y, x + w, y + h) for x, y in ((round(gx + (c + 0.12) * cw), round(gy + (k + 0.12) * ch))
                                                         for c in range(5) for k in range(4))]
        o['close'] = tuple(round(v) for v in (mx + 0.35 * mw, my + 1.02 * mh, mx + 0.65 * mw, my + 1.09 * mh))
        ww, wh = _fit(0.3 * W, 0.3 * H, 3.0)
        wx, wy = l + (W - ww) / 2, t + (H - wh) / 2
        o['start'] = tuple(round(v) for v in (wx + 0.02 * ww, wy + 0.8 * wh, wx + 0.98 * ww, wy + 0.95 * wh))
        o['shut'] = (round(wx + 0.994 * ww - 0.06 * wh), round(wy + 0.06 * wh))
        return o

    def mm_screen(self):
        text = self._mm_text(self.mm_layout()['start'])
        s = self._normalize_ocr_label(text).replace(" ", "")
        if _like(s, 'startmemorymatch'):
            return 'ready'
        if _like(s[:14], 'availableafter') and _like(s[-5:], 'ready'):
            return 'ready'
        if _like(s[:14], 'availableafter') or s.endswith('left'):
            return _wait_left(text) or 'wait'
        return None

    def mm_amount(self, raw):
        h = raw.shape[0]
        for tall, top in ((40, 0.74), (72, 0.76)):
            s = np.pad(np.ascontiguousarray(raw[int(top * h):]), ((8, 8), (8, 8), (0, 0)))
            k = tall / s.shape[0]
            img = np.asarray(Image.fromarray(s).resize((max(1, int(s.shape[1] * k)), tall), Image.LANCZOS))
            try:
                text = ' '.join(self._mm_ocr(img))
            except Exception:
                return None
            m = re.search(r'\d[\d,]*', text.translate(str.maketrans('oOlI', '0011')))
            if m:
                return int(m.group().replace(',', ''))
        return None

    def mm_kind(self, look):
        top, cut = SIZE // 10, int(SIZE * LABEL)
        best, score = None, PICTURE
        for n in self._mm_rewards():
            k = self._mm_look_of(n)
            if k is not None:
                d = _off(look[top:cut], k[0][top:cut])
                if d < score:
                    best, score = n, d
        return best

    def mm_apart(self, a, b):
        ka, kb = self.mm_kind(a[0]), self.mm_kind(b[0])
        if ka is None or kb is None or ka == kb:
            return False
        top, cut = SIZE // 10, int(SIZE * LABEL)
        return _off(self._mm_look_of(ka)[0][top:cut], self._mm_look_of(kb)[0][top:cut]) > PICTURE / 2

    def mm_same_item(self, a, b):
        return _same_picture(a[0], b[0]) and _same_tint(a[1], b[1])

    def mm_name(self, look, tint):
        hits = [n for n in self._mm_rewards() if self._mm_look_of(n) is not None and self.mm_same_item(self._mm_look_of(n), (look, tint))]
        return hits[0] if len(hits) == 1 else None

    def mm_face_of(self, raw, face):
        look = _small(raw)
        if _green(look) or not _same_picture(look, face):
            return None
        if (look.min(axis=2) > 230).mean() > 0.5:
            return None
        return look, _tint(raw)

    def mm_shut_board(self):
        box = self.mm_layout()['close']
        img = self._mm_grab(box)
        if img is None or img.size == 0 or not _red(img):
            return False
        if 'close' not in ' '.join(self._mm_ocr(img)).lower():
            return False
        for _ in range(3):
            self._mm_click(*_mid(box))
            self._mm_paced(0.5)
            if not _red(self._mm_grab(box)):
                break
        return True

    class Board:
        def __init__(self, ctx, halt, say, skip=()):
            self.ctx, self.halt, self.say = ctx, halt, say
            self.skip = [ctx._mm_look_of(n) for n in skip if ctx._mm_look_of(n) is not None]
            o = ctx.mm_layout()
            self.boxes, self.close = o['cards'], o['close']
            self.back = None
            self.faces = {}
            self.done = set()
            self.apart = set()
            self.dead = set()
            self.memo = {}
            self.retried = False
            self.turns = 0
            self.tints = {}
            self.amounts = {}
            self.names = {}
            self.raws = {}
            self.missed = False

        def look(self, i):
            return _small(self.ctx._mm_grab(self.boxes[i]))

        def down(self, look):
            return _near(look, self.back, BACK)

        def wait(self, s=STEP):
            self.ctx._mm_paced(s)
            return not self.halt()

        def ready(self):
            end = time.monotonic() + START_S * LIMIT
            since, last = None, None
            while time.monotonic() < end and self.wait(0.5):
                looks = [self.look(i) for i in range(CARDS)]
                back = np.median(np.array(looks), axis=0).astype(np.uint8)
                if all(_near(x, back, BACK) for x in looks) and last is not None and _moved(back, last) < HELD:
                    since = since or time.monotonic()
                    if time.monotonic() - since >= STILL_S:
                        self.back = back
                        return back
                else:
                    since = None
                last = back
            return None

        def over(self):
            return not any(self.down(self.look(i)) for i in range(CARDS))

        def flip(self, i):
            for go in range(FLIPS):
                x, y = _mid(self.boxes[i])
                self.ctx._mm_click(x, y)
                end = time.monotonic() + FLIP_S * LIMIT
                while self.down(self.look(i)):
                    if time.monotonic() > end or not self.wait():
                        break
                else:
                    opened = time.monotonic()
                    face = self.settle(i)
                    if face is not None and not self.down(face):
                        final = self.read(i, face, opened)
                        face = face if final is None else final
                    return face
                if self.halt():
                    return None
                self.say('WARN card_no_turn card=%d attempt=%d/%d' % (i + 1, go + 1, FLIPS))
            return None

        def read(self, i, face, opened=None):
            while opened is not None and time.monotonic() < opened + FADE_S:
                if not self.wait(0.05):
                    return None
            start, last = time.monotonic(), None
            while True:
                raw = self.ctx._mm_grab(self.boxes[i])
                now = _small(raw)
                if self.down(now):
                    return None
                item = self.ctx.mm_face_of(raw, face)
                blank = item is not None and _blank(item[0])
                if item is not None and not blank and last is not None and _same_tint(last[1], item[1], TINT / 3):
                    break
                if time.monotonic() > start + (BLANK_S if blank else READ_S) or not self.wait(0.1):
                    return None
                face, last = now, (None if blank else item)
            look, self.tints[i] = item
            self.amounts[i], self.names[i], self.raws[i] = self.ctx.mm_amount(raw), self.ctx.mm_name(look, self.tints[i]), raw
            return look

        def settle(self, i):
            start = time.monotonic()
            prev = self.look(i)
            while time.monotonic() < start + SETTLE_S * LIMIT and self.wait(0.1):
                now = self.look(i)
                if self.down(now):
                    return prev if time.monotonic() - start >= SHOWN_S else None
                if _moved(prev, now) < HELD:
                    return now
                prev = now
            return None

        def verdict(self, a, fa, b, fb):
            end = time.monotonic() + TURN_S * LIMIT
            while time.monotonic() < end and self.wait():
                la, lb = self.look(a), self.look(b)
                if self.down(la) and self.down(lb):
                    return False
                if _green(la) and not _green(fa) or fb is not None and _green(lb) and not _green(fb):
                    return True
            return None

        def same(self, fa, a, fb, b):
            ka, kb = self.names.get(a), self.names.get(b)
            ta, tb = self.tints.get(a), self.tints.get(b)
            if _blank(fa) or _blank(fb):
                return False
            if ka and kb and ka != kb:
                return False
            if self.ctx.mm_apart((fa, ta), (fb, tb)) or not _same_picture(fa, fb):
                return False
            if ta is None or tb is None:
                if not _same_tint(_tint(fa), _tint(fb), 1.5 * TINT):
                    return False
            elif not _same_tint(ta, tb):
                return False
            na, nb = self.amounts.get(a), self.amounts.get(b)
            return na == nb if na is not None and nb is not None else _same(fa, fb)

        def twin(self, face, skip):
            for k, f in self.faces.items():
                if (k != skip and k not in self.done | self.dead and (k, skip) not in self.apart
                        and self.same(f, k, face, skip)):
                    return k
            return None

        def useless(self, face, card):
            return any(self.ctx.mm_same_item((face, self.tints.get(card)), s) for s in self.skip)

        def shown(self, k):
            n = self.amounts.get(k)
            return 'card %d x%s' % (k + 1, '?' if n is None else n)

        def alike(self, i, j):
            if (i, j) not in self.memo:
                self.memo[i, j] = (i, j) not in self.apart and self.same(self.faces[i], i, self.faces[j], j)
            return self.memo[i, j]

        def turn(self):
            known = [k for k in self.faces if k not in self.done | self.dead]
            pairs = [(i, j) for i in known for j in known
                     if i < j and self.alike(i, j) and not self.useless(self.faces[i], i)]
            pair = max(pairs, key=lambda p: (self.names.get(p[0]) is not None and self.names.get(p[0]) == self.names.get(p[1]),
                                             self.amounts.get(p[0]) or self.amounts.get(p[1]) or 0), default=None)
            fresh = [k for k in range(CARDS) if k not in self.faces and k not in self.done | self.dead]
            if pair:
                a, b = pair
                fa = self.flip(a)
                if fa is None:
                    self.dead.add(a)
                    return not self.halt()
                fb = self.flip(b)
            else:
                if not fresh and not known:
                    if not self.dead or self.retried:
                        return False
                    self.dead, self.retried = set(), True
                    return True
                a = fresh[0] if fresh else known[0]
                fa = self.flip(a)
                if fa is None:
                    self.dead.add(a)
                    return not self.halt()
                b = None if self.useless(fa, a) else self.twin(fa, a)
                if b is None:
                    rest = [k for k in fresh if k != a] or [k for k in known if k != a and not self.same(self.faces[k], k, fa, a)]
                    b = rest[0] if rest else self.twin(fa, a)
                    if not rest and b is not None:
                        self.say('pair_skipped_last a="%s" b="%s"' % (self.shown(a), self.shown(b)))
                    if b is None:
                        b = next((k for k in known if k != a), None)
                    if b is None:
                        return False
                fb = self.flip(b)
            self.turns += 1
            matched = self.verdict(a, fa, b, fb)
            if matched is None:
                if self.over():
                    return False
                matched = fa is not None and fb is not None and self.same(fa, a, fb, b)
            if matched:
                self.done |= {a, b}
                self.say('pair_matched n=%d a="%s" b="%s"' % (len(self.done) // 2, self.shown(a), self.shown(b)))
                return True
            for k, f in ((a, fa), (b, fb)):
                if f is not None:
                    self.faces[k] = f
                    self.memo = {p: v for p, v in self.memo.items() if k not in p}
            if fa is not None and fb is not None and self.same(fa, a, fb, b):
                self.apart |= {(a, b), (b, a)}
                self.say('WARN pair_mismatch a="%s" b="%s" known="%s/%s"' % (self.shown(a), self.shown(b),
                                                                            self.names.get(a), self.names.get(b)))
                self.missed = True
                for k in (a, b):
                    if k in self.raws:
                        self.ctx.mm_keep('card%d.png' % (k + 1), self.raws[k])
            return True

        def play(self):
            if self.ready() is None:
                return None
            end = time.monotonic() + GAME_S * LIMIT
            for _ in range(4 * CARDS):
                if (len(self.done) == CARDS or self.halt() or time.monotonic() > end or self.turns >= CHANCES
                        or not self.turn()):
                    break
            return len(self.done) // 2

        def finish(self):
            end, shot = time.monotonic() + END_S * LIMIT, False
            while time.monotonic() < end and self.wait():
                if not _red(self.ctx._mm_grab(self.close)):
                    continue
                if not shot:
                    if not self.over() and time.monotonic() < end - 1:
                        continue
                    self.ctx._mm_paced(SHOWN_S)
                    ok, png = cv2.imencode('.png', cv2.cvtColor(self.ctx._mm_grab(self.ctx._mm_client_box((0.0, 0.0, 1.0, 1.0))), cv2.COLOR_RGB2BGR))
                    self.ctx._mm_last_shot = (png.tobytes() if ok else None)
                    shot = True
                    if self.missed:
                        self.ctx.mm_keep('board.png', self.ctx._mm_grab(self.ctx._mm_client_box((0.0, 0.0, 1.0, 1.0))))
                x, y = _mid(self.close)
                self.ctx._mm_click(x, y)
                self.ctx._mm_paced(0.5)
                if not _red(self.ctx._mm_grab(self.close)):
                    return True
            return False

    def mm_play(self, halt, say=print, skip=()):
        got = None
        for _ in range(TRIES):
            self._mm_tap('e')
            got = self._mm_until(self.mm_screen, OPEN_S, halt)
            if got or halt():
                break
        if halt():
            return None, 'stopped'
        if not got:
            return None, 'the Memory Match window did not open'
        o = self.mm_layout()
        if got != 'ready':
            self._mm_click(*o['shut'])
            return 'wait', (got if isinstance(got, int) else None)
        self._mm_last_shot = None
        board = self.Board(self, halt, say, skip)
        for _ in range(TRIES):
            self._mm_paced(START_WAIT_S)
            self._mm_click(*_mid(o['start']))
            pairs = board.play()
            recognized = [n for n in board.names.values() if n]
            failed = sum(1 for k in board.faces if board.names.get(k) is None)
            obtained = [board.names.get(k) for k in board.done if board.names.get(k)]
            self._mm_last_stats = {
                "recognized": {"count": len(recognized), "names": recognized},
                "failed": {"count": failed},
                "obtained": {"count": len(obtained), "names": obtained},
            }
            if halt():
                return None, 'stopped'
            if pairs is not None:
                if not board.finish():
                    say('WARN close_missing')
                return 'played', pairs
            if self.mm_screen() != 'ready':
                break
        self._mm_click(*o['shut'])
        return None, 'Start did not bring up the cards'

    def _mm_until(self, fn, seconds, halt):
        end = time.monotonic() + seconds
        while time.monotonic() < end:
            if halt():
                return None
            got = fn()
            if got:
                return got
            time.sleep(0.1)
        return None

    def _mm_walk_to_stand(self, allow_fishing=False, sleep_fn=None, should_continue=None, can_run=None):
        non_vip = bool(self.config.get("non_vip_movement_path", False))
        walk_mult = NON_VIP_WALK_SPEED_MULTIPLIER if non_vip else 1.0
        try:
            playback = float(self.config.get("fishing_playback_multiplier", 1.0))
        except Exception:
            playback = 1.0
        mult = walk_mult * playback

        def _sleep(seconds, poll=0.01):
            if sleep_fn is not None:
                sleep_fn(seconds)
                return True
            return self._sleep_with_cancel(seconds, poll, allow_fishing=allow_fishing)

        sc = should_continue or (lambda: self.detection_running and not self._detection_stop_event.is_set())
        cr = can_run or (lambda: True)
        return _run_recorded_events(
            events=MEMORY_EVENTS,
            sleep_interruptible=_sleep,
            should_continue=sc,
            can_run=cr,
            speed_multiplier=mult,
        )

    def _run_memory_match_turn(self, allow_fishing=False):
        if not self.detection_running or self._detection_stop_event.is_set():
            return
        if self.config.get("enable_idle_mode", False):
            return
        if not self.check_roblox_procs():
            return
        self.activate_roblox_window()
        if not self._sleep_with_cancel(0.5, allow_fishing=allow_fishing):
            return
        from .fishing import _run_respawn_sequence
        if not _run_respawn_sequence(
            sleep_interruptible=lambda s: self._sleep_with_cancel(s, allow_fishing=allow_fishing),
            should_continue=lambda: self.detection_running and not self._detection_stop_event.is_set(),
            can_run=lambda: True,
            action_delay_seconds=0.0,
            activate_roblox_cb=self.activate_roblox_window,
        ):
            return
        try:
            self.align_camera_sync()
        except Exception:
            pass
        if not self._mm_walk_to_stand(allow_fishing=allow_fishing):
            return
        skip = self.config.get("memory_skip", []) or []
        got = None, 'the walk was cut short'
        try:
            got = self.mm_play(
                lambda: not self.detection_running or self._detection_stop_event.is_set(),
                lambda m: self.append_log(f"[MemoryMatch] {m}"),
                skip,
            )
        except Exception as e:
            got = None, str(e)
        if got[0] == 'played':
            self.last_memory_match_time = datetime.now()
            self.config["memory_at"] = time.time() + 12 * 3600
            self.save_config()
            try:
                self.send_memory_match_webhook(got[1])
            except Exception:
                pass
        elif got[0] == 'wait':
            self.config["memory_at"] = time.time() + 15 * 60
            self.save_config()

    def memory_match_loop(self):
        stopevent = self._detection_stop_event
        while self.detection_running and not stopevent.is_set():
            try:
                if not self.config.get("enable_memory_match", False):
                    if stopevent.wait(2):
                        return
                    continue
                if self.is_fishing_mode_enabled():
                    if stopevent.wait(2):
                        return
                    continue
                try:
                    interval = float(self.config.get("memory_match_interval_min", "720"))
                except Exception:
                    interval = 720.0
                if (datetime.now() - getattr(self, "last_memory_match_time", datetime.min)) < timedelta(minutes=interval):
                    if stopevent.wait(2):
                        return
                    continue
                if self.config.get("enable_idle_mode", False):
                    if stopevent.wait(2):
                        return
                    continue
                if (
                    getattr(self, "_br_sc_running", False)
                    or getattr(self, "_mt_running", False)
                    or getattr(self, "auto_pop_state", False)
                    or getattr(self, "on_auto_merchant_state", False)
                    or getattr(self, "_auto_merchant_running", False)
                    or getattr(self, "_fishing_busy", False)
                    or self.reconnecting_state
                    or getattr(self, "_obby_running", False)
                    or getattr(self, "_egg_collecting", False)
                    or getattr(self, "_eden_running", False)
                    or getattr(self, "_potion_thread_active", False)
                    or getattr(self, "_memory_match_running", False)
                ):
                    if stopevent.wait(2):
                        return
                    continue
                if not self.check_roblox_procs():
                    if stopevent.wait(2):
                        return
                    continue
                self._action_scheduler.enqueue_action(self._scheduled_memory_match, name="memory_match", priority=4)
                while getattr(self, "_memory_match_running", False) and self.detection_running and not stopevent.wait(0.1):
                    pass
                self.last_memory_match_time = datetime.now()
            except Exception as error:
                self.error_logging(error, "Error in memory_match_loop")
                if stopevent.wait(1):
                    return
            if stopevent.wait(1):
                return

    def _scheduled_memory_match(self):
        self._memory_match_running = True
        try:
            self._run_memory_match_turn()
        except Exception as e:
            self.error_logging(e, "Error in _scheduled_memory_match")
        finally:
            self._memory_match_running = False

    def _run_memory_match_from_fishing(self):
        try:
            if not self.config.get("enable_memory_match", False):
                return False
            if getattr(self, "_memory_match_running", False):
                return False
            try:
                interval = float(self.config.get("memory_match_interval_min", "720"))
            except Exception:
                interval = 720.0
            if (datetime.now() - getattr(self, "last_memory_match_time", datetime.min)) < timedelta(minutes=interval):
                return False
            self._memory_match_running = True
            try:
                self._run_memory_match_turn(allow_fishing=True)
                self.last_memory_match_time = datetime.now()
                return True
            finally:
                self._memory_match_running = False
        except Exception as e:
            self._memory_match_running = False
            self.error_logging(e, "Error in _run_memory_match_from_fishing")
            return False