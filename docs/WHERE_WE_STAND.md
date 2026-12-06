# Interview Studio

Current version/build:
- `0.5.1 (90)` from the authoritative root `VERSION` and `BUILD_NUMBER` files. Stage 6F.4 is accepted at owner smoke-test level: the owner says the app opens and appears to run normally. Cernan and Jemison verification passed; Jemison reported the expected delivery metadata warning. Exhaustive Phase 1/2 runtime qualification is not claimed. Three earlier standard confirmations failed `app.unchanged`, while two unrecorded diagnostics passed. The intermittent cause remains unexplained and is deferred to Stage 9; verifier 1.3 provides bounded details if it recurs. Build 89 remains preserved for rollback.

Overall status:
- Phase 1 Assembly Studio is complete for its defined assembly-from-manifest scope as a working internal macOS app plus a shared core library and CLI.
- The app can import a manifest-backed project folder, build a deterministic render plan, surface issues/confidence, and export a real final movie.
- Phase 2 is an active but incomplete package-backed workflow; the new recording-first front half is implemented, but it is not a release claim or a replacement for the protected Phase 1 lane until real-media round-trip verification is complete.

What works now:
- Typed parsing of `final_manifest.json`, including flexible numeric/string decoding and project-contained path resolution for `output_file` plus a constrained `output_path` fallback.
- Usable-row filtering for `export_status` and `status`, single-person validation, question grouping, question ordering, and age ordering.
- Sidecar project persistence in `yearly_interview_studio_project.json` for titles, question order, edited display text, render settings including the selected export profile, title-case preference, and Plex companion metadata.
- Serializable render plans with opening cards, question cards, answer clips, closing cards, explicit boundary transitions, issue objects, confidence labels, and summary counts.
- FFmpeg preflight, source inspection, HDR/SDR safety checks, native card/overlay image generation, staged rendering, three named delivery profiles, and Plex-friendly MP4 companion packaging for HDR profiles.
- Persistent age overlays, optional persistent question overlays, answer-to-answer soft crossfades with handle-aware fallback planning, and gentle loudness matching controls.
- Main-window live previews for opening cards, question cards, and a real-frame answer overlay sample using the current project data, now loaded progressively with placeholders/stale-frame reuse instead of blocking the whole rebuild.
- Dedicated Sequence and Issues windows reachable from both the main UI and the Window menu, with issue cards now surfacing question text, age context, and stable question keys.
- Safer transition audio planning that prefers quiet seams or conservative fallback instead of leaking stray handle speech.
- Verified structural profile contracts and the existing HDR smoke path; the renderer now uses a deterministic output-frame/audio-sample clock and rejects gross stream-duration drift. Actual profile-specific renders against owner media and playback/perceptual review remain open.
- Local development build script that stages a testable macOS `.app` under a temporary `YearlyInterviewStudio-package-*` directory outside the checkout, may bundle a complete `ffmpeg`/`ffprobe` pair, records tool provenance, and includes a real app icon.
- Public build script that compiles the clean committed source archive into a Release app, records source provenance, and omits host FFmpeg binaries and linked Homebrew libraries.
- Runtime FFmpeg discovery checks each executable candidate for the required Phase 1 filters/codecs and presents an actionable warning if no installed pair is capable.
- Phase 2 can import Finder recordings, review answer markers, optionally store on-device transcripts, create and provisionally assign recording-first answer candidates before question-ordered refinement, publish native answer clips, and write a package-backed manifest. Those paths still need real-media round-trip verification and workflow hardening.
- The Stage 6F.4 Public build preserves Phase 1 and Phase 2 functionality and Apple Silicon-only support. It uses the centralized signing, notarization, verification, retention, and publication services. Public builds do not bundle FFmpeg or FFprobe; a compatible installed pair is required.
- Build 90's full qualification evidence, CI baseline discrepancy, signing/notarization requests, and publication state are recorded in [BUILD_0.5.1_90_QUALIFICATION.md](BUILD_0.5.1_90_QUALIFICATION.md).

What is partial:
- The app UI now has a better review loop, but it is still a compact Phase 1 interface rather than a polished studio-grade workflow.
- The renderer is deterministic and fail-closed on stream timing, but still slow on card generation because SDR-to-HLG 4K conversion is expensive in software.
- Plex metadata defaults are intentionally focused and simple rather than a full metadata editor.
- The legacy lane still represents the back half of the original workflow, while recording-first entries use Capture → Assign → Refine → Finish. Existing recording-first projects migrate pending automatic boundaries on open; legacy question-first projects remain unchanged.
- Phase 2 publication uses async AVFoundation loading, owned staging, atomic promotion, candidate multipart composition, and post-export readability/profile checks, but owner playback and broader metadata verification remain open.

What is not implemented yet:
- Full answer-boundary QA and real-media verification of multipart answer composition.
- Cancellation/retry UX for long imports and publications.
- Incremental manifest editing without generating a new publication.
- Timeline UI.
- Deeper Phase 2 scrubbing/trimming and clip-factory tooling.
- Per-clip exclusion controls.
- A player-style QA workflow with transport controls or clip scrubbing inside the app.

Known limitations and trust warnings:
- Phase 1 supports one person per project only.
- Phase 1 requires a prepared project folder with `final_manifest.json` and referenced media already in place.
- HDR export depends on an FFmpeg/FFprobe pair with the required filters/codecs available; the app now searches multiple installed candidates instead of trusting the first pair it finds.
- Existing projects now default to the compact 4K/60 delivery profile. HDR profiles can generate the optional Plex companion; the 720p/30 sharing profile intentionally skips it.
- The current UI is intentionally conservative and keeps the new workflow in native SwiftUI/AppKit controls.
- Renderer smoke tests are opt-in in XCTest because they depend on local FFmpeg and graphical template rendering support. Actual project media has also been used for prior testing and has worked so far; rerunning the birthday projects after toolchain changes remains the owner check.

Setup/runtime requirements:
- macOS 26 or newer, using the Swift 6.2 package manifest.
- Public builds require a compatible FFmpeg/FFprobe pair installed on each Mac. Local development builds may bundle host tools. Runtime discovery checks the app bundle, explicit environment overrides, common Homebrew/MacPorts locations, and PATH candidates.
- For local Codex verification, diagnostics/output should point to writable paths; successful runs now clean temp intermediates by default and only preserve diagnostics on failure or explicit opt-in.

Important operational risks:
- Large 4K60 HLG exports can take meaningful time on CPU-heavy systems.
- If HDR-safe normalization cannot be proven for inputs, export is blocked rather than silently falling back to SDR.
- The Plex companion path depends on remux-compatible final audio/video streams and standard MP4 tag behavior; smoke verification covers the current implementation, but broader real-library validation is still prudent. The new sharing path also needs owner playback and color/perceptual review against representative HDR and SDR sources.

Recommended next priorities:
- Finish the Phase 2 real-media round trip and remaining source-media workflow checks; see [PHASE_2_PLAN.md](PHASE_2_PLAN.md).
- Improve render throughput, especially for synthetic card segments and SDR-to-HLG normalization.
- Expand the in-app Assembly Studio workflow with player-style QA, progress details, and deeper boundary review.
- Add a broader metadata regression suite that checks more Plex-facing tags and chapter names across multiple sample exports.

Most recent durable known-good anchor:
- Stage 6F.4 build 90: release SwiftPM suite passed 80 tests with one intentional renderer-smoke skip; the opt-in synthetic Phase 1 renderer smoke and synthetic Phase 2 recording-first publication/`ffprobe` check both passed. The signed, stapled app passed centralized Public verification and Cernan Homegrown publication. The corresponding GitHub Actions run remains red on two test expectations also observed before this migration; see [BUILD_0.5.1_90_QUALIFICATION.md](BUILD_0.5.1_90_QUALIFICATION.md). See [macOS Public build and delivery](MACOS_PUBLIC_DISTRIBUTION.md) for the current distribution contract.

Current verification boundary:
- Automated media checks used synthetic clips in temporary directories and did not modify actual interview projects or recordings. Artifact verification, Cernan publication and the standard Jemison confirmation with verifier 1.3 passed; Cernan recorded the result. The owner accepted the app at smoke-test level. Exhaustive Phase 1/2 runtime testing was not claimed. The earlier filesystem-stability failures remain unexplained and are deferred to Stage 9. Additional functional qualification and the installed FFmpeg/FFprobe dependency are also Stage 9 review items. See [BUILD_0.5.1_90_QUALIFICATION.md](BUILD_0.5.1_90_QUALIFICATION.md) for details.
