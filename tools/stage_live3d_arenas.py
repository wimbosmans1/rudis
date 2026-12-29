#!/usr/bin/env python3
"""Job 85 release helper: stage the 44 on-demand Live-3D arena GLBs next to the web export.

Copies each approved GLB from /workspace/rudis-art/sprint13-job85-batch{1..4}-live3d/glb/
into the destination directory (default: <repo>/docs/arenas/) and verifies its SHA-256
prefix against scripts/arena_3d_catalog.gd so docs/index.pck stays small while GitHub
Pages serves arenas/<id>.glb?v=<sha12> on demand.

Usage:
  python3 tools/stage_live3d_arenas.py                  # stage into docs/arenas/
  python3 tools/stage_live3d_arenas.py --dest /tmp/out/arenas
  python3 tools/stage_live3d_arenas.py --dest /tmp/out/arenas --verify-only
"""
import argparse
import hashlib
import re
import shutil
import sys
from pathlib import Path

ART_ROOT = Path("/workspace/rudis-art")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def parse_catalog(catalog_path: Path):
    text = catalog_path.read_text()
    items = []
    block_re = re.compile(r'\t"([a-z0-9_]+)": \{([^}]+)\},', re.S)
    for m in block_re.finditer(text):
        vid, body = m.group(1), m.group(2)
        if '"bundled": true' in body:
            continue
        file_m = re.search(r'"file": "([^"]+)"', body)
        sha_m = re.search(r'"sha256_12": "([0-9a-f]{12})"', body)
        batch_m = re.search(r'"batch": (\d+)', body)
        size_m = re.search(r'"size_bytes": (\d+)', body)
        if not (file_m and sha_m and batch_m and size_m):
            raise ValueError(f"Incomplete catalog entry for {vid}")
        batch_num = int(batch_m.group(1))
        items.append({
            "id": vid,
            "file": file_m.group(1),
            "sha256_12": sha_m.group(1),
            "batch": batch_num,
            "size_bytes": int(size_m.group(1)),
            "src": ART_ROOT / f"sprint13-job85-batch{batch_num}-live3d" / "glb" / file_m.group(1),
        })
    return items


def main() -> int:
    repo_root = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser(description="Stage Job 85 Live-3D arena GLBs for web release.")
    ap.add_argument("--dest", type=Path, default=repo_root / "docs" / "arenas",
                    help="Destination directory for <id>.glb files (default: docs/arenas)")
    ap.add_argument("--verify-only", action="store_true",
                    help="Verify existing destination files without copying.")
    args = ap.parse_args()

    items = parse_catalog(repo_root / "scripts" / "arena_3d_catalog.gd")
    if len(items) != 44:
        print(f"ERROR: expected 44 external arenas in catalog, found {len(items)}", file=sys.stderr)
        return 1

    if not args.verify_only:
        args.dest.mkdir(parents=True, exist_ok=True)

    total_bytes = 0
    min_bytes = 1 << 60
    max_bytes = 0
    copied = 0
    skipped = 0

    for item in items:
        dst = args.dest / item["file"]
        if not args.verify_only:
            if not item["src"].is_file():
                print(f"ERROR: missing source GLB: {item['src']}", file=sys.stderr)
                return 1
            if dst.is_file() and dst.stat().st_size == item["size_bytes"] and sha256_file(dst).startswith(item["sha256_12"]):
                skipped += 1
            else:
                shutil.copy2(item["src"], dst)
                copied += 1

        if not dst.is_file():
            print(f"ERROR: missing staged GLB: {dst}", file=sys.stderr)
            return 1
        actual_sha12 = sha256_file(dst)[:12]
        if actual_sha12 != item["sha256_12"]:
            print(f"ERROR: SHA-256 mismatch for {dst}: {actual_sha12} != {item['sha256_12']}", file=sys.stderr)
            return 1
        sz = dst.stat().st_size
        total_bytes += sz
        min_bytes = min(min_bytes, sz)
        max_bytes = max(max_bytes, sz)

    print(
        f"OK: {len(items)} arenas verified in {args.dest} "
        f"(copied={copied}, up_to_date={skipped}, total={total_bytes/1048576:.2f} MB, "
        f"min={min_bytes/1048576:.2f} MB, max={max_bytes/1048576:.2f} MB)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
