# Changelog

All notable changes to Dream Diary will be documented in this file.

The project follows [Semantic Versioning](https://semver.org/).

## Unreleased

### Added

- DD-P01 project scaffold.
- Minimal KOReader plugin registration in File Manager and Reader contexts.
- English and Brazilian Portuguese project documentation.
- AGPL-3.0 licensing and initial contribution/security guidance.
- DD-P02 SQLite schema version 1 with idempotent migrations.
- Transactional dream create, list, get, update, and delete operations.
- Wake-date, sleep-date, and record-date calculation with a configurable night boundary.
- KOReader-native automated tests for storage, domain rules, Unicode, pagination, rollback, and menu ordering.
- DD-P03 full-screen multiline capture with immediate keyboard focus.
- Safe draft discard confirmation and draft-preserving validation/storage errors.
- General `Dream Diary: Record a dream` Dispatcher action for future gesture and launcher integration.
- Automated capture tests covering success, validation, storage failure, cancellation, and Dispatcher registration.

### Changed

- Dream Diary now appears directly in Tools, after BookOrbit when available or after Calibre otherwise.
- Selecting Dream Diary now opens the capture editor directly instead of a development notice.
