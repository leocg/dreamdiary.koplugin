# Dream Diary for KOReader

[Leia em Português](README.pt-BR.md)

Dream Diary is a local, offline-first dream journal for KOReader. Its main goal is simple: let you wake up, open one action, and start writing before the dream fades.

> Development status: v0.1 is under active development. The current DD-P01 scaffold can be loaded by KOReader, but dream capture and storage are not implemented yet.

## Planned v0.1 features

- Fast, full-screen dream capture with the body focused first.
- Local SQLite storage with no account, telemetry, or runtime network requests.
- Dashboard, paginated history, dream details, editing, and confirmed deletion.
- Optional Title and Mood fields, disabled by default.
- Three dream-date modes: wake-up date, sleep date, or record date.
- English and Brazilian Portuguese, with automatic language detection and English fallback.
- KOReader menu, gesture/keyboard actions, and SimpleUI Quick Action support.
- Optional PIN protection with three levels:
  - **Off:** no PIN.
  - **History only:** recording stays instant; saved dreams and history require the PIN.
  - **Full protection:** the PIN is also required before recording.

## Capture-first privacy

In **History only** mode, `Record a dream` never has a PIN gate. A locked dashboard will not show titles, moods, excerpts, or recent entries; it will only offer recording and a neutral action to unlock the history.

PIN protection is a privacy barrier inside KOReader. It does not encrypt the SQLite database or backups. Someone with direct filesystem access through USB or SSH may still read the data. Database encryption is outside the v0.1 scope.

## Compatibility

The first release target is a Kindle Paperwhite 12 Signature running KOReader v2026.03 or a compatible newer version. The implementation will avoid device-specific checks so support can expand to other Kindle, Kobo, PocketBook, Android, and desktop devices after real testing.

The KOReader emulator validates layout and logic, not e-ink refresh, physical touch, power management, KUAL, MTP, or Kindle firmware behavior. A physical Paperwhite test is required before v0.1.0 is released.

## Development setup

This repository is designed to be tested against a separate KOReader checkout. Create a symlink from KOReader's development plugin directory to this repository:

```sh
ln -s /path/to/koreader-dream-diary/dreamdiary.koplugin \
  /path/to/koreader/.koreader-dev/plugins/dreamdiary.koplugin
```

Then restart KOReader or its emulator. During DD-P01, selecting **Dream Diary** from the Tools menu displays a scaffold confirmation message.

Project planning and internal development guides are intentionally kept in a gitignored `_private/` directory and are never packaged in releases.

## Installation

There is no end-user release yet. Once v0.1.0 is available, installation will consist of copying `dreamdiary.koplugin` into KOReader's `plugins` directory and restarting KOReader.

## Translations

English is the source and fallback language. Brazilian Portuguese ships with v0.1. The project uses portable Gettext POT/PO files; a Crowdin contribution workflow is planned after the public strings stabilize.

## Roadmap

- **v0.1:** reliable local capture and history.
- **v0.2:** export, backup/restore, search, tags, and broader device validation.
- **v0.3:** calendar and local statistics.
- **v0.4:** opt-in sync adapters.
- **v0.5:** opt-in AI analysis with user-provided API keys and versioned analyst profiles.

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) for the local development workflow and [SECURITY.md](SECURITY.md) for the privacy and vulnerability policy.

## License

Dream Diary is licensed under the [GNU Affero General Public License v3.0](LICENSE).
