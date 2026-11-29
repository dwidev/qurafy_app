fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android uat

```sh
[bundle exec] fastlane android uat
```

Build release UAT. Default appbundle; tambah target:apk untuk APK.

### android prod

```sh
[bundle exec] fastlane android prod
```

Build release prod. Default appbundle; tambah target:apk untuk APK.

### android uat_distribute

```sh
[bundle exec] fastlane android uat_distribute
```

Build APK UAT lalu unggah ke Firebase App Distribution. Opsi: groups (default testers), notes (default commit terakhir).

### android prod_distribute

```sh
[bundle exec] fastlane android prod_distribute
```

Build APK prod lalu unggah ke Firebase App Distribution. Opsi: groups (default testers), notes (default commit terakhir).

### android check

```sh
[bundle exec] fastlane android check
```

Format check, analyze, dan unit test.

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
