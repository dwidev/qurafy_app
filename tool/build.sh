#!/usr/bin/env bash
# Pembungkus terminal untuk lane fastlane `build`.
#
#   ./tool/build.sh                 # pilih flavor & target lewat menu
#   ./tool/build.sh uat apk         # langsung tanpa menu
#   ./tool/build.sh prod            # flavor saja, target ditanya
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  cat <<'EOF'
Pakai: ./tool/build.sh [uat|prod] [apk|appbundle]

Tanpa argumen: menu interaktif.
Contoh:
  ./tool/build.sh uat apk
  ./tool/build.sh prod appbundle
EOF
}

pick() {
  local prompt=$1
  shift
  local choice
  select choice in "$@"; do
    if [ -n "${choice:-}" ]; then
      printf '%s' "$choice"
      return
    fi
  done
}

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

flavor=${1:-}
target=${2:-}

if [ -z "$flavor" ]; then
  flavor=$(pick "Flavor" uat prod) || fail "tidak ada pilihan"
fi
if [ -z "$target" ]; then
  target=$(pick "Target" apk appbundle) || fail "tidak ada pilihan"
fi

case "$flavor" in
  uat | prod) ;;
  *) fail "flavor tidak dikenal: $flavor (pakai uat atau prod)" ;;
esac

case "$target" in
  apk | appbundle) ;;
  *) fail "target tidak dikenal: $target (pakai apk atau appbundle)" ;;
esac

command -v fastlane >/dev/null 2>&1 ||
  fail "fastlane belum terpasang. Jalankan: brew install fastlane"

exec fastlane android build flavor:"$flavor" target:"$target"
