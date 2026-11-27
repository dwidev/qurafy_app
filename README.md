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
bundle install          # plugin App Distribution menuntut bundler
bundle exec fastlane --version
```

Semua perintah dijalankan dari root repo dengan `bundle exec`. Kalau `bundle`
menunjuk Ruby lama (gejala: `Bundler::PermissionError` atau bundler version
mismatch), pakai path eksplisit: `/opt/homebrew/bin/bundle exec fastlane …`.

| Perintah | Hasil | Env |
|---|---|---|
| `bundle exec fastlane android uat` | AAB UAT | `.env.uat` |
| `bundle exec fastlane android uat target:apk` | APK UAT | `.env.uat` |
| `bundle exec fastlane android prod` | AAB prod | `.env.prod` |
| `bundle exec fastlane android prod target:apk` | APK prod | `.env.prod` |
| `bundle exec fastlane android uat_distribute` | APK UAT → Firebase App Distribution | `.env.uat` |
| `bundle exec fastlane android prod_distribute` | APK prod → Firebase App Distribution | `.env.prod` |
| `bundle exec fastlane android check` | format check + analyze + test | — |
| `bundle exec fastlane lanes` | tabel lane + opsinya | — |

Semua build `--release --obfuscate`, membaca `.env.<flavor>`, dan menaruh
debug symbols di `build/symbols/<flavor>`.

Cara membagikan build: `docs/android-distribution.md`.
