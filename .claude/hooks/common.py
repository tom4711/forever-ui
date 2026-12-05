"""Gemeinsame Helfer für die Claude-Code-Hooks von Forever UI."""
import os
import shutil
import subprocess
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2])
ADDON = ROOT / "ForeverUI"
DEFAULT_ADDONS = "/Applications/World of Warcraft/_forever_/Interface/AddOns"
EXTRA_PATH = ["/opt/homebrew/bin", "/usr/local/bin"]


def find_lua():
    path = os.pathsep.join(EXTRA_PATH + [os.environ.get("PATH", "")])
    for name in ("luajit", "lua5.1", "lua"):
        found = shutil.which(name, path=path)
        if found:
            return found
    return None


def syntax_error(lua, file):
    """Gibt die Fehlermeldung zurück oder None, wenn die Datei kompiliert."""
    check = "local f,e=loadfile(os.getenv('FUI_FILE')) if not f then io.stderr:write(e) os.exit(1) end"
    env = dict(os.environ, FUI_FILE=str(file))
    result = subprocess.run([lua, "-e", check], env=env, capture_output=True, text=True)
    return None if result.returncode == 0 else (result.stderr.strip() or "Syntaxfehler")


def addons_dir():
    return Path(os.environ.get("FOREVER_UI_ADDONS", DEFAULT_ADDONS))


def deploy():
    """Kopiert ForeverUI/ in den AddOns-Ordner. Gibt (ok, Meldung, neue_dateien) zurück."""
    target_root = addons_dir()
    if not target_root.is_dir():
        return False, f"AddOns-Ordner nicht gefunden: {target_root}", []
    target = target_root / "ForeverUI"
    if target.is_symlink():
        return True, "AddOns/ForeverUI ist ein Symlink – kein Kopieren nötig.", []
    existed = target.exists()
    before = {p.relative_to(target) for p in target.rglob("*.lua")} if existed else set()
    result = subprocess.run(
        ["rsync", "-a", "--delete", "--exclude", ".DS_Store", f"{ADDON}/", f"{target}/"],
        capture_output=True, text=True)
    if result.returncode != 0:
        return False, f"Kopieren fehlgeschlagen: {result.stderr.strip()}", []
    after = {p.relative_to(target) for p in target.rglob("*.lua")}
    new_files = sorted(str(p) for p in after - before) if existed else ["(Addon erstmals installiert)"]
    return True, f"Nach {target} kopiert.", new_files


def toc_files():
    toc = ADDON / "ForeverUI.toc"
    lines = toc.read_text(encoding="utf-8").splitlines()
    return {line.strip() for line in lines if line.strip() and not line.startswith("#")}
