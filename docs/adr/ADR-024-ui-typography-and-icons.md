# ADR-024: Offline UI Typography and Vector Icon Pack

- **Status:** Accepted
- **Date:** 2026-12-15
- **Supersedes:** —

## Context

The foundation design system used Noto Sans and default Material Icons across all screens. While readable, the default icon mix (outlined, rounded, sharp) and neutral body face gave the application a generic, minimal feel that lacked the visual clarity and scannability expected of an enterprise merchant ledger.

Smart Khata is strictly offline-first with no `INTERNET` permission in release builds (Rule 14). Any typography or iconography upgrade must be 100% bundled offline with permissive open licensing and zero additional Android permissions.

## Decision

1. **Primary Display & UI Typeface:** Bundle static **Plus Jakarta Sans** weights (`400`, `500`, `600`, `700`, `800`, SIL Open Font License 1.1) in `assets/fonts/`, with `['NotoSansTelugu', 'NotoSans']` as `fontFamilyFallback` so Telugu script and currency symbols (`₹`, `−`) render cleanly at every weight and at 2x system text scaling.
2. **Vector Icon Pack:** Add `lucide_icons_flutter` (`^4.0.5`, ISC license) as a pure-Dart bundled icon-font dependency and centralize all semantic business icons in `lib/core/theme/app_icons.dart`.

## Consequences

- Zero network calls and zero new Android manifest permissions.
- APK size increases modestly (~320 KB for static font weights + Lucide icon font).
- Consistent 1.75px stroke iconography and sharper tabular financial numerals across light, dark, English, and Telugu modes.
