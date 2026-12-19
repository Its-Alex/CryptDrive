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

See the [full feature list](#features).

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

### Features

**Storage and vaults**

- Google Drive through the Drive API, with your own OAuth client.
- *Local folder* storage instead of Drive (web: *This tab only*, kept in memory until the tab reloads).
- Create a vault in any folder, or open an existing rclone crypt vault, with an optional salt (`password2`).
- File names and folder names are encrypted (rclone crypt `standard` name encryption).
- Import an `rclone.conf`, plain or encrypted with a config password, during setup or from Settings.
- Export the vault's `rclone.conf` to open it with the rclone CLI, RSAF or Round Sync.

**Sign-in**

- *Sign in with Google* in the browser (desktop and Android: rclone's local redirect; web: popup with PKCE).
- Or paste the token printed by `rclone authorize` on another computer.
- Change the OAuth client later from Settings.

**Browsing**

- Breadcrumbs, folders first, then names in alphabetical order.
- Search by name across the whole vault.
- Decrypted image thumbnails (up to 2 MiB, kept in memory only).
- *Recent* tab: the last 50 files opened or uploaded on this device.
- Properties of a file or folder.
- Light and dark theme, following the system. Bottom bar on phones, side rail on wide screens.

**Adding files**

- Upload one or more files from the file picker.
- Drag and drop files and whole folders onto the list (desktop and web), keeping the folder tree.
- Android: share files to CryptDrive from any app.
- New folder.
- Inline progress on each row while files are encrypted and uploaded.

**Using files**

- Open with the system's app (desktop and Android). Web: images, video, audio, PDF and plain text open in a new tab, other types download.
- Preview text, JSON and images (up to 2 MiB) without leaving the app.
- Share through the system share sheet (Android, Windows, macOS).
- Save a decrypted copy of a file.
- Download a whole folder: as a folder tree (desktop) or as one zip (Android).
- Decrypted copies handed to other apps are wiped on start and on exit.

**Organising**

- Rename, move, copy, cut and paste files and folders.
- Undo and redo moves and copies.
- Delete, with a confirmation.
- Select several items: click the icon, Ctrl/⌘-click, Shift-click a range, long-press and drag on touch. Then move, delete, share or save them all at once.
- Swipe actions on rows: pick the left and right action in Settings (delete, rename, move, share, save a decrypted copy, preview, or none).

**Keyboard**

- Google Drive's keyboard shortcuts: open, rename, move, copy, cut, paste, delete, undo and redo, preview, select, navigate, search, refresh, new folder, upload and more.
- Type the first letters of a name to jump to it.
- `Ctrl`/`⌘`+`/` lists every shortcut.

**Security and privacy**

- Encryption and decryption run on your device, in browsers too (WebAssembly in a Web Worker).
- The app's rclone configuration (Drive token, vault password) is encrypted with a random key kept in the system keystore. On the web, it is encrypted with a password you type, asked once per tab.
- Web: *Lock* asks for that password again; *Forget this browser* erases everything the browser kept.
- No telemetry and no server of its own: the app talks to Google directly.
- Android: excluded from device backups.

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
