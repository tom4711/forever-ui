# Class Control Scaling and Minimap Settings Access

## Goal

Let players set Paladin and Warlock control scale independently and open add-on settings from a minimap icon instead of the Hunter control.

## Design

- Add independent Paladin and Warlock scale controls to Settings, using the existing 50%–200% range and 5% steps used by Hunter and XP.
- Keep the existing Paladin and Warlock visibility controls and equipment-set choices.
- Remove the Settings button from the Hunter control.
- Add a small ForeverUI-styled minimap button that opens Settings. It is always shown so settings remain accessible when class controls or the XP bar are hidden.
- Let the button be dragged around the minimap edge and persist its angular position per character. No external library dependency.
- Keep `/fui` as a keyboard/chat fallback.
- Preserve saved scales and minimap position when resetting control positions; reset only affects control positions, consistent with current behavior.

## Implementation boundaries

No changes to class detection, combat behavior, Paladin equipment switching, Warlock actions, XP calculations, or the visual theme. Preview does not need to duplicate the persistent minimap icon.

## Acceptance checks

- Paladin and Warlock controls each scale independently and retain their settings after reload.
- The minimap icon opens Settings when XP and class controls are hidden.
- The minimap icon can be repositioned and retains its position after reload.
- The Hunter control no longer contains a Settings button.
- `/fui` continues to open Settings.
