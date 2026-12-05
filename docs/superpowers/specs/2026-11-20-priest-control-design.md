# Priest Control Design

## Goal

Add a compact Priest control to ForeverUI in the approved gold-and-petrol style, with a status panel and two independent action groups.

## Layout

- Main status panel shows the Priest's own current health and mana, plus Shadowform status when the spell is learned and active.
- **Stärkungen & Gestalt** group contains learned Priest self-buffs/forms, including Power Word: Fortitude, Inner Fire, and Shadowform when available. Active buffs/forms get the existing turquoise outline treatment.
- **Unterstützung** group contains learned manual buttons for Power Word: Shield, Renew, Dispel Magic, Cure Disease, and Resurrection when available.
- The two groups are independently movable and independently showable from the Klassen settings, following the existing Hunter group pattern.
- Priest module visibility and scale follow existing class-module settings and class detection.

## Interaction and data rules

- Buttons cast only on the player's ordinary selected target using secure spell-button behavior; the addon does not choose targets or automate healing.
- Only spells actually learned by the character are shown. Unavailable actions are hidden rather than displayed as nonfunctional placeholders.
- The preview may show all example actions with a clear preview label and does not cast spells.
- Keep the existing XP, Hunter, Paladin, and Warlock controls unchanged.

## Scope boundary

No party/raid healing frames, cast prediction, cooldown monitoring, damage rotation, auto-targeting, or automatic buffing in this first Priest module.

## Acceptance checks

- The live Priest control shows current self health and mana and the active state of learned buffs/forms.
- Learned support buttons cast their own assigned spell on the current target when clicked; unlearned buttons do not appear.
- Buff and support groups can each be hidden and moved independently.
- Preview remains non-actionable.
