# Settings Tabs Design

## Goal

Organize ForeverUI settings into clear General and Classes views, while keeping the layout easy to extend as features are added.

## Layout

- Add two tabs at the top of the Settings panel: **General** and **Classes** (localized to Allgemein and Klassen).
- General contains class-independent XP options: XP visibility, show-at-cap, XP scale and width, Quest XP and rested display mode, and the global position lock.
- Classes contains three clearly separated sections:
  - Hunter: visibility, scale, ammunition warning, aspect group and pet group visibility.
  - Paladin: visibility, scale, shield and two-handed equipment sets.
  - Warlock: visibility and scale.
- Keep Preview, Reset Positions, movement hint, and alpha note in a persistent footer below the tab content.
- Selecting a tab only changes which settings are visible; it does not reset values, positions, or focus state unnecessarily.

## Behavior and implementation boundaries

- Preserve existing saved-variable keys, defaults, and control behavior.
- Reuse existing settings widgets and scale bounds.
- Keep the minimap Settings launcher and `/fui` behavior unchanged.
- No new libraries or changes to XP/class functionality.

## Acceptance checks

- General and class-specific options are separated into the correct tabs.
- Hunter, Paladin, and Warlock settings are visibly grouped inside Classes.
- Footer actions remain accessible on both tabs.
- Existing settings values and class control behavior remain intact.
