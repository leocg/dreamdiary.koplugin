# Dream Diary for KOReader

[Leia em Português](README.pt-BR.md)

Dream Diary is a local, offline-first dream journal for KOReader. Its main goal is simple: let you wake up, open one action, and start writing before the dream fades.

> Release status: v0.1.0 is complete. Automated QA passed in the KOReader emulator, and the release flow was accepted on the target Paperwhite after physical keyboard, touch, persistence, privacy, and integration testing.

The plugin is pinned directly in KOReader's **Tools** menu, after BookOrbit when it is installed or after Calibre otherwise. Opening `More tools` is not required.

## v0.1 features

- Fast, full-screen dream capture with the body focused first. *(Implemented in DD-P03.)*
- Local SQLite storage with no account, telemetry, or runtime network requests.
- Dashboard, paginated history, dream details, body/date editing, and confirmed deletion. *(Implemented in DD-P04.)*
- Optional Title and Mood fields, disabled by default. *(Implemented in DD-P05.)*
- Three dream-date modes: wake-up date, sleep date, or record date. *(Implemented in DD-P05.)*
- English and Brazilian Portuguese, with automatic language detection and English fallback. *(Implemented in DD-P05.)*
- KOReader menu, gesture/keyboard actions, and SimpleUI Quick Action support. *(Validated in DD-P06, including startup without SimpleUI.)*
- Optional PIN protection with three levels. *(Implemented in DD-P05.)*
  - **Off:** no PIN.
  - **History only:** recording stays instant; saved dreams and history require the PIN.
  - **Full protection:** the PIN is also required before recording.

## Screenshots

Physical validation was completed on a Paperwhite using fictional data. Public screenshots are not bundled with v0.1.0; they will only be added from a sanitized fixture session that cannot expose private journal content. Emulator captures are intentionally not presented as evidence of e-ink refresh, touch behavior, or final device typography.

## Privacy and PIN

In **History only** mode, `Record a dream` never has a PIN gate. A locked dashboard will not show titles, moods, excerpts, or recent entries; it will only offer recording and a neutral action to unlock the history.

PIN protection is a privacy barrier inside KOReader. It does not encrypt the SQLite database or backups. Someone with direct filesystem access through USB or SSH may still read the data. Database encryption is outside the v0.1 scope.

## Compatibility

The first release target is a Kindle Paperwhite 12 Signature running KOReader v2026.03 or a compatible newer version. v0.1.0 completed physical acceptance on the target Paperwhite. The implementation avoids device-specific checks so support can expand to other Kindle, Kobo, PocketBook, Android, and desktop devices after real testing.

The KOReader emulator validates layout and logic, not e-ink refresh, physical touch, power management, KUAL, MTP, or Kindle firmware behavior. These physical checks were completed for v0.1.0 on the target Paperwhite; other models remain unverified until tested.

## Installation

For the v0.1.0 release package:

1. Extract `koreader-dream-diary-v0.1.0.zip`.
2. Copy the resulting `dreamdiary.koplugin` directory into KOReader's `plugins` directory.
3. Confirm the final path is `<KOReader>/plugins/dreamdiary.koplugin/main.lua`, without an extra nested directory.
4. Restart KOReader. Dream Diary should appear directly in **Tools**.

Upgrading preserves `dreamdiary.sqlite3` and `dreamdiary_settings.lua`, because user data is stored outside the plugin directory. Back up both files before replacing the plugin.

## Usage

Open **Tools → Dream Diary** for the dashboard. `Record a dream` opens the editor with the body focused first. Recent entries open directly; `All dreams` shows the complete paginated history.

The editor hides its keyboard while Title, Mood, date, confirmation, and warning dialogs are open. Use `Hide keyboard` / `Show keyboard` to control it manually without leaving the draft.

Two general KOReader actions are available for gestures and SimpleUI system actions: `Dream Diary: Dashboard` and `Dream Diary: Add new`. The second action bypasses the dashboard for the shortest capture flow.

Open `Settings` at the bottom of the dashboard to configure optional Title and Mood fields, date assignment, the night boundary, PIN protection, and interface language.

## Backup and restore

Dream Diary stores data in KOReader's data directory:

- `dreamdiary.sqlite3`: dreams and schema version;
- `dreamdiary_settings.lua`: preferences and the derived PIN record.

On Kindle this is normally the KOReader directory, commonly `/mnt/us/koreader/`. The exact location follows KOReader's own data directory.

For a consistent manual backup, fully exit KOReader before copying both files. To restore, exit KOReader, replace both files in the same data directory, and then restart. The PIN protects only the plugin interface: the database and backup copies are not encrypted.

## Troubleshooting

- **Plugin is missing:** confirm the path ends in `plugins/dreamdiary.koplugin/main.lua`, then restart KOReader and check plugin management.
- **Virtual keyboard is hidden on macOS:** enable **KOReader Settings → Keyboard → Show virtual keyboard** or use **Shift + Home** while a text field is focused.
- **Unexpected language:** select Automatic, English, or Português (Brasil) in Dream Diary settings. Automatic follows a Portuguese KOReader locale and otherwise uses English.
- **Startup or storage error:** keep the database files untouched, restart KOReader, and inspect `crash.log` in KOReader's data directory before restoring a backup.
- **Forgotten PIN:** v0.1 has no recovery mechanism inside the plugin. Replacing `dreamdiary_settings.lua` with a known backup restores its settings; deleting it resets preferences and PIN but does not delete `dreamdiary.sqlite3`.

## Development setup

This repository is designed to be tested against a separate KOReader checkout. Create a symlink from KOReader's development plugin directory to this repository:

```sh
ln -s /path/to/koreader-dream-diary/dreamdiary.koplugin \
  /path/to/koreader/.koreader-dev/plugins/dreamdiary.koplugin
```

Then restart KOReader or its emulator. The two Dispatcher actions and the complete interface are available without SimpleUI; SimpleUI only consumes the optional general actions.

The macOS SDL emulator identifies the host keyboard as a physical keyboard, so KOReader hides its virtual keyboard by default. To test the on-screen keyboard, enable **KOReader Settings → Keyboard → Show virtual keyboard**; while a text field is focused, **Shift + Home** also toggles it temporarily. The v0.1.0 flow was also verified on a physical Paperwhite; future UI changes should repeat that device-level check.

Run the automated suite through the KOReader checkout so it uses the same LuaJIT and SQLite library as the plugin:

```sh
cd /path/to/koreader
./kodev test --busted front /path/to/koreader-dream-diary/spec
```

On macOS, make sure GNU `getopt` is ahead of `/usr/bin/getopt` in `PATH`, as required by KOReader's test runner.

Project planning and internal development guides are intentionally kept in a gitignored `_private/` directory and are never packaged in releases.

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
