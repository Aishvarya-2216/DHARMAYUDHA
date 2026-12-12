#!/usr/bin/env python3
"""Stage A: split character reference sheets into individual PNGs.

The operator (or agent with image input) supplies the sheet grid geometry,
because sheet layouts vary. Usage:

  python split_reference_sheets.py \
      --sheets assets/references/sheets \
      --cols 6 --rows 2 \
      --order-file cell_order.json \
      --nameplate-frac 0.16

cell_order.json: {"sheet_stem.png": ["rama", "lakshmana", ...]} in reading
order (left-to-right, top-to-bottom). Without an order file the 43-id roster
order from characters.json is assumed for a single sheet.

Each cell: crops the grid cell, trims the bottom nameplate band
(--nameplate-frac of cell height), trims near-uniform borders, saves
assets/references/characters/<id>.png. Sheets must be placed in
assets/references/sheets/ first (attached images are NOT read by the
current agent model; this script is the executable Stage A step).
"""
import argparse, json, os, sys
from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "assets", "references", "characters")


def trim_uniform(img, tol=18):
    bg = Image.new(img.mode, img.size, tuple(img.getpixel((0, 0))[:3]))
    diff = ImageChops.difference(img.convert("RGB"), bg.convert("RGB"))
    bbox = diff.point(lambda p: 255 if p > tol else 0).getbbox()
    return img.crop(bbox) if bbox else img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheets", required=True)
    ap.add_argument("--cols", type=int, required=True)
    ap.add_argument("--rows", type=int, required=True)
    ap.add_argument("--order-file")
    ap.add_argument("--nameplate-frac", type=float, default=0.16)
    ap.add_argument("--offset-x", type=int, default=0)
    ap.add_argument("--offset-y", type=int, default=0)
    ap.add_argument("--cell-w", type=int, default=0, help="0 = sheet width/cols")
    ap.add_argument("--cell-h", type=int, default=0, help="0 = sheet height/rows")
    args = ap.parse_args()

    specs_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "characters.json")
    roster = list(json.load(open(specs_path, encoding="utf-8")).keys())
    order_file = {}
    if args.order_file:
        order_file = json.load(open(args.order_file, encoding="utf-8"))

    os.makedirs(OUT_DIR, exist_ok=True)
    sheets = sorted(f for f in os.listdir(args.sheets)
                    if f.lower().endswith((".png", ".jpg", ".jpeg", ".webp")))
    if not sheets:
        print(f"NO SHEETS in {args.sheets} - place the five reference sheets there first.")
        return 2

    made = []
    cursor = 0
    for sheet in sheets:
        img = Image.open(os.path.join(args.sheets, sheet)).convert("RGB")
        order = order_file.get(sheet)
        cw = args.cell_w or img.width // args.cols
        ch = args.cell_h or img.height // args.rows
        for r in range(args.rows):
            for c in range(args.cols):
                x0 = args.offset_x + c * cw
                y0 = args.offset_y + r * ch
                cell = img.crop((x0, y0, min(x0 + cw, img.width), min(y0 + ch, img.height)))
                keep_h = int(cell.height * (1.0 - args.nameplate_frac))
                cell = cell.crop((0, 0, cell.width, keep_h))
                cell = trim_uniform(cell)
                cid = order[cursor] if order else (roster[cursor] if cursor < len(roster) else None)
                cursor += 1
                if not cid:
                    continue
                out = os.path.join(OUT_DIR, f"{cid}.png")
                cell.save(out)
                made.append(cid)
                print(f"{sheet} cell({c},{r}) -> assets/references/characters/{cid}.png {cell.size}")
    print(f"SPLIT {len(made)} characters: {', '.join(made)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
