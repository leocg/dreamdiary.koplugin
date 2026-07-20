# Contributing to Dream Diary

Dream Diary is in early v0.1 development. Please discuss large product or storage changes before implementing them so the capture-first, offline scope remains stable.

## Local development

1. Use a KOReader v2026.03-compatible checkout.
2. Symlink `dreamdiary.koplugin` into the checkout's user plugin directory.
3. Restart KOReader after plugin metadata or loading changes.
4. Run Lua syntax checks before opening the emulator.
5. Test in both File Manager and Reader contexts.

Run the project specs through KOReader's own test environment:

```sh
cd /path/to/koreader
./kodev test --busted front /path/to/koreader-dream-diary/spec
```

SQLite specs intentionally share one test file because KOReader's lazy Busted loader must not recreate the same FFI metatype in isolated file environments.

The current development checkout used by the maintainer is intentionally separate from this repository. Do not commit emulator state, personal dreams, databases, API keys, or internal `_private/` documents.

## Product constraints

- The dream body is the only required capture field.
- Recording must stay available without a PIN gate in `History only` mode.
- Features disabled in Settings must not add capture friction.
- v0.1 remains local and performs no runtime network requests.
- PIN protection must never be described as database encryption.

## Translations

English strings are the source. Translation catalogs will use Gettext POT/PO, beginning with Brazilian Portuguese. A community translation service will be introduced after the v0.1 strings stabilize.

## License

By contributing, you agree that your contribution is licensed under AGPL-3.0.
