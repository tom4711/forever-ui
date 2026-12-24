# Post-Helfer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** At the mailbox, a list per recipient of what from the bags should go there and why, and one click that prepares the letter.

**Architecture:** `Modules/Mail/Model.lua` decides (pure logic), `Controller.lua` reads bags, prepares letters and keeps the rules, `View.lua` draws the panel beside the mail window. Needs come from `CraftList` and `CraftMaterials.Shares`.

**Spec:** `docs/superpowers/specs/2026-12-24-alt-switching-roadmap-design.md`, "Phase 4"

## Global Constraints

- Order per item: never list, "immer an …", own professions, concrete craft (needed amount), other profession (higher skill), wearable upgrade or crafted consumable, bank character.
- Never sent: soulbound or unreadable binding, quest, grey, projectiles, class reagents, vendor reagents, profession tools, consumables the current character can use, letters with gold or COD.
- Recipients: own captured characters on the same realm and, when known, of the same faction.
- Unknown recipes: the item stays and the row says what to capture.
- Thomas presses "Senden" himself. Bags are read again before attaching; a difference recomputes the list and attaches nothing.
- Rules and bank character are account-wide: `ForeverUIAltsDB.mail = {never = {[item] = true}, always = {[item] = key}, bank = key}`.

## Findings

- Forever returns the surname as second value of `UnitName` (warcraft.wiki.gg/wiki/API_UnitName). Mail to a first name alone can reach the wrong character (US forum, "WoW Forever Self Mail Bug"). The full name is stored on login; without it no letter is prepared.
- 12 attachments per letter (curseforge.com/wow/addons/forevermail); `ATTACHMENTS_MAX_SEND` wins when present.
- Enchantments have no output item, so their dust and essences appear in no captured recipe. Trade goods of the enchanting kind go to whoever knows enchanting.

## Review Focus

1. The same item is needed by two crafts: amounts are taken from one stock, never twice.
2. Item data not loaded: the item is left out and counted as loading, not sent to the bank character.
3. A letter with something in it already, or with gold or COD: refused.
4. More stacks than fit: the rest stays listed for the next letter.
5. Bank character is the current one, unset or deleted: no bank letters.
6. Sent items count as the recipient's mail, so the next list does not ask for them again.

### Task 1: Item facts and full names
**Files:** `Modules/Crafting/Items.lua` (`classID`, `subclassID`, `quality`, `quest`), `Modules/Crafting/Controller.lua` (`character.surname`: text, or false when the client has none), `Modules/Crafting/Store.lua` (`mail`), tests.

### Task 2: Decisions
**Files:** `Modules/Mail/Model.lua`, `tests/mail_model_test.lua`.
**Produces:** `MailModel.Plan(input) -> {letters = {{to, items = {{item, count, reason}}}}, holds = {{item, count, key, profession}}, kept = {{item, count, rule}}, loading}`; `MailModel.Pick(slots, item, count) -> {{bag, slot, count, split}}`.

### Task 3: Reading, preparing, panel
**Files:** `Modules/Mail/Controller.lua`, `Modules/Mail/View.lua`, settings, locales, `.toc`, README, `docs/testing.md`, `tests/mail_controller_test.lua`.
**Produces:** `Mail.Plan()`, `Mail.Prepare(letter) -> ok, message`, `Mail.SetNever(item, value)`, `Mail.SetAlways(item, key)`, `Mail.SetBank(key)`.
