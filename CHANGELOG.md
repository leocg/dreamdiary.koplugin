# Changelog

All notable changes to Dream Diary will be documented in this file.

The project follows [Semantic Versioning](https://semver.org/).

## Unreleased

## 0.1.0 - 2026-07-20

### Added

- Initial project scaffold.
- Minimal KOReader plugin registration in File Manager and Reader contexts.
- English and Brazilian Portuguese project documentation.
- AGPL-3.0 licensing and initial contribution/security guidance.
- SQLite schema version 1 with idempotent migrations.
- Transactional dream create, list, get, update, and delete operations.
- Wake-date, sleep-date, and record-date calculation with a configurable night boundary.
- KOReader-native automated tests for storage, domain rules, Unicode, pagination, rollback, and menu ordering.
- Full-screen multiline capture with immediate keyboard focus.
- Safe draft discard confirmation and draft-preserving validation/storage errors.
- Stable direct-capture Dispatcher action for gesture and launcher integration.
- Automated capture tests covering success, validation, storage failure, cancellation, and Dispatcher registration.
- Native dashboard with a dominant capture action and up to five recent dreams.
- Paginated full history that loads summary-only records in bounded database batches.
- Scrollable dream detail with effective date, recorded time, optional mood, and complete body.
- Body and effective-date editing with the native KOReader date picker.
- Identifiable delete confirmation, list long-press actions, and automatic surface refresh after CRUD.
- Automated UI tests for empty/populated states, fallback labels, batching, detail actions, editing, and deletion.
- Separate `Dream Diary: Dashboard` and `Dream Diary: Add new` Dispatcher actions.
- Persistent preferences stored separately from the dream database.
- Optional Title and five-label Mood capture, both disabled by default.
- Runtime-selectable wake-up, sleep, and record date assignment with a configurable night boundary.
- Isolated English/Brazilian Portuguese Gettext catalogs with automatic locale detection and English fallback.
- Salted PBKDF2 PIN derivation, persistent progressive throttling, and session relocking.
- Off, History only, and Full protection modes, including a non-querying locked dashboard in History only.
- Native Dream Diary settings, numeric PIN keypad, PIN limitation warning, and automated preference/security/i18n coverage.
- Validation of the shared Dispatcher contract used by gestures and SimpleUI Quick Actions.
- Isolated Reader and File Manager startup verification with Dream Diary installed and SimpleUI absent.
- A translated Hide/Show keyboard control in the full-screen capture editor.

### Changed

- The repository root and release archive now follow the community `dreamdiary.koplugin` convention.
- Dream Diary now appears directly in Tools, after BookOrbit when available or after Calibre otherwise.
- Selecting Dream Diary now opens the capture editor directly instead of a development notice.
- Selecting Dream Diary now opens the dashboard; the general record action still opens capture directly.
- Long-press actions now work from both dashboard recents and the complete history through explicit item hold callbacks.
- Capture now suspends its keyboard before opening Title, Mood, date, confirmation, or validation overlays and restores the user's previous keyboard state after they close.

### Fixed

- Title and Mood labels now retain their updated values when restoring the keyboard rebuilds the capture editor.
