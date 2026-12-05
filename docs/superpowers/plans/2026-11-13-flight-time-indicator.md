# Flugzeitbalken Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Show elapsed flight time and a turquoise progress bar on the XP panel, using optional one-time ForeverXPBar SavedVariables import and ForeverUI-owned route estimates thereafter.

**Architecture:** Keep route key, validation, progress, import, and learning calculations pure in XPModel. The XP controller captures taxi selection, samples UnitOnTaxi, starts/stops a monotonic timer, and stores per-character flight data. The view displays an extra compact flight row only during taxi travel; ForeverXPBar globals are read only for a one-time data migration.

**Tech Stack:** WoW Forever AddOn Lua 5.1, existing XP model/view/controller, per-character SavedVariables, Lua 5.1 offline test harness.

**Spec:** docs/superpowers/specs/2026-11-13-flight-time-indicator-design.md

## Global Constraints

- No runtime dependency on ForeverXPBar; any ForeverXPBarDB access is optional, validated, and copied once into ForeverUI data.
- Do not copy ForeverXPBar code or repository content.
- Use GetTime() for active-flight elapsed time; do not mix it with server/session clocks.
- Invalid route data, unavailable taxi APIs, and partial flights must not create fabricated or corrupt durations.
- Keep XP/session calculations, quest totals, and existing XP bar settings unchanged.
- Lua 5.1 syntax; no external libraries or new addon dependency.

## Review Focus

- A missing, throwing, malformed, or inaccessible taxi API leaves elapsed timing or XP display safe; tests cover nil and invalid model inputs.
- A partial flight after reload/login does not become a learned route duration; tests cover non-recordable starts.
- A second import never overwrites ForeverUI's learned route values; tests cover import idempotence and existing local values.
- Unknown routes use only valid geometry/calibration and estimates stay within 5–3600 seconds; tests cover clamps and missing geometry.
- Landing hides the flight row and retains completed route data without changing XP session fields; tests cover flight completion transitions.

---

### Task 1: Pure flight model and normalized storage

**Files:**
- Modify: ForeverUI/Modules/XP/Model.lua
- Modify: ForeverUI/Core/Settings.lua
- Test: tests/xp_test.lua
- Test: tests/settings_test.lua

**Interfaces:**
- Add XPModel.FlightRouteKey(origin, destination); return a validated origin/destination string or nil.
- Add XPModel.FlightEstimate(routeSeconds, routeLength, secondsPerUnit); prefer a valid route duration, otherwise use valid route geometry and calibration, bounded to 5–3600 seconds.
- Add XPModel.FlightProgress(elapsed, estimate); return a value in [0, 1], or nil without a valid estimate.
- Add XPModel.ImportFlightData(flightData, source); import valid flightRouteDurations and flightScale once, preserve local values, and mark imported after at least one valid source value is copied.
- Add XPModel.RecordFlight(flightData, route, seconds, routeLength); reject invalid/partial durations, update route mean and secondsPerUnit with a 70/30 old/new weighted average.
- Normalize xp.flight as {routes={}, secondsPerUnit=650, importedForeverXPBar=false}, with at most 500 route entries, route keys 5–150 characters, durations 5–3600 seconds, and secondsPerUnit bounded to 100–4000.
- Sum route-hop lengths from TaxiNodePosition, using 1.5 horizontal aspect correction, 1–30 hops, and accepted routeLength 0–10 map-height units.

- [x] **Step 1: Write failing tests** for route keys, valid/invalid estimates, progress limits, imported-data validation/idempotence, existing local-value preservation, route learning, and flight-settings normalization.
- [x] **Step 2: Run focused tests** with the repository Lua 5.1 interpreter and confirm the new flight APIs/settings are missing.
- [x] **Step 3: Implement** the pure flight helpers and xp.flight normalization with the interface and limits above.
- [x] **Step 4: Run focused XP-model and settings tests**; all new cases pass.

### Task 2: Capture taxi routes and learn estimates

**Files:**
- Modify: ForeverUI/Modules/XP/Controller.lua
- Test: tests/xp_controller_test.lua

**Interfaces:**
- Add a safe taxi-selection hook using hooksecurefunc("TakeTaxiNode", ...); capture current origin, selected destination, and total route-hop geometry from GetNumRoutes, TaxiGetNodeSlot, and TaxiNodePosition when available.
- In XP controller, add FlightSnapshot() returning active, elapsed, route, estimate, and progress. Track taxi transitions with UnitOnTaxi("player") and GetTime().
- On landing, call XPModel.RecordFlight only for a flight started by this runtime with a known route; save ns.db.xp.flight.
- At XP initialization, call XPModel.ImportFlightData(ns.db.xp.flight, ForeverXPBarDB) if the optional global exists. ForeverUI must not retain or query the global after import.
- On reload/login already mid-flight, show a non-recordable elapsed timer and never save a partial route sample.

- [x] **Step 1: Write controller/model-adapter tests** for taxi start, elapsed updates, landing, route estimation, pre-existing taxi state at init, and optional import.
- [x] **Step 2: Run focused tests**; the integration test exposed a save-hook initialization bug, which was corrected before the full pass.
- [x] **Step 3: Implement** defensive taxi-node capture, geometry summation over route hops, optional one-time SavedVariables import, and runtime flight transitions.
- [x] **Step 4: Run focused XP controller/model tests**; normal, unknown, partial, and completed flights behave as specified.

### Task 3: Render the compact XP flight row

**Files:**
- Modify: ForeverUI/Modules/XP/View.lua
- Modify: ForeverUI/Modules/XP/Controller.lua
- Modify: ForeverUI/Locales.lua
- Modify: ForeverUI/UI/Preview.lua only if needed to keep preview state explicit
- Test: tests/xp_test.lua

**Interfaces:**
- Extend XPView.Render(data) to accept flight data with active, elapsed, estimate, and progress; inactive flight hides the line and label.
- While active, show a small turquoise track and a clamped fill. Text shows elapsed and estimated total when available; otherwise elapsed only.
- Expand the XP panel downward by 26 UI units only while the flight row is visible; restore the standard 132 height after landing. Keep existing XP values and segment anchors intact.
- Add localized German and English flight label formatting; use ns.Format.Duration for times.

- [x] **Step 1: Add display assertions** for elapsed-only, estimated total, and bounded progress rendering values.
- [x] **Step 2: Run the focused XP tests** and confirm the flight display contract.
- [x] **Step 3: Implement** the conditional compact turquoise row and pass FlightSnapshot() through XP rendering once per second.
- [x] **Step 4: Run focused XP tests** and verify no-flight rendering leaves the existing panel size/layout unchanged.

### Task 4: Package and install the client-test alpha

**Files:**
- Modify: ForeverUI/ForeverUI.toc
- Modify: README.md
- Modify: docs/testing.md
- Modify: this plan
- Create: dist/ForeverUI-0.1.11-alpha.zip

- [x] **Step 1: Run all Lua tests** with the repository Lua 5.1 interpreter; 95 tests pass.
- [x] **Step 2: Syntax-check every packaged Lua file** with Lua 5.1 luac -p; 20 files pass.
- [x] **Step 3: Bump to 0.1.11-alpha**, describe route estimates and the optional one-time import, and record that first-flight route geometry is approximate.
- [x] **Step 4: Build and inspect the ZIP**; it contains exactly the 24 files declared by the TOC and license notices.
- [x] **Step 5: Verify the current install against its manifest**, overlay only matching project files, refresh the manifest, and verify final hashes.
- [x] **Step 6: Ask the user to test** first-route estimate, known-route progress, elapsed time, landing hide, no ForeverXPBar loaded, and no XP/session regressions in the Forever client.
