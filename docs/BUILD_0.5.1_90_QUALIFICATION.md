# Yearly Interview Studio 0.5.1 (90) Public qualification

Status: artifact technically qualified and published to Homegrown Apps. The standard Jemison confirmation with verifier 1.3 passed and Cernan recorded it as verified with the expected delivery metadata warning. Stage 6F.4 remains pending owner runtime acceptance. The earlier intermittent `app.unchanged` failures remain unexplained and are deferred to Stage 9; do not claim they are resolved. Build 89 remains preserved for rollback.

## Artifact and provenance

- Category: Public; architecture: Apple Silicon (`arm64`); developer features disabled by the build attestation.
- Identity: `com.jkfisher.yearlyinterviewstudio`; marketing version `0.5.1`; build `90`.
- Public build omits FFmpeg, FFprobe, and Homebrew libraries. A compatible user-installed `ffmpeg`/`ffprobe` pair is required on each Mac.
- Built from clean committed source `c0fcc10b982db95f578b43c3ad81534cad916677`; source tree `f2c696ecd321dcb7832bc27db87c02b0eace3381`; source archive SHA-256 `d3543d2a6d2d88ed191b789ba7fabe7a42750299c5f8b0ea512233ce55d18144`. Before/after source records match and both report `dirty: false`.
- Build record: `~/Development/Validation/InterviewStudio-Public-v0.5.1-build90/Evidence/build-record.json`.
- Final app: `~/Development/Validation/InterviewStudio-Public-v0.5.1-build90/Final/Yearly Interview Studio.app`.

## FFmpeg investigation

Cernan's available Homebrew `ffmpeg-full` 9.1 reports GPLv3-or-later and enables GPL components including `libx264` and `libx265`. `otool -L` found 84 load entries per executable, including Homebrew paths; copying just the executables would not close their runtime dependencies. The app invokes FFmpeg and FFprobe as separate `Process` children and has no `com.apple.security.cs.disable-library-validation` entitlement. No Hardened Runtime incompatibility was demonstrated. The owner chose to retain the Public category and omit these binaries. This preserves existing rendering and Phase 2 publication behavior when a compatible pair is installed, without distributing this GPL-enabled host build.

## Tests and review

- `swift test --configuration release --scratch-path /tmp/interview-studio-public-tests`: 80 passed; one opt-in renderer smoke test skipped by default.
- `RUN_RENDERER_SMOKE_TESTS=1 swift test --configuration release --scratch-path /tmp/interview-studio-public-tests --filter RendererTests/testRendererProducesPlayableMovie`: passed using synthetic media.
- `swift test --configuration release --scratch-path /tmp/interview-studio-public-tests --filter Phase2CoreTests/testRecordingFirstPublisherExportsAndReinspectsInternalCuts`: passed using synthetic media; `ffprobe` readability validation passed.
- Builder Python syntax/help, manifest JSON, and workflow YAML checks passed. Automated qualification did not modify interview projects or source recordings.
- Focused Sol review examined the actual implementation diff. It caught an extra attestation field and overly broad app file modes; both were corrected before the Public build. The corrected implementation was approved. Sol also compared the red GitHub Actions result with the pre-migration baseline.
- GitHub Actions run `47568210666` failed two release-suite assertions: expected `full_crossfade` but got `quiet_window_bridge`, and expected `ffmpeg_process_failure` but got `renderer_error`. The same assertions failed on the pre-migration commit in run `46809889577`; the runner discrepancy's cause remains unverified. Local release tests pass. No GitHub release or tag was created.

## Signing, notarization, and artifact verification

- Central signing request: `b391c7b6-c7ba-4447-b5af-68f6634f3c6d`; Developer ID signing and strict verification succeeded for Team `5Y9T5WZ4J3`, with Hardened Runtime and secure timestamp, and no embedded entitlements.
- Apple notarization request: `203e7b68-0623-4c4d-825b-912e61d8cc2f`; Apple submission `69445b2a-dc6e-40e4-8dba-f55b2bbcf583` was accepted with no reported issues. Central finalization stapled and verified the ticket.
- `sidelark-verify` passed the Public manifest: identity, version/build, `arm64`, recursive strict signature, Developer ID, Hardened Runtime, timestamp, no sandbox/entitlements, stapled ticket, Gatekeeper, and signed feature attestation. Evidence is at `~/Development/Validation/InterviewStudio-Public-v0.5.1-build90/Evidence/Public-App-verification.json`.

## Retention and publication

- Publication request: `b3f67bba-3b15-4160-95a6-ee7c43460688`.
- Permanently retained at `/Volumes/5TB External/Development/Builds/InterviewStudio-Public-v0.5.1-build90`.
- Published as `Yearly Interview Studio.app`; `homegrown_state: replaced_verified`; Cernan verification passed and iCloud upload was confirmed.
- Homegrown's private-delivery verification returned `accepted_with_delivery_metadata_warning` for the policy's narrow outer-bundle FinderInfo exception. The original artifact and retained copy passed full strict verification.
- Previous build 89 was preserved for rollback at `/Volumes/5TB External/Development/Builds/Homegrown Rollback/interview-studio/Yearly Interview Studio-build89-b3f67bba.app`. Keep it until owner acceptance.
- Cross-Mac state is `confirmed` for Jemison. The first three recorded attempts passed signing, notarization, Gatekeeper, content-integrity and prohibited-metadata checks, but failed `app.unchanged` with `Application filesystem changed during verification`. The next standard confirmation, using verifier 1.3, passed `app.unchanged`; Cernan recorded the result as verified with the expected delivery metadata warning. The stable-name replacement remains the delivered build 90, and build 89 remains preserved for rollback.
- The publisher's two saved Jemison results report the same eight permission normalizations from Cernan's inventory: outer app directory `755→700`; `Contents/CodeResources` `600→640`; `Contents/Info.plist` `644→640`; main executable `755→751`; `ATTRIBUTIONS.md`, `AppIcon.icns`, and `SidelarkBuildEvidence.json` each `644→640`; and `Contents/_CodeSignature/CodeResources` `600→640`. These are the explicitly tolerated group/other read/search changes seen across iCloud delivery. They do not explain `app.unchanged` by themselves: the verifier snapshot records entry set, file type, device, inode, size, `mtime_ns`, `ctime_ns`, and symlink target, but not permission bits.
- The temporary verifier reports on Jemison contain only the generic `app.unchanged` failure; their temporary directories are not available from Cernan. Current evidence therefore does not identify which compared field changed. The verifier reads the delivered app and makes/removes FinderInfo only on its private temporary copy. A concurrent iCloud file-provider update or another external process is more plausible than an intentional verifier write, but neither is yet proven. If iCloud applies one of the observed mode changes during verification, its `ctime_ns` update could trip the stability check even though permission bits are not compared. Replacing build 89 under the same stable app name may be relevant if iCloud is still reconciling the package; Cernan's upload-complete status does not establish that Jemison's local package has stopped changing.
- Two temporary-kit diagnostic runs on Jemison, including one after the third standard failure, printed `APP_UNCHANGED_DIAGNOSTIC []`, passed `app.unchanged`, and returned `Result: verified`. Neither diagnostic result was recorded with Cernan. The third failure was recorded at `2026-12-06T06:53:22Z`; the subsequent verifier 1.3 standard confirmation passed. These outcomes confirm intermittency but do not identify the changed field in a failing scan. An external race, with iCloud/File Provider as a hypothesis given the permission normalizations, remains unproven.
- Central verifier 1.3 adds failure-only evidence with exact relative paths and changed snapshot fields/values, sorted and bounded to 20 entries with a total count and truncation flag. It preserves the existing equality check and pass/fail behavior. Three focused verifier regressions pass, including a tracked change that still fails, bounded output, and a stable permission-normalized snapshot. The existing publisher regression for the approved group/other read-bit tolerance also passes. Focused Sol review found no blocking issue. The generated Jemison kit contained the deployed verifier 1.3 source (SHA-256 `755ab54713368914f65eb76c565ef3a12159c021d144a4180762c29ba82e087a`). The standard confirmation passed, but the cause of the prior intermittent failures is not established or resolved; defer review to Stage 9. If the failure recurs, use the printed `app.unchanged` `observed` details. No rebuild or republish was performed.

## Owner acceptance

The standard Jemison confirmation for request `b3f67bba-3b15-4160-95a6-ee7c43460688` passed using verifier 1.3 and is recorded by Cernan. Owner runtime acceptance is the remaining Stage 6F.4 gate.

Launch the stable app from Homegrown Apps on Cernan and Jemison. Confirm About reports `0.5.1 (90)`, existing project documents and preferences remain usable, and a compatible installed FFmpeg/FFprobe pair is detected. Use a disposable project copy with synthetic or other non-production media to run one Phase 1 render and one Phase 2 answer publication; confirm the movie plays and the Phase 2 `ffprobe` check succeeds. Do not use production projects or recordings for automated tests. Preserve build 89 until acceptance is recorded.
