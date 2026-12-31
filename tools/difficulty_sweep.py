#!/usr/bin/env python3
"""Difficulty sweep (v4.5): plays every battle stop many times headless and
prints a table of win rate, turns and party HP left, per bot.

  python3 tools/difficulty_sweep.py <godot binary> [runs] [nodes...]

Each run picks a random trio from the five companions (so healer-less and
ward-less parties are measured too). Bots: "expert" is the greedy sim the
game always had (a ceiling, not a target); "player" makes a random swap
20% of the time — the main yardstick; "casual" 40%, a struggling player. Battle effects are switched off for the sweep (logic
is identical; it only runs faster) and the player's settings file is put
back afterwards.
"""
import itertools
import os
import random
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

GODOT = sys.argv[1]
RUNS = int(sys.argv[2]) if len(sys.argv) > 2 else 12
NODES = sys.argv[3:] or ["road", "cave", "hall", "niches", "works", "avenue", "toll", "gate", "wayfarer"]
CH = {"road": 1, "cave": 1, "hall": 1, "niches": 2, "works": 2, "avenue": 3, "toll": 3, "gate": 4, "wayfarer": 4}
PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = os.path.expanduser("~/.local/share/godot/app_userdata/Everwood: Singing Stones/singingstones.cfg")
TRIOS = list(itertools.combinations(range(5), 3))
BOTS = ["expert", "player", "casual"]


def one(job):
    node, bot, trio = job
    cmd = [GODOT, "--headless", "--audio-driver", "Dummy", "--", "--m1-sim", node,
           "--sim-speed", "20", "--sim-bot", bot, "--party", ",".join(map(str, trio))]
    try:
        out = subprocess.run(cmd, cwd=PROJ, capture_output=True, text=True, timeout=180).stdout
    except subprocess.TimeoutExpired:
        return None
    for line in out.splitlines():
        if line.startswith("SIMSTAT"):
            _, n, b, win, turns, hp, mx, downs = line.split()
            return {"node": n, "bot": b, "win": int(win), "turns": int(turns),
                    "hp": int(hp) / max(1, int(mx)), "downs": int(downs)}
    return None


def main():
    # Fail fast: a script that does not parse leaves Godot running forever.
    probe = subprocess.run([GODOT, "--headless", "--audio-driver", "Dummy", "--", "--m4-flow-check"],
                           cwd=PROJ, capture_output=True, text=True, timeout=120)
    if "SCRIPT ERROR" in probe.stdout + probe.stderr:
        sys.exit("main.gd has a script error — fix it before sweeping:\n" + probe.stdout[-800:] + probe.stderr[-800:])
    saved = open(CFG).read() if os.path.exists(CFG) else None
    os.makedirs(os.path.dirname(CFG), exist_ok=True)
    with open(CFG, "w") as f:
        f.write("[display]\neffects=false\n")
    rnd = random.Random(7)
    jobs = [(n, b, rnd.choice(TRIOS)) for n in NODES for b in BOTS for _ in range(RUNS)]
    try:
        with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as ex:
            res = [r for r in ex.map(one, jobs) if r]
    finally:
        if saved is None:
            os.remove(CFG)
        else:
            with open(CFG, "w") as f:
                f.write(saved)
    print(f"{'stop':10} {'ch':>2} {'bot':7} {'n':>3} {'win%':>5} {'turns':>6} {'HP left':>8} {'lowest':>7} {'downs':>6}")
    for n in NODES:
        for b in BOTS:
            rs = [r for r in res if r["node"] == n and r["bot"] == b]
            if not rs:
                continue
            wins = [r for r in rs if r["win"]]
            hp = statistics.mean(r["hp"] for r in wins) if wins else 0.0
            low = min(r["hp"] for r in wins) if wins else 0.0
            print(f"{n:10} {CH.get(n, 0):>2} {b:7} {len(rs):>3} {100 * len(wins) / len(rs):>4.0f}% "
                  f"{statistics.mean(r['turns'] for r in rs):>6.1f} {100 * hp:>7.0f}% {100 * low:>6.0f}% "
                  f"{statistics.mean(r['downs'] for r in rs):>6.2f}")


if __name__ == "__main__":
    main()
