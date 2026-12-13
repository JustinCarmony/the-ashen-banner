#!/usr/bin/env python3
"""DAG manager and scheduler for The Ashen Banner engineering harness."""
import json
import subprocess
import sys
import time
from collections import defaultdict, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GRAPH_PATH = ROOT / "harness" / "graph.json"
LOG_PATH = ROOT / "harness" / "run_log.jsonl"


def load_graph() -> dict:
    return json.loads(GRAPH_PATH.read_text())


def save_graph(data: dict) -> None:
    GRAPH_PATH.write_text(json.dumps(data, indent=2) + "\n")


def log_event(event: str, payload: dict) -> None:
    entry = {"ts": int(time.time()), "event": event, **payload}
    with LOG_PATH.open("a") as f:
        f.write(json.dumps(entry) + "\n")


def validate_dag(data: dict) -> list[str]:
    nodes = {n["id"]: n for n in data["nodes"]}
    errors = []
    indeg = {nid: 0 for nid in nodes}
    adj = defaultdict(list)
    for nid, n in nodes.items():
        for dep in n.get("deps", []):
            if dep not in nodes:
                errors.append(f"Node {nid} depends on missing node {dep}")
            else:
                adj[dep].append(nid)
                indeg[nid] += 1
    q = deque([nid for nid, d in indeg.items() if d == 0])
    visited = 0
    while q:
        cur = q.popleft()
        visited += 1
        for nxt in adj[cur]:
            indeg[nxt] -= 1
            if indeg[nxt] == 0:
                q.append(nxt)
    if visited != len(nodes):
        errors.append(f"Cycle detected in build graph (visited {visited}/{len(nodes)})")
    return errors


def ready_nodes(data: dict) -> list[dict]:
    done = {n["id"] for n in data["nodes"] if n["status"] == "done"}
    ready = []
    for n in data["nodes"]:
        if n["status"] == "pending" and all(d in done for d in n.get("deps", [])):
            ready.append(n)
    return ready


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: graph_runner.py [validate|status|ready|set <id> <status>|verify <id>]")
        return 1
    cmd = sys.argv[1]
    data = load_graph()
    if cmd == "validate":
        errs = validate_dag(data)
        if errs:
            for e in errs:
                print(f"ERROR: {e}")
            return 1
        print(f"OK: Build DAG valid ({len(data['nodes'])} nodes, acyclic)")
        return 0
    if cmd == "status":
        for n in data["nodes"]:
            print(f"[P{n['phase']}] {n['status']:11s} | {n['id']:26s} | {n['title']}")
        return 0
    if cmd == "ready":
        for n in ready_nodes(data):
            print(f"READY: {n['id']} ({n['owner']}) — {n['title']}")
        return 0
    if cmd == "set" and len(sys.argv) >= 4:
        nid, st = sys.argv[2], sys.argv[3]
        for n in data["nodes"]:
            if n["id"] == nid:
                n["status"] = st
                n["updated_at"] = int(time.time())
                save_graph(data)
                log_event("node_status", {"id": nid, "status": st})
                print(f"Updated {nid} -> {st}")
                return 0
        print(f"Unknown node {nid}")
        return 1
    if cmd == "verify" and len(sys.argv) >= 3:
        nid = sys.argv[2]
        for n in data["nodes"]:
            if n["id"] == nid:
                res = subprocess.run(n["verify"], shell=True, cwd=ROOT)
                log_event("node_verify", {"id": nid, "rc": res.returncode})
                return res.returncode
        print(f"Unknown node {nid}")
        return 1
    print(f"Unknown command: {cmd}")
    return 1


if __name__ == "__main__":
    sys.exit(main())
