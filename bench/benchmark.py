#!/usr/bin/env python3
"""Times blood-probe against ffprobe on the files in bench/media.

Two tasks per file:
  probe    -show_format -show_streams   (what most callers need)
  packets  -show_packets                (reads every packet: keyframe positions)

Each run: 1 warm-up, then N timed runs; the median and the minimum are kept.
The outputs of both tools are compared once (SHA-256), and peak memory comes from /usr/bin/time -l.
Usage: python3 bench/benchmark.py [--runs N] [--filter text]
"""
import argparse, csv, hashlib, os, re, statistics, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, "bench", "media")
OUT = os.path.join(ROOT, "bench", "results")
TOOLS = {"blood-probe": os.path.join(ROOT, "blood-probe"), "ffprobe": "ffprobe"}
TASKS = {
    "probe": ["-v", "quiet", "-of", "json", "-show_format", "-show_streams"],
    "packets": ["-v", "quiet", "-of", "json", "-show_packets"],
}
SIZES = ["small", "medium", "large"]


def run(cmd):
    t = time.perf_counter()
    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    return time.perf_counter() - t


def digest(cmd):
    return hashlib.sha256(subprocess.run(cmd, capture_output=True).stdout).hexdigest()


def peak_rss_mb(cmd):
    r = subprocess.run(["/usr/bin/time", "-l"] + cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    m = re.search(r"(\d+)\s+maximum resident set size", r.stderr)
    return int(m.group(1)) / 1e6 if m else float("nan")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=10)
    ap.add_argument("--filter", default="")
    a = ap.parse_args()
    files = sorted(f for f in os.listdir(MEDIA) if a.filter in f and not f.startswith("."))
    order = {s: i for i, s in enumerate(SIZES)}
    files.sort(key=lambda f: (f.rsplit("_", 1)[0], order.get(os.path.splitext(f)[0].rsplit("_", 1)[1], 9), f))
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for f in files:
        path = os.path.join(MEDIA, f)
        size_mb = os.path.getsize(path) / 1e6
        for task, args in TASKS.items():
            cmds = {name: [exe] + args + [path] for name, exe in TOOLS.items()}
            same = digest(cmds["blood-probe"]) == digest(cmds["ffprobe"])
            res = {}
            for name, cmd in cmds.items():
                run(cmd)  # warm-up (file in page cache)
                n = a.runs if size_mb < 100 or task == "probe" else max(3, a.runs // 2)
                ts = [run(cmd) for _ in range(n)]
                res[name] = (statistics.median(ts), min(ts), peak_rss_mb(cmd))
            bp, ff = res["blood-probe"], res["ffprobe"]
            row = {
                "file": f, "size_mb": round(size_mb, 2), "task": task,
                "blood_ms": round(bp[0] * 1000, 2), "ffprobe_ms": round(ff[0] * 1000, 2),
                "blood_min_ms": round(bp[1] * 1000, 2), "ffprobe_min_ms": round(ff[1] * 1000, 2),
                "speedup": round(ff[0] / bp[0], 1),
                "blood_mb": round(bp[2], 1), "ffprobe_mb": round(ff[2], 1),
                "same_output": same,
            }
            rows.append(row)
            print(f"{f:26} {size_mb:9.2f} MB {task:8} blood {row['blood_ms']:9.2f} ms  ffprobe {row['ffprobe_ms']:9.2f} ms  "
                  f"x{row['speedup']:<6} mem {row['blood_mb']:7.1f}/{row['ffprobe_mb']:7.1f} MB  same={same}", flush=True)
    with open(os.path.join(OUT, "results.csv"), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)
    print(f"\nwrote {os.path.join(OUT, 'results.csv')}")


if __name__ == "__main__":
    sys.exit(main())
