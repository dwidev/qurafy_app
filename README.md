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

Lalu dari root repo:

```bash
./tool/build.sh                 # menu interaktif: pilih flavor & target
./tool/build.sh uat apk         # langsung
./tool/build.sh prod appbundle

fastlane android build flavor:uat target:apk   # lane mentah
fastlane android check                         # format, analyze, test
fastlane lanes                                 # daftar lane + opsinya
```

`build` selalu `--release --obfuscate`, membaca `.env.<flavor>`, dan menaruh
debug symbols di `build/symbols/<flavor>`.
