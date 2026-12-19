# CryptDrive

CryptDrive keeps your files on Google Drive **encrypted**. Files are encrypted
on your device before they leave it, and decrypted on your device when you
open them. Google only ever stores ciphertext.

- **Standard format.** Vaults use [rclone crypt](https://rclone.org/crypt/),
  unchanged: the [rclone CLI](https://rclone.org/),
  [RSAF](https://github.com/chenxiaolong/RSAF) and Round Sync open them too.
- **No sync client.** CryptDrive talks to the Drive API directly. No local
  mirror, no FUSE mount.
- **Your own Google OAuth client.** Your Drive is never shared with anyone else's app.

## Supported platforms

| Platform | Status | Download |
|----------|--------|----------|
| Linux x86_64 | Supported | AppImage, tar.gz |
| Android 7+ | Supported | APK (arm64, arm, x86_64) |
| Windows x64 | Experimental | Installer, portable zip |
| Web | Supported | [its-alex.github.io/CryptDrive](https://its-alex.github.io/CryptDrive/), or self-hosted |
| macOS | Not tested | No download: build it from source |
| iOS | **Not supported** | — |

CryptDrive targets **desktop and Android**, plus the web app.
iOS is not supported and there are no plans to support it.

---

The rest of this page follows [Diátaxis](https://diataxis.fr/): a
[tutorial](#tutorial-your-first-vault) to get started,
[how-to guides](#how-to-guides) for specific tasks,
[reference](#reference) to look things up, and an
[explanation](#explanation) of how CryptDrive works.

## Tutorial: your first vault

About ten minutes. You need a Google account.

1. **Download CryptDrive** for your platform from the
   [latest release](https://github.com/Its-Alex/CryptDrive/releases/latest)
   and start it.
2. **Create a Google OAuth client** by following
   [docs/google-oauth-client.md](docs/google-oauth-client.md) (about five
   minutes, done once).
3. **Connect Google Drive**: choose *Google Drive*, paste the client ID and
   secret, then click *Sign in with Google* and accept in your browser.
4. **Create a vault**: choose *New vault*, keep the folder name `CryptDrive`
   and pick a password. Write the password down: nobody can recover it for
   you, not even with Google's help.
5. **Add a file**: drag it onto the list (desktop), or use the *Add* (+) button.
   On Android you can also share a file to CryptDrive from any app.
6. **Check the encryption**: open [drive.google.com](https://drive.google.com):
   the `CryptDrive` folder only holds files with scrambled names.

Now open the file in CryptDrive: it is decrypted on your device, on demand.

## How-to guides

- **Create the Google OAuth client**: [docs/google-oauth-client.md](docs/google-oauth-client.md).
- **Open the same vault on another device**: in CryptDrive, *Settings → Export
  rclone.conf*, then on the other device *Already use rclone? Import an
  rclone.conf* during setup.
- **Open the vault with the rclone CLI**: export `rclone.conf` as above, then
  `rclone --config rclone.conf ls vault:`.
- **Download a whole folder**: open the folder's menu, then *Download decrypted
  folder…* (desktop) or *Download as zip…* (Android).
- **Self-host the web app**: [docs/web.md](docs/web.md).
- **Build, test and package from source**: [docs/development.md](docs/development.md).
- **Run the checks that need a real Google account**: [docs/manual-verification.md](docs/manual-verification.md).
- **Publish a release**: see [Releases](#releases).

## Reference

### Releases

| Channel | When | Where |
|---------|------|-------|
| Release | Each `v*` tag (`git tag -s v0.3.0 && git push origin v0.3.0`) | [Latest release](https://github.com/Its-Alex/CryptDrive/releases/latest) |
| Pre-release `edge` | Each push to `main`, replacing the previous one | [`edge`](https://github.com/Its-Alex/CryptDrive/releases/tag/edge) |

Before tagging, bump `version:` in [app/pubspec.yaml](app/pubspec.yaml).
Both channels ship the same files, and every APK is signed with the same
release key.

### Continuous integration

| Workflow | Runs on | Checks |
|----------|---------|--------|
| [Lint](.github/workflows/lint.yml) | Pushes to `main`, pull requests | `gofmt`, `go vet`, `dart format`, `flutter analyze`, `shellcheck`, `actionlint`, `zizmor` |
| [CI](.github/workflows/ci.yml) | Pushes to `main`, pull requests, tags | Go and Dart tests, app flow on Linux, the Android emulator and headless Chrome, every package, then the release |

Run the same checks locally with `mise run lint` and the `mise run test:*` tasks.

### Repository layout

```
app/                            Flutter app (Riverpod)
app/packages/cryptdrive_native  Dart FFI plugin bundling the native library
native/                         Go wrapper over rclone (shared library, WebAssembly)
deploy/web/                     Container image serving the web app
tools/                          Build, packaging and test scripts
docs/                           Guides
```

### Versions

[rclone v1.76.1](https://github.com/rclone/rclone/releases/tag/v1.76.1),
Flutter 3.47.9 and Go 1.27.3. Every tool is pinned in [mise.toml](mise.toml).

### License

[MIT](LICENSE). rclone is MIT-licensed too. The licenses of everything else
the apps include are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Explanation

### How it works

```
Flutter UI ── Dart FFI ── Go wrapper ── rclone (Drive API + crypt)
```

CryptDrive has no encryption, OAuth or Drive code of its own. A thin Go
wrapper links rclone as a library, and the Flutter app calls it through Dart
FFI. In browsers, the same Go code compiled to WebAssembly runs in a Web
Worker, so the server hosting the web app never sees a key, a token or a file.

### Security model

- File contents and names are encrypted with the vault password before
  upload (rclone crypt: XSalsa20-Poly1305 for contents, EME for names).
- The app's own rclone configuration, which holds your Drive token and the
  vault password, is encrypted with a random key kept in the system keystore
  (desktop and Android) or with a password you type (web).
- Your own OAuth client means no third party can reach your Drive through
  CryptDrive.

### Why rclone crypt

A custom format would lock your files into one app. With rclone crypt, the
vault stays readable by tools that already exist and will outlive this
project.

### Design decisions

Every decision taken while building CryptDrive, and the reason for it, is
listed in [ASSUMPTIONS.md](ASSUMPTIONS.md).
