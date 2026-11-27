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

```bash
bundle install   # sekali saja

bundle exec fastlane android build flavor:uat target:apk
bundle exec fastlane android build flavor:prod target:appbundle
bundle exec fastlane android check
```

`build` selalu `--release --obfuscate`, membaca `.env.<flavor>`, dan menaruh
debug symbols di `build/symbols/<flavor>`.
