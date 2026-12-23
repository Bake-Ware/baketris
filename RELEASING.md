# Releasing

The version is kept in one place: `config/version` in `project.godot`. Everything else follows it: the
Deck/Linux `VERSION` file, the Windows exe's version info, the macOS and iOS bundle versions, the Android version
name, and the Android version code (`major * 10000 + minor * 100 + patch`: 1.7.0 is 10700).

## Making a release

1. Add the version's changes under `## <version>` at the top of `CHANGELOG.md` (they become the release notes).
2. `GODOT=/path/to/godot-4.7.1 tools/release.sh 1.7.0`. It sets the version if it is not set yet, runs the headless
   tests (`tools/test.sh`), builds every target this machine can, and writes `dist/1.7.0/` with
   `baketris-1.7.0-<target>.<ext>` and `SHA256SUMS`. Try the builds.
   Before that, every release's themes run once under a phone's limits: `tools/phone.sh OUT` (needs a display server's worth of a GPU, sway, and
   Vulkan's profiles layer: the package `vulkan-profiles`, installed or unpacked, see `tools/headless.sh`). It fails if the engine refuses a
   shader there; look at its pictures too, a refused one leaves things in one blank colour. `tests/test_shaders.gd` counts the same on every push.
3. Commit, then tag and push: `git tag v1.7.0 && git push origin main v1.7.0`.
4. The Release workflow builds everything again from the tag and attaches it to the GitHub Release
   `v1.7.0`: `deck.tar.gz`, `linux-x86_64.tar.gz`, `windows-x86_64.zip`, `macos.zip`, `android.apk` (and
   `ios-unsigned.ipa`, see below). A tag that does not match `project.godot` fails the build.
5. The download page (`site/`) points at the new files: copy them to the server beside it. Its footage comes from
   `tools/record.sh` and `tools/encode_site.sh`, its small pictures from `tests/look.gd` and `tools/site_stills.py`; then
   `python3 site/build.py` and `python3 site/check.py`.

6. The song library is served beside the game, at `/midi/`: `python3 -I tools/library/collect.py` gathers the pieces (hours; it keeps what it
   has), `python3 -I tools/library/build.py scratch/midi/library` writes `dist/midi/` and the game's own copy in `audio/library/`. Names
   are taken from what is in the files, so old games go on finding theirs: add to the folder on the server, never clear it.

After any change to `audio/voices.txt`, `audio/styles.txt`, `audio/songs` or `native/src` that changes a sound: `tools/make_levels.sh`.

## A preview

`tools/preview.sh` builds a Deck archive, an APK and a browser version into `dist/next/` that install **beside** the
released game: "Baketris Next", `systems.bake.baketris3d.next`, `~/Games/BaketrisNext`, its own saves (`baketris-next`; in a
browser its own database and cache, so it can be served from the same address, say at `/next/`). The builds carry the
feature `next`; the `.next` lines in `project.godot` are its name, version and user folder, and do nothing in any other
build.

CI (`.github/workflows/ci.yml`) runs `tools/test.sh` on every push. It plays the browser version too, but not
its song search: the library's files are not in the repository. Before a release run that here, on the final build:
`node tests/web_smoke.mjs dist/web --gpu --part=songs` (`python3 tests/web_serve.py` serves `dist/midi/` beside the game); the other parts
are `packs` (with `--then=cached`), `game`, `table`, `music`, `input` and `saves1` (with `--then=saves2`).

## Secrets

None is needed: without them everything still builds, unsigned or debug-signed. Set them under the repository's
Settings > Secrets and variables > Actions.

| Secret | What |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the release keystore, `base64 -w0 my.keystore` |
| `ANDROID_KEYSTORE_USER` | its key alias |
| `ANDROID_KEYSTORE_PASSWORD` | its password (the store's and the key's) |

Without the Android ones the APK is signed with a debug key made for that run. Android only installs an update
over an app signed with the same key, so for phones that already have Baketris, set these to the keystore that
signed it.

## iOS

`packaging/build_ios.sh` exports the Xcode project into `build/ios` on any OS; on a Mac with Xcode it also builds
`baketris-<version>-ios-unsigned.ipa` (unsigned: it does not install as it is; sideloading tools or a re-sign can
use it). The Release workflow makes that one on a macOS runner for every tag and attaches it to the release.

A signed build goes to TestFlight only when all of these secrets are set (without them that step says so and
is skipped):

| Secret | What |
|---|---|
| `APPLE_TEAM_ID` | the Apple Developer team ID (10 characters) |
| `IOS_CERT_P12_BASE64` | an Apple Distribution certificate with its private key, exported as .p12, `base64 -i cert.p12` |
| `IOS_CERT_PASSWORD` | that .p12's password |
| `IOS_PROFILE_BASE64` | an App Store provisioning profile for `systems.bake.baketris3d`, `base64 -i profile.mobileprovision` |
| `ASC_KEY_ID` | an App Store Connect API key's ID (Users and Access > Integrations), role App Manager or Developer |
| `ASC_ISSUER_ID` | its issuer ID |
| `ASC_KEY_P8_BASE64` | the key's AuthKey_<id>.p8, `base64 -i AuthKey_XXXX.p8` |

The app must exist in App Store Connect with that bundle ID first. Each upload's build number is the workflow
run's number.

The keystore and its password never go in the repository: locally they are in `.godot/export_credentials.cfg`
(ignored by git); `*.keystore`, `*.jks`, `*.p12` and `*.mobileprovision` are ignored too.
