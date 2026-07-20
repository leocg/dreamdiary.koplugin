# Security and privacy

Dream Diary stores highly personal text. Security and privacy regressions are treated as release blockers.

## Reporting a vulnerability

Do not post dream contents, PINs, API keys, database files, device paths, or other sensitive data in a public issue. Use [GitHub's private vulnerability reporting](https://github.com/leocg/dreamdiary.koplugin/security/advisories/new) or contact the maintainer privately.

## v0.1 security boundary

- Dream data stays local and the plugin performs no runtime network requests.
- Optional PIN protection gates KOReader user-interface routes.
- The PIN is not database encryption.
- Direct filesystem access through USB, SSH, backups, or another plugin may expose the SQLite database.
- `History only` mode must never render saved dream content before unlock, while keeping new-dream capture ungated.
- Secrets and real dream fixtures must never be committed or included in release archives.

Database encryption, cloud synchronization, and AI provider credentials require separate threat models before those features can ship.
