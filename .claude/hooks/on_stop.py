#!/usr/bin/env python3
"""Stop: Bei geändertem Addon-Code die Testsuite laufen lassen und final kopieren."""
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import common  # noqa: E402

data = json.load(sys.stdin)
if data.get("stop_hook_active"):
    sys.exit(0)  # Keine Endlosschleife, wenn Claude schon wegen dieses Hooks weiterarbeitet

changed = subprocess.run(["git", "status", "--porcelain", "--", "ForeverUI", "tests"],
                         cwd=common.ROOT, capture_output=True, text=True).stdout.strip()
if not changed:
    sys.exit(0)

lua = common.find_lua()
if lua is None:
    print("Kein Lua-Interpreter gefunden (brew install luajit) – Tests nicht ausgeführt.", file=sys.stderr)
    sys.exit(0)

result = subprocess.run([lua, "tests/run.lua"], cwd=common.ROOT, capture_output=True, text=True)
if result.returncode != 0:
    failures = [line for line in result.stdout.splitlines() if line.startswith("FAIL")]
    summary = result.stdout.strip().splitlines()[-1:] + failures[:20]
    print("Testsuite ist rot – bitte beheben, bevor du fertig meldest:\n" + "\n".join(summary)
          + ("\n" + result.stderr.strip() if result.stderr.strip() else ""), file=sys.stderr)
    sys.exit(2)

common.deploy()
