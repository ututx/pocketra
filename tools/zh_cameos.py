#!/usr/bin/env python3
"""生成带中文名的 cameo 图标（构建期使用，不入库）。

图标位图来自玩家本机的免费素材包（RA 免费版），仓库里只保留脚本与译文。
用法：
    python3 tools/zh_cameos.py --mix-dir /path/to/extracted-ra --out game/i18n/cameos_zh
"""
from __future__ import annotations

import argparse
import csv
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

from rafmt.mix import MixFile  # noqa: E402
from rafmt.names import NameDatabase  # noqa: E402
from rafmt.pal import load_palette  # noqa: E402
from rafmt.shp import ShpFile  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DB = Path(__file__).resolve().parent / "rafmt" / "global_mix_database.dat"
NAMES_CSV = ROOT / "game" / "i18n" / "actor_names_zh.csv"
FONT = ROOT / "game" / "fonts" / "NotoSansSC-Regular.ttf"

# 假目标图标缺素材时，用对应的真实建筑图标合成
FAKE_OF = {
    "fapw": "apwr", "fpwr": "powr", "tenf": "tent", "facf": "fact", "domf": "dome",
    "syrf": "syrd", "spef": "spen", "weaf": "weap", "mslf": "mslo", "fixf": "fix",
}


def nearest(pal, rgb):
    best, bd = 0, 1 << 30
    for i, c in enumerate(pal):
        d = (c[0] - rgb[0]) ** 2 + (c[1] - rgb[1]) ** 2 + (c[2] - rgb[2]) ** 2
        if d < bd:
            bd, best = d, i
    return best


def load_sources(mix_dir: Path):
    db = NameDatabase(str(DB))
    sources: dict[str, bytes] = {}
    for mix in sorted(mix_dir.rglob("*.mix")):
        try:
            m = MixFile(mix, db)
        except Exception:
            continue
        for e in m.entries:
            if e.name and e.name.endswith("icon.shp"):
                sources.setdefault(e.name[:-8], m.data[e.offset:e.offset + e.length])
    for p in sorted((ROOT / "game" / "data" / "bits").glob("*icon.shp")):
        sources.setdefault(p.name[:-8], p.read_bytes())
    return sources


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--mix-dir", required=True, help="解压后的免费素材包目录")
    ap.add_argument("--out", default=str(ROOT / "game" / "i18n" / "cameos_zh"))
    args = ap.parse_args()

    mix_dir = Path(args.mix_dir)
    if not mix_dir.is_dir():
        print(f"素材目录不存在: {mix_dir}", file=sys.stderr)
        return 1

    names = {}
    with open(NAMES_CSV, encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            names[row["key"]] = row["zh"]

    pal = None
    db = NameDatabase(str(DB))
    for mix in sorted(mix_dir.rglob("local.mix")):
        m = MixFile(mix, db)
        for e in m.entries:
            if e.name == "temperat.pal":
                pal = load_palette(m.data[e.offset:e.offset + e.length])
                break
        if pal:
            break
    if not pal:
        print("找不到 temperat.pal", file=sys.stderr)
        return 1

    sources = load_sources(mix_dir)
    for fake, real in FAKE_OF.items():
        raw = sources.get(fake)
        ok = False
        if raw:
            try:
                ok = bool(ShpFile(raw).frames)
            except Exception:
                ok = False
        if not ok and sources.get(real):
            sources[fake] = sources[real]

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    made = 0
    for base, raw in sorted(sources.items()):
        label = names.get("zombie" if base == "zomb" else base)
        if not label:
            continue
        try:
            shp = ShpFile(raw)
            if not shp.frames:
                continue
            w, h = shp.width, shp.height
            idx = bytes(shp.frames[0])
        except Exception:
            continue
        img = Image.new("RGB", (w, h))
        px = img.load()
        for y in range(h):
            for x in range(w):
                i = idx[y * w + x]
                px[x, y] = pal[i] if i < len(pal) else (0, 0, 0)
        fake = label.startswith("假")
        if label.startswith("假目标："):
            label = label[4:]
        elif fake:
            label = label[1:]
        d = ImageDraw.Draw(img)
        strip_h = 11
        top = h - strip_h
        d.rectangle([0, top, w - 1, h - 1], fill=(26, 24, 18))
        d.line([(0, top), (w - 1, top)], fill=(219, 181, 92))
        fs = 9
        font = ImageFont.truetype(str(FONT), fs)
        while True:
            tb = d.textbbox((0, 0), label, font=font)
            tw = tb[2] - tb[0]
            if tw <= w - 4 or fs <= 6:
                break
            fs -= 1
            font = ImageFont.truetype(str(FONT), fs)
        th = tb[3] - tb[1]
        tx = (w - tw) // 2 - tb[0]
        ty = top + (strip_h - th) // 2 - tb[1] + 1
        d.text((tx + 1, ty + 1), label, font=font, fill=(0, 0, 0))
        d.text((tx, ty), label, font=font, fill=(250, 242, 219))
        if fake:
            bf = ImageFont.truetype(str(FONT), 9)
            b2 = d.textbbox((0, 0), "假", font=bf)
            bw, bh = b2[2] - b2[0] + 2, b2[3] - b2[1] + 2
            d.rectangle([1, 1, 1 + bw, 1 + bh], fill=(140, 20, 16))
            d.rectangle([1, 1, 1 + bw, 1 + bh], outline=(20, 10, 8))
            d.text((2 - b2[0], 2 - b2[1]), "假", font=bf, fill=(255, 240, 230))
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        p2 = im.load()
        for y in range(h):
            for x in range(w):
                r, g, b = px[x, y]
                if (r, g, b) != (0, 0, 0):
                    p2[x, y] = (r, g, b, 255)
        im.save(out / f"{base}icon.png")
        # 僵尸在规则里叫 zombie
        if base == "zomb":
            im.save(out / "zombieicon.png")
        made += 1
    print(f"生成中文 cameo {made} 张 -> {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
