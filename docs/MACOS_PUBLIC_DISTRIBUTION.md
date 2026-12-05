# macOS Public build and delivery

Yearly Interview Studio's Public lane preserves the existing Phase 1 and Phase 2 application features and Apple Silicon-only support. It uses Cernan's centralized signing, notarization, verification, retention, and Homegrown Apps publication services. It does not make a GitHub release.

## FFmpeg and FFprobe

The app launches FFmpeg and FFprobe as separate processes through its existing runtime discovery. The Public app does not bundle these programs or their Homebrew libraries; a compatible arm64 pair must already be installed on each Mac. The app needs the `zscale`, `xfade`, `acrossfade`, and `overlay` filters and a supported HEVC encoder for the selected profile. Phase 2 publication also invokes `ffprobe` to validate generated answer clips.

Cernan's current Homebrew `ffmpeg-full` 9.1 reports GPLv3-or-later and enables GPL components including `libx264` and `libx265`. `otool -L` reported 84 load entries per executable, including many absolute paths under `/opt/homebrew/Cellar` and `/opt/homebrew/opt`. Copying only those executables into the app would not make a portable package and would redistribute a selected FFmpeg build with its corresponding license obligations. FFmpeg's [license and compliance guidance](https://ffmpeg.org/legal.html) explains that enabling GPL components changes FFmpeg's license and that the exact build configuration matters. The Public app therefore leaves the tool choice and its separate installation to the owner.

The app has no `com.apple.security.cs.disable-library-validation` entitlement. Hardened Runtime library validation applies to dynamic libraries loaded into the app process; FFmpeg is launched as a separate process rather than loaded into that process. Do not add runtime-exception entitlements to accommodate FFmpeg. Test actual Public-app media operations on Cernan and Jemison; investigate a concrete launch failure if one occurs.

## Build from committed source

Reconcile and commit `BUILD_NUMBER` before starting a candidate. Every candidate attempt consumes its number, including failures. The fixed-purpose builder requires a clean `main` checkout, takes a Git archive of `HEAD`, records the commit/tree/archive hash and toolchain in the build record, and builds only the `arm64` Release app. It refuses to reuse an output directory.

```sh
/usr/bin/python3 scripts/build_public.py
```

The candidate is written under:

```text
~/Development/Validation/InterviewStudio-Public-v<version>-build<build>/
```

It contains an unsigned app, a Public verifier manifest, a central signing plan, and `Evidence/build-record.json`. The app has no nested frameworks, extensions, SwiftPM resource bundles, or bundled FFmpeg tools.

## Sign, notarize, and verify

```sh
VERSION="$(tr -d '[:space:]' < VERSION)"
BUILD="$(tr -d '[:space:]' < BUILD_NUMBER)"
OUT="$HOME/Development/Validation/InterviewStudio-Public-v${VERSION}-build${BUILD}"
SIGN="$HOME/Development/Tools/sidelark-signing/bin/sidelark-sign"
NOTARY="$HOME/Development/Tools/sidelark-signing/bin/sidelark-notarize"
VERIFY="$HOME/Development/Tools/sidelark-signing/bin/sidelark-verify"
UNSIGNED="$OUT/Unsigned/Yearly Interview Studio.app"
SIGNED="$OUT/Signed/Yearly Interview Studio signed.app"
FINAL="$OUT/Final/Yearly Interview Studio.app"

"$SIGN" submit --source "$UNSIGNED" --output "$SIGNED" \
  --plan "$OUT/Manifests/macos-signing-plan.json" --timeout 3660
```

Record the signing request ID. Then submit to Apple, wait for acceptance, and finalize with the central notarization service:

```sh
"$NOTARY" submit --source "$SIGNED" --output "$FINAL" --timeout 1800
"$NOTARY" wait <notary-request-id> --timeout 1800 --interval 30
"$NOTARY" log <notary-request-id>
"$NOTARY" finalize <notary-request-id> --timeout 1500
```

Verify the finalized app against the generated Public manifest:

```sh
"$VERIFY" --manifest "$OUT/Manifests/Public-App.json" \
  --evidence "$OUT/Evidence/Public-App-verification.json" "$FINAL"
```

The expected artifact is an arm64-only Developer ID app with Hardened Runtime, secure timestamp, notarization staple, Gatekeeper acceptance, no sandbox, and no embedded entitlements. Keep verification strict; the narrow outer-bundle FinderInfo exception applies only after Homegrown Apps delivery.

## Retain and publish

Only after the Public verifier passes, submit through the approved publisher registry. The service retains the verified app under `/Volumes/5TB External/Development/Builds/InterviewStudio-Public-v<version>-build<build>` and publishes `Yearly Interview Studio.app` to Homegrown Apps. It preserves the prior stable app for rollback.

```sh
PUBLISH="$HOME/Development/Tools/sidelark-publishing/bin/sidelark-publish"
"$PUBLISH" submit --project interview-studio --app "$FINAL" \
  --manifest "$OUT/Manifests/Public-App.json" \
  --evidence-file "$OUT/Evidence/build-record.json"
```

Wait for the request to reach a successful state and record its request ID. Do not move or replace the current Homegrown app manually. Keep the prior application available until the owner accepts the replacement; permanent retained artifacts are kept regardless of application rollback cleanup.

## Owner runtime acceptance

From Jemison, confirm synchronized delivery with the request ID:

```sh
ssh cernan '$HOME/Development/Tools/sidelark-publishing/bin/sidelark-publish remote-script' | /bin/sh -s -- <request-id>
```

Then launch the stable app from Homegrown Apps on Cernan and Jemison. Confirm About reports the expected version/build, existing preferences and project documents still open, and the app can find the separately installed FFmpeg/FFprobe pair. Using a disposable project copy with synthetic or other non-production media, exercise one Phase 1 render and one Phase 2 answer publication; confirm the final movie is readable and Phase 2's `ffprobe` validation succeeds. Do not use a production project as an automated test fixture. Keep the old versioned application until this acceptance is recorded.

## GitHub release safety

CI tests and uploads a short-lived ad hoc preview on ordinary pushes. Only an explicitly pushed `v<version>` tag triggers the GitHub prerelease job. Stage 6F does not create or push tags, and the Public build/publisher path does not create GitHub releases.
