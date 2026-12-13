# Sound Choices UI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make sound choice selection clear and visually consistent in both Android screens.

**Architecture:** Update the shared `SoundPickerControls` widget; both callers already provide state and callbacks. Preserve the picker service and sound model. The control shows three selectable cards, a current selection summary, and a labeled preview action.

**Tech Stack:** Flutter, Dart, existing Material theme and ARB localization.

**Spec:** `docs/superpowers/specs/2026-12-10-sound-choices-ui-design.md`

## Global Constraints

- Preserve current picker, preview, cancellation, persistence, and missing-file behavior.
- Support English and Arabic and narrow phones.
- Do not alter unrelated uncommitted work.

## Review Focus

- Canceled picker keeps the previous selected card.
- Long file names remain readable without overflowing.
- Settings uses its `system` default label while the form uses `defaultSound`.
- A missing file keeps its selected state and warning.
- Preview error still shows the existing message.

### Task 1: Shared Sound Choices

**Files:**
- Modify: `lib/features/notifications/presentation/widgets/sound_picker_controls.dart`
- Modify: `test/features/notifications/sound_selection_test.dart`
- Modify: `l10n/app_en.arb`, `l10n/app_ar.arb` only if new copy is needed

**Interfaces:** Preserve `SoundPickerControls` constructor and `AndroidSoundPicker` methods.

- [x] Write widget tests asserting three selectable cards, current selection summary, labeled preview, context-specific default label, canceled picker, and long file name layout.
- [x] Run `flutter test test/features/notifications/sound_selection_test.dart` and confirm the new assertions fail on the old UI.
- [x] Implement the cards with selected semantics, theme-aligned styling, and the current selection summary. Reuse existing localized strings where possible.
- [x] Run focused tests and then `flutter test`.
- [x] Run `dart format` and `flutter analyze` on changed Dart files.
