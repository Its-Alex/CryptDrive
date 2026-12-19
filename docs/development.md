# Development

Everything is pinned in [`mise.toml`](../mise.toml): run `mise install` once.

## Architecture

```
Flutter UI (app/, Riverpod)
  └─ Dart FFI (app/packages/cryptdrive_native)
      └─ thin Go wrapper (native/, RSAF-style)
          └─ rclone librclone/librclone + backend/all  (Drive API + crypt)
```

The native library exposes the same C symbols on every platform:

| Symbol | Purpose |
|--------|---------|
| `CryptDriveInitialize(configPath)` | Start rclone with its config file in app-private storage |
| `CryptDriveSetConfigPassword(password)` | Key of the encrypted `rclone.conf`; fails on a wrong password |
| `RcloneRPC(method, inputJson)` | Any [rc method](https://rclone.org/rc/), plus `cryptdrive/authorize`, `cryptdrive/importconfig`, `cryptdrive/exportconfig` |
| `RcloneFreeString(str)` | Free strings returned above |
| `RcloneFinalize()` | Stop running jobs, then finalize |

## Native library

| Command | Output (inside the plugin, git-ignored) | Where |
|---------|------------------------------------------|-------|
| `mise run native:linux` | `linux/lib/libcryptdrive.so` | Linux |
| `mise run native:android` (or `native/build.sh android x86_64`) | `android/src/main/jniLibs/<abi>/libcryptdrive.so` | Linux/macOS with the NDK |
| `native/build.sh windows-x64` | `windows/lib/cryptdrive.dll` | Windows with MinGW gcc |
| `mise run native:macos` | `macos/Libraries/libcryptdrive.dylib` (universal) | macOS |
| `mise run native:web` | `app/web/cryptdrive/cryptdrive.wasm` + `wasm_exec.js` (GOOS=js) | anywhere |

They are plain `go build -buildmode=c-shared` commands; see
[`native/build.sh`](../native/build.sh).

## Tests

| Command | What it covers |
|---------|----------------|
| `mise run lint` | Every linter the Lint workflow runs: `gofmt`, `go vet`, `dart format`, `flutter analyze`, `shellcheck`, `actionlint`, `zizmor` |
| `mise run test:native` | Go: encrypted round-trip over a local remote, config encryption on disk, wrong password, import/export (plain and encrypted `rclone.conf`), in-process OAuth up to Google's consent redirect, job shutdown |
| `mise run test:app` | Dart: FFI wrapper unit tests, and the core round-trip (encrypt → upload → list → download → decrypt, CRUD, preview, config export) against a local crypt remote, including the **rclone CLI** reading and writing the same vault |
| `tools/linux-headless.sh flutter test integration_test/app_flow_test.dart -d linux` (in `app/`) | The app's UI flow on the Linux desktop with a real Secret Service, without a display |
| `mise exec -- tools/android-integration-test.sh` | The same flow on an Android emulator |
| `mise run test:web-engine` | The browser engine (WebAssembly) under Node: crypt round-trip, ranged reads, config encryption and unlock |
| `CHROME=… CHROMEDRIVER=… tools/web-integration-test.sh` | The app flow in headless Chrome with the engine in a Web Worker |
| `mise exec -- tools/cross-device-check.sh` | MVP acceptance check: the phone creates a vault and uploads a photo; the Linux app and the rclone CLI open it |

`tools/linux-headless.sh` runs any command with a throwaway Weston
(headless) compositor and a throwaway Secret Service
([pass-secret-service](https://github.com/grimsteel/pass-secret-service)), so
it needs neither a desktop session nor root.

## Performance logs

`perfLog` (`app/lib/src/core/perf_log.dart`) stamps each timing with its
wall-clock time. Debug and profile builds print them; release builds print
nothing unless built with `--dart-define=CRYPTDRIVE_PERF_LOG=true`, which is
how a slow start gets diagnosed on someone else's machine.

```sh
cd app && flutter build linux --release --dart-define=CRYPTDRIVE_PERF_LOG=true
```

## App icon

The icon of every platform is generated from two masters in `tools/icon`:
`rounded.png` (the tile on a transparent canvas) and `square.png` (the same
artwork edge to edge, for Android's adaptive icon and the maskable web
icons, which cut their own shape). After changing a master:

```sh
mise run icons   # needs ImageMagick 7
```

## Packaging

| Target | Command |
|--------|---------|
| AppImage | `cd app && flutter build linux --release && ../tools/package-appimage.sh` |
| APK | `cd app && flutter build apk --release` |
| Web | `cd app && flutter build web --release --no-web-resources-cdn`, then `docker build -f deploy/web/Dockerfile --build-context site=app/build/web deploy/web` (local runs must stay on `http://localhost:8080`, see [web.md](web.md#local-development)) |
| Windows installer | `cd app && flutter build windows --release`, then `iscc /DAppVersion=<version> tools\windows-installer.iss` ([Inno Setup](https://jrsoftware.org/isinfo.php) 6, on Windows) |
| macOS app | `cd app && flutter build macos --release` (on macOS; not built in CI, untested) |

CI (`.github/workflows/ci.yml`) builds the AppImage, the APK, the web app and
the Windows installer; the Windows job is experimental and never blocks.
