# Forever UI – Hinweise für Claude

WoW-Addon für den eigenen „Forever“-Client (`## Interface: 16001`, Classic-ähnlich). Lua 5.1, keine Abhängigkeiten zu anderen Addons. Code, Bezeichner und Commits auf Englisch; README, `docs/` und Antworten an mich auf Deutsch.

## Befehle (aus dem Repo-Root)
- Tests: `lua tests/run.lua` (oder `luajit tests/run.lua`). Am Ende darf kein `FAIL` stehen.
- Syntax einer Datei: `luac -p ForeverUI/<Pfad>.lua`
- Paket nur bei Release: `python3 tools/package.py --output dist` (Version kommt aus der `.toc`).

## Aufbau
- `ForeverUI/Core/`: Infrastruktur – `Read` (sichere API-Zugriffe), `Modules` (isoliertes Laden), `CombatQueue`, `Settings`, `Profiles`, `Bootstrap`.
- `ForeverUI/Modules/<Bereich>/`: meist `Model` / `Controller` / `View`. Models sind reine Logik ohne WoW-API und werden offline getestet; Controller sprechen die API an; Views bauen die Frames.
- `ForeverUI/UI/`: Theme, gemeinsame Widgets, Einstellungsfenster.
- Jede Datei beginnt mit `local _, ns = ...` und hängt sich an `ns`. Keine neuen Globals.

## Regeln, die man nicht aus einer einzelnen Datei sieht
- **Neue Lua-Datei → in `ForeverUI/ForeverUI.toc` eintragen**, Abhängigkeiten zuerst; `Core/Bootstrap.lua` bleibt die letzte Zeile. Im Client braucht eine neue Datei einen Neustart, `/reload` reicht nicht.
- **Neuer Test → in die Liste in `tests/run.lua` eintragen**, sonst läuft er nie.
- **WoW-API nur über `ns.Read`** (`Try`, `Call`, `Number`, `Boolean` …). Der Client kann „secret values“ liefern (`issecretvalue`). Unbekanntes wird `nil` und als „unbekannt“ angezeigt – niemals raten oder Ersatzwerte erfinden.
- **Geschützte Frames und Secure Actions nie im Kampf ändern**, sondern über `CombatQueue` vormerken.
- Ein fehlerhaftes Modul darf andere nicht mitreißen: Modulschritte über `ns.Modules.Call`.
- Jeder sichtbare Text steht in `Locales.lua`, immer in `en` **und** `de`.
- Die API des Forever-Clients ist nicht dokumentiert. Bei Funktionen, die du nicht sicher kennst: mit `type(fn) == "function"` absichern, nichts erfinden und den nötigen Prüfschritt im Spiel in `docs/testing.md` ergänzen. Offline-Tests beweisen kein Verhalten im Client.

## Arbeitsweise
- Größere Features: Spec in `docs/superpowers/specs/`, Plan in `docs/superpowers/plans/`, dann TDD – Test zuerst rot, dann grün.
- Fertig heißt: alle Tests grün, geänderte Dateien mit `luac -p` geprüft, README bzw. `docs/testing.md` angepasst, wenn sich Verhalten ändert.
- Commits: Conventional Commits, Englisch, klein geschrieben, ein Gedanke pro Commit (`feat: …`, `fix: …`, `docs: …`).
- `dist/` und `.superpowers/` nicht bearbeiten und nicht committen.

## Hooks (`.claude/settings.json`)
- Nach jedem Edit an `ForeverUI/`: Syntaxprüfung, Hinweis bei fehlendem `.toc`-Eintrag, Kopie nach `/Applications/World of Warcraft/_forever_/Interface/AddOns/ForeverUI` (anderer Pfad: Umgebungsvariable `FOREVER_UI_ADDONS` in `.claude/settings.local.json`).
- Beim Abschluss: Testsuite; ist sie rot, wird weitergearbeitet. Wenn ein Hook meldet, dass neue Dateien kopiert wurden, sag mir, dass der Client neu gestartet werden muss.
