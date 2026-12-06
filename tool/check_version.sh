#!/usr/bin/env bash
# Gerbang versi: pubspec.yaml satu-satunya sumber untuk Android dan iOS.
# Dipakai manual, di App CI, dan di workflow build prod.
#
# Batas yang diperiksa: format X.Y.Z+N, kecocokan nama tag, dan versi iOS.
# versionCode tertinggi di Play tidak bisa diperiksa di sini (tanpa Play API);
# itu langkah manual di docs/release-playbook.md.
set -euo pipefail

cd "$(dirname "$0")/.."

fail() { echo "version: $*" >&2; exit 1; }

version="$(sed -n 's/^version: *//p' pubspec.yaml | tr -d '\r')"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]] \
  || fail "pubspec '$version' harus X.Y.Z+N (iOS menolak akhiran seperti -beta di CFBundleShortVersionString)"

# Changelog wajib menyebut versi yang sama. Tag tanpa entri changelog berarti
# rilis yang tidak bisa dijelaskan ke pengguna, dan itu baru ketahuan setelah
# artifact terlanjur dibangun.
grep -q "^## \[${version}\]" CHANGELOG.md \
  || fail "CHANGELOG.md belum punya bagian ## [${version}]"

tag="$(git describe --tags --exact-match 2>/dev/null || true)"
if [[ -n "$tag" && "v$version" != "$tag" ]]; then
  fail "tag $tag tidak cocok dengan pubspec v$version"
fi

# Satu commit hanya boleh punya satu tag rilis; kalau lebih, git describe bisa
# memilih tag yang salah dan gate ini lolos dengan versi yang keliru.
others="$(git tag --points-at HEAD --list 'v*' | grep -vx "v$version" || true)"
[[ -z "$others" ]] || fail "tag lain di commit ini: $(echo $others) — satu commit satu tag rilis"

# Target aplikasi (Runner + widget iOS) wajib memakai versi dari pubspec.
# RunnerTests sengaja tidak diperiksa: versi test bundle tidak dipakai store.
bad="$(awk '
  /isa = XCBuildConfiguration;/ { app=0; lit=0; next }
  /INFOPLIST_FILE = (Runner|QurafyWidgets)\/Info.plist/ { app=1 }
  /CURRENT_PROJECT_VERSION = [0-9]/ { lit=1 }
  /MARKETING_VERSION = [0-9]/ { lit=1 }
  /^[ \t]*};/ { if (app && lit) print NR; app=0; lit=0 }
' ios/Runner.xcodeproj/project.pbxproj)"
[[ -z "$bad" ]] || fail "versi hardcode di ios/Runner.xcodeproj (baris: $bad)"

echo "version ok: $version${tag:+ (tag $tag)}"
