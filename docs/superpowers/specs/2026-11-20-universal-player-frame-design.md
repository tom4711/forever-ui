# Universal Forever Player Frame — Design

## Intent

Replace the stock Blizzard player frame with one shared Forever UI frame that looks and behaves consistently on every class. The user asked for a numeric level and visible player buffs/debuffs in addition to the existing class-specific controls.

## Approaches considered

- **A. Independent Forever frame (chosen):** build a self-contained player display in the existing petrol-and-gold style, then hide Blizzard's `PlayerFrame` while the replacement is enabled. This keeps the UI consistent across classes and isolates it from Blizzard's internal layout.
- **B. Restyle Blizzard's frame:** retain its structure and aura handling while changing the appearance. This preserves more native behavior, but couples Forever UI to Blizzard frame internals and makes the requested style less predictable.

The user chose A. Aura icons are informational only; no click-to-cancel behavior.

## Scope and behavior

- The replacement is class-independent and enabled on all classes, with a General setting to turn it off and restore the Blizzard `PlayerFrame`.
- Display the player portrait, name, numeric level, current health and mana bars, plus separate buff and debuff icon rows.
- Aura icons show duration and stack overlays when the Forever client exposes those fields to addons. They do not cast, cancel, or modify auras.
- Pass health and mana values directly to native `StatusBar` widgets so the display can use client-protected values without Lua arithmetic or comparisons.
- Preserve the class-specific Hunter, Paladin, Warlock, and Priest controls as separate modules. The universal frame does not absorb or change their actions or their per-class settings.
- Add a global visibility/replacement toggle, scale control, and independently configurable position in the General settings tab. Position reset includes the new frame.
- Hiding/restoring Blizzard's player frame must respect combat restrictions; defer the visibility change until out of combat when required.
- Forever UI must not access, clear, reassign, hide, or page Blizzard action bar slots.

## Non-goals

- Target, focus, party, raid, or pet frames.
- Clicking aura icons to cancel effects or using aura icons to trigger spells.
- Replacing class-specific action groups or adding class-dependent variants of the common frame.
- Reimplementing Blizzard combat decisions or calculating percentages from protected health/power values.

## Acceptance criteria

- The common frame has the same layout on Hunter, Paladin, Warlock, Priest, and other classes.
- When replacement is enabled, the Blizzard player frame is hidden and the Forever frame is visible; disabling replacement restores the Blizzard frame.
- The displayed level is numeric. Buffs and debuffs appear in separate icon rows; available stack/duration visuals update from aura events.
- Health and mana bars display through native status bars, including when their values are protected.
- Existing class-specific controls and action bar assignments remain untouched.
- The common frame is movable/scalable through General settings and its position resets with other control positions.

## Implementation calls left to the builder

- Reuse the existing common panel styling and resource-bar conventions.
- Use the current Forever `C_UnitAuras` APIs and only inspect ordinary aura metadata when the client marks it readable; pass permitted display values directly to native widgets where available.
- Keep the frame display-only and avoid secure click behavior unless a later request asks for it.
