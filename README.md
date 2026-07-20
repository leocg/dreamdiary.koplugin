# Dream Diary for KOReader

[Leia em Português](README.pt-BR.md)

Dream Diary is a local, offline-first dream journal for KOReader. Its main goal is simple: let you wake up, open one action, and start writing before the dream fades.

> Development status: v0.1 is under active development. DD-P05 adds persistent preferences, optional Title and Mood, configurable date assignment, English/Brazilian Portuguese runtime localization, and the three PIN protection modes. Device-level manual acceptance is still pending.

The plugin is pinned directly in KOReader's **Tools** menu, after BookOrbit when it is installed or after Calibre otherwise. Opening `More tools` is not required.

## Planned v0.1 features

- Fast, full-screen dream capture with the body focused first. *(Implemented in DD-P03.)*
- Local SQLite storage with no account, telemetry, or runtime network requests.
- Dashboard, paginated history, dream details, body/date editing, and confirmed deletion. *(Implemented in DD-P04.)*
- Optional Title and Mood fields, disabled by default. *(Implemented in DD-P05.)*
- Three dream-date modes: wake-up date, sleep date, or record date. *(Implemented in DD-P05.)*
- English and Brazilian Portuguese, with automatic language detection and English fallback. *(Implemented in DD-P05.)*
- KOReader menu, gesture/keyboard actions, and SimpleUI Quick Action support.
- Optional PIN protection with three levels. *(Implemented in DD-P05.)*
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

Then restart KOReader or its emulator. Select **Dream Diary** directly from the first section of the Tools menu to open the dashboard. `Record a dream` is the first and boldest action; it opens the full-screen editor with the keyboard ready. Recent entries can be opened directly, while `All dreams` provides the complete paginated history.

Two general KOReader actions are available for gestures and SimpleUI system actions: `Dream Diary: Dashboard` opens the dashboard, while `Dream Diary: Add new` bypasses it and opens capture directly.

Open `Settings` at the bottom of the Dream Diary dashboard to configure optional fields, dream-date assignment, the night boundary, PIN protection, and language. Title and Mood add no controls to capture while disabled. When enabled, they appear as secondary native actions while the dream body keeps the initial keyboard focus.

The macOS SDL emulator identifies the host keyboard as a physical keyboard, so KOReader hides its virtual keyboard by default. To test the on-screen keyboard, enable **KOReader Settings → Keyboard → Show virtual keyboard**; while a text field is focused, **Shift + Home** also toggles it temporarily. A physical Kindle test is still required for real touch, e-ink refresh, and device keyboard behavior before release.

Run the automated suite through the KOReader checkout so it uses the same LuaJIT and SQLite library as the plugin:

```sh
cd /path/to/koreader
./kodev test --busted front /path/to/koreader-dream-diary/spec
```

On macOS, make sure GNU `getopt` is ahead of `/usr/bin/getopt` in `PATH`, as required by KOReader's test runner.

Project planning and internal development guides are intentionally kept in a gitignored `_private/` directory and are never packaged in releases.

## Installation

There is no end-user release yet. Once v0.1.0 is available, installation will consist of copying `dreamdiary.koplugin` into KOReader's `plugins` directory and restarting KOReader.

## Translations

English is the source and fallback language. Brazilian Portuguese ships with v0.1. The project uses an isolated Gettext catalog at `dreamdiary.koplugin/locale`, so changing the plugin language does not replace KOReader's global translations. Automatic follows Brazilian Portuguese when KOReader uses a Portuguese locale and otherwise falls back to English. The portable POT/PO files are the contribution source; a Crowdin workflow is planned after the public strings stabilize.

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
