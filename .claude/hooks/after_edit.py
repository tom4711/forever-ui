#!/usr/bin/env python3
"""PostToolUse: Syntax prüfen, .toc-Eintrag prüfen, Addon in den WoW-Ordner kopieren."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import common  # noqa: E402

data = json.load(sys.stdin)
file = Path(data.get("tool_input", {}).get("file_path", ""))
try:
    relative = file.resolve().relative_to(common.ADDON.resolve())
except ValueError:
    sys.exit(0)  # Nur Änderungen am Addon selbst interessieren

notes = []
if file.suffix == ".lua" and file.exists():
    lua = common.find_lua()
    if lua is None:
        notes.append("Kein Lua-Interpreter gefunden (brew install luajit) – Syntax ungeprüft.")
    else:
        error = common.syntax_error(lua, file)
        if error:
            print(f"Syntaxfehler in {relative}: {error}\nBitte beheben. Nicht in WoW kopiert.", file=sys.stderr)
            sys.exit(2)
    if relative.as_posix() not in common.toc_files():
        notes.append(f"{relative.as_posix()} steht nicht in ForeverUI.toc – eintragen, sonst lädt WoW die Datei nicht.")

ok, message, new_files = common.deploy()
notes.append(message)
if new_files:
    notes.append("Neue Dateien im AddOns-Ordner: " + ", ".join(new_files)
                 + ". Sag Thomas, dass der WoW-Client neu gestartet werden muss (/reload reicht nicht).")
elif ok:
    notes.append("Im Spiel genügt /reload.")

print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                                         "additionalContext": " ".join(notes)}}))
