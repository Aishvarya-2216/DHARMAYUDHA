#!/usr/bin/env python3
"""Batch-generate DHARMAYUDHA characters via headless Blender + MPFB.

Usage: python tools/character_pipeline/generate_all.py [--root PATH] [--only a,b,c] [--force a,b]
Skips characters whose GLB already exists (size > 100 KB) unless listed in --force.
Priority order first (Phase F eight), then remaining roster order, rama/ravana last
unless --force forces their regeneration.
"""
import argparse, json, os, subprocess, sys, time

BLENDER = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
PRIORITY = ["hanuman", "lakshmana", "sugriva", "baali", "meghnad", "kumbhakarna",
            "jatayu", "tataka", "trishira"]
LAST = ["rama", "ravana"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
    ap.add_argument("--only", default="")
    ap.add_argument("--force", default="")
    args = ap.parse_args()
    root = args.root
    specs = json.load(open(os.path.join(root, "tools", "character_pipeline", "characters.json"), encoding="utf-8"))
    order = PRIORITY + [c for c in specs if c not in PRIORITY and c not in LAST] + LAST
    only = set(x.strip() for x in args.only.split(",") if x.strip())
    if only:
        order = [c for c in order if c in only]
    force = set(x.strip() for x in args.force.split(",") if x.strip())
    gen = os.path.join(root, "tools", "character_pipeline", "generate_character.py")
    results = {}
    for i, cid in enumerate(order, 1):
        glb = os.path.join(root, "assets", "models", "characters", cid + ".glb")
        if cid not in force and os.path.isfile(glb) and os.path.getsize(glb) > 100_000:
            print(f"[{i}/{len(order)}] SKIP {cid} (glb {os.path.getsize(glb)} bytes)", flush=True)
            results[cid] = "skipped-existing"
            continue
        print(f"[{i}/{len(order)}] GEN {cid} ...", flush=True)
        t0 = time.time()
        cmd = [BLENDER, "--background", "--python", gen, "--", "--id", cid, "--root", root]
        p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        ok = os.path.isfile(glb) and os.path.getsize(glb) > 100_000
        tail = "\n".join((p.stdout or "").splitlines()[-15:])
        print(tail, flush=True)
        if p.returncode != 0 or not ok:
            print(f"[{cid}] FAILED rc={p.returncode} after {time.time()-t0:.0f}s", flush=True)
            print((p.stderr or "")[-2000:], flush=True)
            results[cid] = "failed"
        else:
            print(f"[{cid}] OK {os.path.getsize(glb)} bytes in {time.time()-t0:.0f}s", flush=True)
            results[cid] = "ok"
    out = os.path.join(root, "assets", "models", "characters", "batch_results.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"generated_at_unix": time.time(), "results": results}, f, indent=2)
    print("BATCH_DONE", json.dumps(results), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
