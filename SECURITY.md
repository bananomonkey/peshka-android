# Security policy

Peshka asks for sensitive Android access — screen capture, drawing over other apps and an optional accessibility
service — so security reports are taken seriously.

## Reporting a vulnerability

Please **do not open a public issue** for security problems. Use GitHub's private reporting instead:
**Security → Report a vulnerability** on this repository (<https://github.com/bananomonkey/peshka-android/security/advisories/new>).

Include what you found, how to reproduce it (device, Android version, app version) and what an attacker could
gain. You will get an answer within a week.

## Scope

In scope:

- the app's code in this repository (Kotlin native layer, Flutter UI, Go engine);
- the release APK published in GitHub Releases;
- the build and website workflows in `.github/workflows`.

Out of scope: vulnerabilities in Android itself or in third-party apps (report those to their vendors), and
attacks that require an already rooted or compromised phone.

## Verifying a download

Each release includes `SHA256SUMS.txt` next to the APK. Compare it before installing:

```bash
sha256sum Peshka-1.1.0.apk
# a79ba1d4e3f7c2bc5951ac428de906e79dd8e3af19db28fc2a4e4472d4d71bbb  Peshka-1.1.0.apk
```

`Peshka-1.1.0.apk` is signed with the standard Android debug key (this is a sideloaded, open-source build, not a
Google Play release) using the same key as 1.0.0, so it installs over it. You can inspect the signer with
`apksigner verify --print-certs Peshka-1.1.0.apk`, and verify the requested permissions with
`aapt2 dump permissions Peshka-1.1.0.apk` — there is no `INTERNET` permission. You can always rebuild the APK
from the tagged source as described in the README.
