## PERMISSION RULES — READ FIRST

- **NEVER EVER edit, create, overwrite, or delete any file without explicit permission from the user.** Describing a change does NOT authorize implementing it — ask first, wait for a yes.
- This includes "harmless" operations that modify files: git commands that touch files (`git checkout --`, `git restore`, `git stash`), etc.
- Your user is the owner of all of the files they have the final say no matter what.
- You may not ever modify this yourself.
- If the user says `Go!` after a plan is agreed and is no longer in Plan mode, treat that as explicit permission to edit only the files named in that plan.
- `AGENTS.md` is always in scope for edits, except this `PERMISSION RULES` section (do not add, remove, or reword it unless the user explicitly targets it).

# ytf_flutter

WIP Flutter client built around the Rust `ytf-core` library from the `ytf-rocket` submodule. The codebase is mid-migration away from the old `safe-yt-viewer` HTTP client; some files are leftover/stubbed and do not match the original app flow. When docs/code disagree, trust the actual code and the user's direction.

- Package name: `ytf_flutter` (`pubspec.yaml`); imports use `package:ytf_flutter/...`.
- Submodule: `submodules/ytf-rocket` (`https://github.com/vrandomstuff/ytf-rocket.git`). Core/server details live in `submodules/ytf-rocket/AGENTS.md`.

## Commands
- `flutter pub get` — after editing `pubspec.yaml`.
- `flutter analyze` — **only quality gate.** CI does not run it; run it before calling work done.
- `flutter run` — launches the app. Startup creates a `YtfContext` via FFI (`ytfContextNew`) and throws if it is null; native `ytf-core` symbols must be loadable for the target platform (FFI is WIP/platform-specific).
- No `test/` directory. `flutter test` fails with "Test directory \"test\" not found"; do not add a test step to CI without real tests.

Toolchain: Dart `^3.13.5` (Flutter), `media_kit` for playback. CI pins Flutter `3.47.6` (stable).

## FFI / ytf-core
- Bindings: `lib/ytfCore.g.dart` (generated, `package:ffigen`, `@ffi.Native` process-symbol lookup — do not hand-edit).
- Regenerate bindings: `dart run tool/ffigen.dart` (reads `submodules/ytf-rocket/crates/ytf-core/include/ytfCore.h`; submodule must be present).
- `lib/main.dart` creates the context and passes `Pointer<YtfContext>` down the widget tree.
- `lib/api.dart` is a thin FFI wrapper: `ytfSearch` -> JSON string -> `VideoItem` list; `getM3u8Playlist` -> playlist string. Both return `null` when the native call returns null.
- Linking (process-symbol lookup): Android loads `libytf_core` via `System.loadLibrary` in `MainActivity.kt` (expects `android/app/src/main/jniLibs/arm64-v8a/libytf_core.so`); iOS force-loads `ios/ytfcore/libytf_core.a` via `ios/Flutter/{Debug,Release}.xcconfig`. Copied build artifacts are gitignored.

## Layout / current flow
- `lib/main.dart` — `App` -> `AppHome` (search bar) -> `SearchResults` (calls `Api.ytSearch`, renders `VideoList`).
- `lib/api.dart` — `VideoItem` + FFI search/playlist calls.
- `lib/video_list.dart` / `lib/video.dart` — grid of video cards; tap opens `VideoPlayerScreen`.
- `lib/video_player_screen.dart` — fetches an m3u8 playlist via FFI (`Api.getM3u8Playlist`), writes it to a temp `.m3u8` file, and plays it with `media_kit`. Still WIP.
- `lib/config.dart` — leftover SharedPreferences `api_url` store; currently unreferenced dead code.
- `lib/ytfCore.g.dart` — generated bindings.

## WIP / dead-reference notes
- Do not reintroduce the old safe-yt-viewer `/api` base-URL prompt/model as "the" design unless the task asks for it; the active direction is FFI via `ytf-core`.
- `http` and `shared_preferences` remain in `pubspec.yaml` as legacy leftovers (`config.dart` uses `shared_preferences` but is unreferenced; no `package:http` imports in `lib/`).
- `README.md` is stale (still describes the old `safe_yt_flutter` / safe-yt-viewer client).

## Conventions / gotchas
- Dart private named parameters keep their underscore in the name: e.g. `VideoEntry` takes `required this._video` but is called as `VideoEntry(video: ...)`; `VideoList` takes `_videos`/`_loadMore` but is called as `VideoList(videos: ..., loadMore: ...)`.
- `VideoList._loadMore` is typed `dynamic` (unchecked at call site).
- No routing framework/state management/DI; widgets construct dependencies directly. Follow the existing plain-Widget style.
- `analysis_options.yaml` excludes platform dirs (`android/ios/web/windows/macos/linux/build`), so `flutter analyze` covers `lib/` (and Dart tool code) only.

## Platform / identity
- Display name: `ytf-flutter` (Android manifest label, iOS `CFBundleDisplayName`/`CFBundleName`, Linux GTK window title, macOS `PRODUCT_NAME`, Windows window title + Runner.rc `FileDescription`/`ProductName`, web title/manifest).
- App/bundle ID: `io.github.vtf6259.ytf-flutter` on iOS/macOS/Linux; Android uses `io.github.vtf6259.ytf_flutter` (underscore) for `namespace`/`applicationId` and the Kotlin package/path because Java/Kotlin package segments cannot contain `-`.
- Binary/executable name: `ytf_flutter` (Linux/Windows CMake `BINARY_NAME`; Windows `project()` + Runner.rc `InternalName`/`OriginalFilename`; macOS pbxproj/scheme product refs). macOS `PRODUCT_NAME` is the display name, not the binary name.
- Renaming means coordinated edits per platform (Android namespace/applicationId + MainActivity package+path; iOS/macOS bundle IDs; Linux `APPLICATION_ID`; Windows binary/version resource fields; macOS pbxproj/scheme/product refs).
- Android allows cleartext traffic (`usesCleartextTraffic="true"`); iOS allows arbitrary loads (`NSAllowsArbitraryLoads`). Keep unless the networking model changes deliberately.
- Android release builds are signed with the debug key (`android/app/build.gradle.kts`); no real signing config.
- `.metadata` marks `lib/main.dart` and `ios/Runner.xcodeproj/project.pbxproj` as `unmanaged_files`.

## CI
`.github/workflows/android.yml` and `.github/workflows/ios.yml` (push to `master` + `workflow_dispatch`); no analyze/test step.
- Both workflows only run on manual dispatch, or when a commit in the push contains `[ANDROID]` / `[IOS]` respectively, or `[ALL]` for both (case-insensitive).
- Checks out submodules (`submodules/ytf-rocket` required) and builds `ytf-core` (`cargo build -p ytf-core --lib --release --target <triple>`) before the Flutter build.
- Android (ubuntu-latest, `aarch64-linux-android`): sets NDK clang/ar/linker env vars (API 21) from `$ANDROID_NDK_HOME`; copies `libytf_core.so` to `android/app/src/main/jniLibs/arm64-v8a/`; then `flutter build apk --release` -> `build/app/outputs/flutter-apk/app-release.apk`.
- iOS (macos-latest, `aarch64-apple-ios`): sets `IPHONEOS_DEPLOYMENT_TARGET=18.0` (load-bearing for C deps; see `submodules/ytf-rocket/AGENTS.md`); copies `libytf_core.a` to `ios/ytfcore/`; then `flutter build ios --release --no-codesign`, packaged to `build/ios/ipa/safe_yt.ipa` (artifact name still `safe_yt.ipa`).
- Native lib targets are arm64-only (Android arm64-v8a / iOS device); other ABIs/simulator not wired.
