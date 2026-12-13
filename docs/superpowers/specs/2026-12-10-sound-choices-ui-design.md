# Sound choices UI

## Intent

Make sound selection in the reminder form and Settings easier to scan and consistent with the app's existing selectable controls.

## Scope and constraints

- Keep the three existing choices: app or system default, device sound, and audio file.
- Use one shared Android control in both screens. Keep existing picker, preview, persistence, and missing-file behavior.
- Use the current theme colors, rounded selection treatment, and English/Arabic localization.
- Do not add new sound sources or change scheduling behavior.

## Approaches

- **Chosen: three compact selectable cards.** Matches the app's theme and snooze options while keeping all choices visible. Show the selected sound or file name and a labeled preview action below.
- Vertical rows offer more text room but make the reminder form longer.
- A separate picker sheet saves form space but hides the available choices.

## Interaction

Tapping Default selects it immediately. Tapping Device sound or Audio file opens the corresponding Android picker; canceling keeps the previous selection. Successful selection previews the sound and updates the selected card. The current sound remains visible, with a repair warning if a saved audio file is unavailable. Previewing the current sound reports playback errors through the existing message.

## Builder decisions

Keep cards compact enough for narrow phones and let labels wrap when needed. Use accessible selected states and clear tap targets. Keep layout and behavior identical in both placements, with the context-specific default label supplied by Settings.
