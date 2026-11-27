# qurafy_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Build lewat Fastlane

Install sekali per mesin:

```bash
brew install fastlane
fastlane --version
```

Perintah dijalankan apa adanya dari root repo (tanpa `bundle exec`). Fastlane
mencetak peringatan "didn't use bundle exec" — abaikan, plugin sudah terpasang
global; `Gemfile` hanya dipakai fastlane untuk tahu plugin mana yang dimuat.

| Perintah | Hasil | Env |
|---|---|---|
| `fastlane android uat` | AAB UAT | `.env.uat` |
| `fastlane android uat target:apk` | APK UAT | `.env.uat` |
| `fastlane android prod` | AAB prod | `.env.prod` |
| `fastlane android prod target:apk` | APK prod | `.env.prod` |
| `fastlane android uat_distribute` | APK UAT → Firebase App Distribution | `.env.uat` |
| `fastlane android prod_distribute` | APK prod → Firebase App Distribution | `.env.prod` |
| `fastlane android check` | format check + analyze + test | — |
| `fastlane lanes` | tabel lane + opsinya | — |

Semua build `--release --obfuscate`, membaca `.env.<flavor>`, dan menaruh
debug symbols di `build/symbols/<flavor>`.

Cara membagikan build: `docs/android-distribution.md`.
