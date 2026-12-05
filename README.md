# Interview Studio

Interview Studio is a macOS app in active development for organizing interview source media, publishing validated answer clips, and assembling interview video into a finished file.

The root `VERSION` and `BUILD_NUMBER` files are the authoritative app identity for the current checkout. The build number is expected to change as new builds are made.

The stable product boundary remains the assembly/export phase: import a project folder that contains `final_manifest.json`, review the generated sequence and issues, tweak a few presentation details, choose an export profile, then render a real delivery movie. The default is a `3840x2160` / `60 fps` / HLG master targeting about `40 Mb/s`; the existing high-quality profile and a `1280x720` / `30 fps` SDR sharing profile are also available. A Phase 2 prototype also imports source recordings into a package, reviews answer ranges, and publishes native answer clips and manifests, but that workflow is still under active verification.

## Project Status

Phase 1 Assembly Studio is complete for its defined assembly-from-manifest scope. Phase 2 is now an active, incomplete prototype rather than a proposed-only plan; it is not release-ready until real-media round trips and the remaining workflow checks pass. The current checklist is in [docs/PHASE_2_PLAN.md](docs/PHASE_2_PLAN.md).

Built primarily for my own workflow, but possibly useful if you also have a manifest-driven interview pipeline and want a Mac-native finishing tool instead of stitching everything together by hand.

The current app has two distinct lanes: a protected Phase 1 assembly lane for prepared projects and an in-progress Phase 2 source-media/answer-publication lane.

Right now this should be read as an in-progress app repo, not a finished product.

GitHub Releases retain a tag-triggered ad hoc-signed developer-preview path, separate from the Public distribution artifact. The repository remains source-first until the Phase 2 and self-contained FFmpeg distribution gates are closed.

## What It Does

- Loads an interview project folder using `final_manifest.json`
- Persists app-specific edits in `yearly_interview_studio_project.json`
- Builds a deterministic render plan with cards, answer clips, overlays, and transitions
- Shows live previews plus dedicated Sequence and Issues windows
- Renders one of three named FFmpeg delivery profiles: current 4K/60 HLG, compact 4K/60 HLG at about 40 Mb/s, or 720p/30 SDR H.264 for sharing
- Optionally remuxes a Plex-friendly `MP4` companion for the HDR profiles, with metadata and chapters
- Phase 2 prototype: imports local source recordings, stores package metadata, reviews answer markers, and publishes native answer clips

## What It Does Not Do Yet

The Phase 1 assembly lane still assumes the clips and manifest already exist.

Phase 2 can now ingest recordings and generate a new package-backed manifest, but its workflow remains incomplete: multipart answers, full boundary QA, cancellation/retry UX, incremental manifest editing, and a real-media round trip still require validation.

The Phase 2 implementation status is tracked in [docs/PHASE_2_PLAN.md](docs/PHASE_2_PLAN.md) and [docs/WHERE_WE_STAND.md](docs/WHERE_WE_STAND.md).

Phase 1 is intentionally narrow; these are boundaries of the completed phase and the broader product:

- one person per project
- three named export profiles, with the compact 4K/60 profile selected by default
- no timeline editor yet
- no clip trimming or player-style QA workflow yet

## Workflow Shape

The Phase 1 assembly lane sits on top of an existing clip/manifest generation pipeline. The Phase 2 prototype now covers part of the source-media side while it is being validated.

The rough shape is:

1. Generate a project folder that contains `final_manifest.json` and the referenced media.
2. Open that folder in Interview Studio.
3. Review question grouping, issue surfacing, previews, overlays, and choose an export profile.
4. Export the selected delivery movie.
5. Optionally keep the Plex companion output when using an HDR profile.

The remaining Phase 2 work is tracked separately and is not yet a release-ready replacement for the prepared-project workflow.

The app keeps its own sidecar state in `yearly_interview_studio_project.json` so presentation edits and metadata do not have to mutate the source manifest.

## Current Strengths

- Deterministic named export contracts for the current HDR master, compact 4K/60 HLG at about `40 Mb/s`, and 720p/30 SDR H.264 sharing output
- Conservative HDR handling that blocks export instead of silently falling back to SDR
- Deterministic output-frame/audio-sample timing checks that reject gross stream-duration drift
- Sidecar-backed question text edits, ordering, Title Case preference, and Plex metadata
- Safer answer-to-answer audio transitions that prefer clean seams over stray speech leakage
- A real macOS app plus a CLI smoke-test path built from the same shared core

## Current Limits

- macOS only
- single-person projects only
- Phase 1 requires an already-prepared manifest-backed project folder
- export can be slow on CPU-heavy systems, especially for card generation and SDR-to-HLG conversion
- FFmpeg / FFprobe availability still matters
- the Plex metadata path is intentionally simple and can block export until required fields are filled in or disabled

For the fuller current-state view, see [docs/WHERE_WE_STAND.md](docs/WHERE_WE_STAND.md).

## Building And Running

Requirements:

- macOS 26 or newer
- Swift toolchain compatible with `swift-tools-version: 6.2`
- a compatible `ffmpeg`/`ffprobe` pair with `zscale`, `xfade`, `acrossfade`, `overlay`, and the encoders needed by the selected profile; Public builds require these tools to be installed separately, while local development builds can bundle a host pair

Build the app bundle:

```bash
./script/build_and_run.sh build
```

This local development build writes `YearlyInterviewStudio-package-<build>` under the system temporary directory outside the checkout, increments `BUILD_NUMBER` once before the build, and applies an ad hoc signature. Set `OUTPUT_DIR` explicitly if you need another staging location; a FileProvider-synced checkout is not a safe signing location.

Run the app:

```bash
./script/build_and_run.sh run
```

Useful script modes:

```bash
./script/build_and_run.sh --verify
./script/build_and_run.sh --logs
./script/build_and_run.sh --telemetry
./script/build_and_run.sh --debug
```

## CLI

There is also a small CLI entrypoint that renders from a project folder directly:

```bash
swift run YearlyInterviewStudioCLI /path/to/project-folder /path/to/output-root
```

The CLI expects the project folder to contain `final_manifest.json`. It prints phase progress as it renders, then emits the output paths for the finished movie, optional Plex companion, and diagnostics folder.

## Repo Layout

- `Sources/App` - macOS app target
- `Sources/Core` - manifest loading, render planning, media inspection, and rendering
- `Sources/CLI` - CLI smoke-test entrypoint
- `Tests/CoreTests` - focused tests for the shared core
- `script/build_and_run.sh` - packaged app build/run helper
- `scripts/build_public.py` - committed-source Public builder for the centralized signing and notarization services
- `script/package_release.sh` - legacy self-notarizing packaging helper; not used for the Public lane
- `.github/workflows/release.yml` - tag-triggered GitHub release build
- `docs/MACOS_PUBLIC_DISTRIBUTION.md` - central Public build and delivery workflow
- `docs/WHERE_WE_STAND.md` - plain-language current state
- `docs/PHASE_2_PLAN.md` - current Clip Factory plan and checklist
- `docs/DECISIONS.md` - decision log for durable project choices

## Notes On Packaging

The packaged `.app` reads source-controlled version values from the root `VERSION` and `BUILD_NUMBER` files. Local `script/build_and_run.sh` builds consume the next build number and may copy a complete host `ffmpeg` / `ffprobe` pair with provenance. The Public builder uses the already-committed build number, compiles a source archive from that commit, and does not include host FFmpeg binaries or their linked Homebrew libraries. Public delivery requires a compatible `ffmpeg`/`ffprobe` pair installed separately. The local signature is ad hoc; ad hoc signing is not distribution signing.

`script/package_release.sh` is a legacy distribution-signing path. It uses its own Developer ID and notarytool credentials and is not part of the approved Public delivery workflow. Stage 6F Public builds use Cernan's centralized signing, notarization, verification, retention, and publication services.

GitHub CI installs a compatible Homebrew `ffmpeg` / `ffprobe` pair for tests, but its app artifact deliberately omits those binaries. The app uses its existing runtime discovery to find a compatible installed pair. Local development builds may still include the host pair.

The GitHub artifact is ad hoc signed but not Developer ID signed or notarized. It is a developer preview, not the Public distribution artifact or a claim that real-media owner acceptance is complete.

## GitHub Releases

The CI workflow runs on pushes, pull requests, and manual dispatch. It uploads a release-configuration app ZIP as a short-lived GitHub Actions artifact. A pushed matching `v*` tag additionally publishes an unsigned GitHub prerelease. Stage 6F does not create or push a tag, so its build and delivery cannot trigger that release job.

```bash
git tag "v$(tr -d '[:space:]' < VERSION)"
git push origin "v$(tr -d '[:space:]' < VERSION)"
```

The workflow rejects a tag whose version does not exactly match `VERSION`, refuses to overwrite an existing release, and publishes a GitHub prerelease with generated notes. It does not edit or commit `VERSION` or `BUILD_NUMBER`; reserve the intended build number in the release-preparation commit before tagging. No GitHub or Apple signing secrets are required for this CI path.

An explicitly authorized GitHub prerelease remains a separate unsigned developer-preview path. Public Homegrown Apps delivery follows [the centralized distribution workflow](docs/MACOS_PUBLIC_DISTRIBUTION.md) and retains the requirement for an installed compatible FFmpeg pair.

## AI Assistance

Like most of my recent projects, this one is built with heavy AI assistance using tools like Codex and Claude.

The workflow choices, guardrails, testing expectations, and project direction are still mine. The typing speed definitely is not.
