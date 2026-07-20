#!/usr/bin/env bash
set -euo pipefail

version="${1:-0.1.0}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"
archive_name="dreamdiary.koplugin-v${version}.zip"
dist_dir="${repo_root}/dist"
archive_path="${dist_dir}/${archive_name}"

metadata_version="$(sed -n 's/^[[:space:]]*version = "\([^"]*\)",/\1/p' "${repo_root}/_meta.lua")"
if [[ "${metadata_version}" != "${version}" ]]; then
    printf 'Version mismatch: requested %s, plugin metadata is %s\n' "${version}" "${metadata_version}" >&2
    exit 2
fi

mkdir -p "${dist_dir}"
git -C "${repo_root}" archive \
    --format=zip \
    --prefix=dreamdiary.koplugin/ \
    --output="${archive_path}" \
    HEAD \
    LICENSE \
    _meta.lua \
    main.lua \
    i18n.lua \
    core \
    integration \
    locale \
    security \
    storage \
    ui

archive_entries="$(unzip -Z1 "${archive_path}")"
while IFS= read -r entry; do
    case "${entry}" in
        dreamdiary.koplugin/*) ;;
        *)
            printf 'Unexpected archive entry: %s\n' "${entry}" >&2
            exit 3
            ;;
    esac
done <<< "${archive_entries}"

for required in LICENSE main.lua _meta.lua storage/database.lua locale/pt_BR/dreamdiary.po; do
    if ! grep -Fxq "dreamdiary.koplugin/${required}" <<< "${archive_entries}"; then
        printf 'Required archive entry is missing: %s\n' "${required}" >&2
        exit 4
    fi
done

(
    cd "${dist_dir}"
    shasum -a 256 "${archive_name}" > "${archive_name}.sha256"
)

printf '%s\n' "${archive_path}"
