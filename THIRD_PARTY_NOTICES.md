# Third-party components

Peshka is licensed under the GNU GPL v3.0 (see [LICENSE](LICENSE)). It uses the components below under their own
licenses. All of them are compatible with GPL-3.0.

## Shipped inside the APK

| Component | Used for | License | Source |
|---|---|---|---|
| [KapaSique/checkers-solver](https://github.com/KapaSique/checkers-solver) (upstream snapshot and Go fork in `native_engine/`) | Russian draughts rules, search and evaluation; compiled into `libgojni.so` | MIT | https://github.com/KapaSique/checkers-solver — license copy: [`native_engine/LICENSE-KapaSique-MIT.txt`](native_engine/LICENSE-KapaSique-MIT.txt) |
| [gomobile / golang.org/x/mobile](https://pkg.go.dev/golang.org/x/mobile) | Binding the Go engine for Android | BSD-3-Clause | https://cs.opensource.google/go/x/mobile |
| [Go standard library](https://go.dev/) | Runtime of the engine | BSD-3-Clause | https://go.dev/LICENSE |
| [Flutter](https://flutter.dev/) and the Dart SDK | UI framework and runtime | BSD-3-Clause | https://github.com/flutter/flutter/blob/master/LICENSE |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) / [riverpod](https://riverpod.dev/) 3.x | State management | MIT | https://github.com/rrousselGit/riverpod |
| [shared_preferences](https://pub.dev/packages/shared_preferences) 2.x | Local settings storage | BSD-3-Clause | https://github.com/flutter/packages/tree/main/packages/shared_preferences |
| [cupertino_icons](https://pub.dev/packages/cupertino_icons) | Icon font (dependency of the Flutter template) | MIT | https://github.com/flutter/packages |
| [AndroidX](https://developer.android.com/jetpack/androidx), Kotlin standard library, kotlinx.coroutines | Android runtime dependencies pulled in by Flutter and plugins | Apache-2.0 | https://developer.android.com/jetpack/androidx |
| Material Design icons (bundled in Flutter) | UI icons | Apache-2.0 | https://github.com/google/material-design-icons |

Transitive Dart/Flutter packages pinned in `pubspec.lock` (for example `meta`, `collection`, `async`, `path`,
`jni`, `plugin_platform_interface`) are distributed under MIT, BSD-3-Clause or Apache-2.0 licenses.

## Build and documentation tools (not shipped in the APK)

- [Pillow](https://python-pillow.org/) (HPND license) is used by `tool/generate_icon.py` and
  `docs/tools/*.py` to generate the app icon, banners and website images.
- [Actions](https://github.com/features/actions) and the pinned GitHub actions in `.github/workflows/` are used
  to publish releases and the website.

## Upstream engine license (MIT)

```
MIT License

Copyright (c) 2026 KapaSique

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

The full upstream license text is kept in
[`native_engine/LICENSE-KapaSique-MIT.txt`](native_engine/LICENSE-KapaSique-MIT.txt) and
[`native_engine/upstream/LICENSE`](native_engine/upstream/LICENSE).
