#!/usr/bin/env python3
"""Build the arm64 Public app from the exact committed source snapshot."""

from __future__ import annotations

import hashlib
import io
import json
import os
import pathlib
import platform
import plistlib
import posixpath
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from datetime import datetime, timezone


ROOT = pathlib.Path(__file__).resolve().parent.parent
DISPLAY_NAME = "Yearly Interview Studio"
BUNDLE_NAME = "Yearly Interview Studio"
BUNDLE_ID = "com.jkfisher.yearlyinterviewstudio"
EXECUTABLE = "YearlyInterviewStudioApp"
MINIMUM_SYSTEM_VERSION = "26.0"
ATTESTATION_PATH = pathlib.Path("Contents/Resources/SidelarkBuildEvidence.json")
MINIMUM_PUBLIC_BUILD = 90


def run(args: list[str], *, cwd: pathlib.Path = ROOT, capture: bool = False) -> str:
    result = subprocess.run(
        args,
        cwd=cwd,
        check=True,
        text=True,
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.PIPE if capture else None,
    )
    return result.stdout.strip() if capture else ""


def fail(message: str) -> None:
    raise SystemExit(message)


def capture_source(*, require_clean: bool = True) -> tuple[dict[str, object], bytes]:
    status = run(["/usr/bin/git", "status", "--porcelain=v1", "--untracked-files=all"], capture=True)
    if require_clean and status:
        fail("The Public build requires a clean, committed source tree.")
    commit = run(["/usr/bin/git", "rev-parse", "HEAD"], capture=True)
    tree = run(["/usr/bin/git", "rev-parse", f"{commit}^{{tree}}"], capture=True)
    archive = subprocess.run(
        ["/usr/bin/git", "archive", "--format=tar", commit],
        cwd=ROOT,
        check=True,
        stdout=subprocess.PIPE,
    ).stdout
    return ({
        "commit": commit,
        "tree": tree,
        "archive_sha256": hashlib.sha256(archive).hexdigest(),
        "dirty": bool(status),
    }, archive)


def extract_source(archive_bytes: bytes, destination: pathlib.Path) -> None:
    """Extract only regular files, directories and contained relative symlinks."""
    destination.mkdir(mode=0o700)
    root = destination.resolve(strict=True)
    with tarfile.open(fileobj=io.BytesIO(archive_bytes), mode="r:") as archive:
        for member in archive:
            relative = pathlib.PurePosixPath(member.name)
            if relative.is_absolute() or not relative.parts or any(part in ("", ".", "..") for part in relative.parts):
                fail(f"Committed source archive has an unsafe path: {member.name!r}")
            target = root.joinpath(*relative.parts)
            if member.isdir():
                target.mkdir(parents=True, exist_ok=True, mode=0o700)
                continue
            target.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
            if member.isfile():
                source = archive.extractfile(member)
                if source is None:
                    fail(f"Could not read committed source file: {member.name}")
                with source, target.open("xb") as output:
                    shutil.copyfileobj(source, output)
                target.chmod(member.mode & 0o777)
                continue
            if member.issym():
                if member.linkname.startswith("/"):
                    fail(f"Committed source archive has an absolute symlink: {member.name}")
                resolved = posixpath.normpath(posixpath.join(str(relative.parent), member.linkname))
                if resolved == ".." or resolved.startswith("../"):
                    fail(f"Committed source archive has an escaping symlink: {member.name}")
                target.symlink_to(member.linkname)
                continue
            fail(f"Committed source archive contains an unsupported file type: {member.name}")


def write_json(path: pathlib.Path, value: object, *, private: bool) -> None:
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    temporary = path.with_name(f".{path.name}.tmp")
    temporary.write_text(json.dumps(value, indent=2) + "\n", encoding="utf-8")
    temporary.chmod(0o600 if private else 0o644)
    temporary.replace(path)


def mark_failure(record: dict[str, object], record_path: pathlib.Path, phase: str, message: str) -> None:
    record.update({"status": "failed", "failure_phase": phase, "failure": message})
    write_json(record_path, record, private=True)


def sha256_file(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def app_tree_sha256(app: pathlib.Path) -> str:
    digest = hashlib.sha256()
    for path in sorted(app.rglob("*"), key=lambda item: item.relative_to(app).as_posix()):
        relative = path.relative_to(app).as_posix().encode("utf-8")
        info = path.lstat()
        digest.update(relative + b"\0")
        digest.update(f"{info.st_mode & 0o777:o}".encode("ascii") + b"\0")
        if path.is_symlink():
            digest.update(b"symlink\0" + os.readlink(path).encode("utf-8"))
        elif path.is_file():
            digest.update(b"file\0" + bytes.fromhex(sha256_file(path)))
        else:
            digest.update(b"directory\0")
    return digest.hexdigest()


def require_existing_identity(source: pathlib.Path) -> None:
    build_script = (source / "script/build_and_run.sh").read_text(encoding="utf-8")
    expected = {
        "BUNDLE_NAME": BUNDLE_NAME,
        "BUNDLE_ID": BUNDLE_ID,
        "MIN_SYSTEM_VERSION": MINIMUM_SYSTEM_VERSION,
    }
    for key, value in expected.items():
        match = re.search(rf'^{key}="([^"]+)"$', build_script, re.MULTILINE)
        if match is None or match.group(1) != value:
            fail(f"The Public builder's {key} differs from the established app identity or OS support.")


def write_info_plist(path: pathlib.Path, version: str, build: str) -> None:
    document_type = {
        "CFBundleTypeName": "Yearly Interview Studio Project",
        "CFBundleTypeRole": "Editor",
        "NSDocumentClass": "YearlyInterviewStudioApp.InterviewStudioDocument",
        "LSItemContentTypes": ["com.jkfisher.yearly-interview-studio.project"],
    }
    exported_type = {
        "UTTypeIdentifier": "com.jkfisher.yearly-interview-studio.project",
        "UTTypeDescription": "Yearly Interview Studio project",
        "UTTypeConformsTo": ["com.apple.package"],
        "UTTypeTagSpecification": {"public.filename-extension": ["interviewstudio"]},
    }
    values = {
        "CFBundleDisplayName": DISPLAY_NAME,
        "CFBundleExecutable": EXECUTABLE,
        "CFBundleIconFile": "AppIcon",
        "CFBundleIdentifier": BUNDLE_ID,
        "CFBundleName": BUNDLE_NAME,
        "CFBundlePackageType": "APPL",
        "CFBundleShortVersionString": version,
        "CFBundleVersion": build,
        "LSMinimumSystemVersion": MINIMUM_SYSTEM_VERSION,
        "NSHighResolutionCapable": True,
        "NSPrincipalClass": "NSApplication",
        "NSPhotoLibraryUsageDescription": "Yearly Interview Studio needs access to the Photos videos you explicitly choose to import.",
        "NSSpeechRecognitionUsageDescription": "Yearly Interview Studio can transcribe an interview on this Mac when you explicitly start analysis.",
        "CFBundleDocumentTypes": [document_type],
        "UTExportedTypeDeclarations": [exported_type],
    }
    with path.open("wb") as output:
        plistlib.dump(values, output)


def render_manifest(template_path: pathlib.Path, version: str, build: str, attestation_hash: str) -> dict[str, object]:
    manifest = json.loads(template_path.read_text(encoding="utf-8"))
    replacements = {
        "__MARKETING_VERSION__": version,
        "__BUILD_NUMBER__": build,
        "__ATTESTATION_SHA256__": attestation_hash,
    }

    def substitute(value: object) -> object:
        if isinstance(value, str):
            return replacements.get(value, value)
        if isinstance(value, list):
            return [substitute(item) for item in value]
        if isinstance(value, dict):
            return {key: substitute(item) for key, item in value.items()}
        return value

    return substitute(manifest)  # type: ignore[return-value]


def main() -> None:
    if len(sys.argv) > 1:
        if sys.argv[1] in ("-h", "--help") and len(sys.argv) == 2:
            print("Build an arm64 Public app from clean committed main into ~/Development/Validation.")
            print("Usage: /usr/bin/python3 scripts/build_public.py")
            return
        fail("This fixed-purpose Public builder accepts no arguments. Use --help for usage.")
    if sys.platform != "darwin" or platform.machine() != "arm64":
        fail("The Public build must run on Apple Silicon Cernan.")
    if run(["/usr/bin/git", "branch", "--show-current"], capture=True) != "main":
        fail("The Public build must run from main.")

    source_record, archive_bytes = capture_source()
    validation_root = pathlib.Path.home() / "Development" / "Validation"
    if not validation_root.is_dir() or not os.access(validation_root, os.W_OK | os.X_OK):
        fail(f"The established validation output root is missing or unavailable: {validation_root}")

    with tempfile.TemporaryDirectory(prefix="InterviewStudio-source-", dir=validation_root) as temporary_name:
        temporary_root = pathlib.Path(temporary_name)
        source = temporary_root / "Source"
        extract_source(archive_bytes, source)
        require_existing_identity(source)

        version = (source / "VERSION").read_text(encoding="utf-8").strip()
        raw_build = (source / "BUILD_NUMBER").read_text(encoding="utf-8").strip()
        if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) or not re.fullmatch(r"(?:0|[1-9][0-9]*)", raw_build):
            fail("Committed VERSION must be MAJOR.MINOR.PATCH and BUILD_NUMBER a nonnegative integer.")
        build = int(raw_build)
        if build < MINIMUM_PUBLIC_BUILD:
            fail(f"BUILD_NUMBER {build} is below the reconciled Public build floor {MINIMUM_PUBLIC_BUILD}.")

        output_root = validation_root / f"InterviewStudio-Public-v{version}-build{build}"
        if output_root.exists() or output_root.is_symlink():
            fail(f"Refusing to reuse existing candidate folder: {output_root}. Allocate a higher build number.")
        output_root.mkdir(mode=0o700)
        for name in ("Unsigned", "Signed", "Final", "Manifests", "Evidence", "Publication"):
            (output_root / name).mkdir(mode=0o700)

        record: dict[str, object] = {
            "schema_version": 1,
            "status": "reserved",
            "category": "Public",
            "project": DISPLAY_NAME,
            "bundle_identifier": BUNDLE_ID,
            "marketing_version": version,
            "build_number": build,
            "architecture": "arm64",
            "runtime_dependencies": ["compatible user-installed ffmpeg and ffprobe"],
            "bundled_ffmpeg_tools": False,
            "source_before_build": source_record,
            "created_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        }
        record_path = output_root / "Evidence/build-record.json"
        write_json(record_path, record, private=True)

        try:
            record.update({
                "xcode_version": run(["/usr/bin/xcodebuild", "-version"], capture=True),
                "swift_version": run(["/usr/bin/swift", "--version"], capture=True),
                "macos_version": platform.mac_ver()[0],
                "sdk_version": run(["/usr/bin/xcrun", "--sdk", "macosx", "--show-sdk-version"], capture=True),
                "status": "building",
            })
            write_json(record_path, record, private=True)
        except subprocess.CalledProcessError as error:
            mark_failure(record, record_path, "toolchain-probe", f"Toolchain probe exited {error.returncode}.")
            fail(f"Public build toolchain probe failed; build {build} remains consumed.")

        scratch = temporary_root / "swiftpm-build"
        try:
            print(f"Building {DISPLAY_NAME} Public {version} ({build}), arm64, without bundled FFmpeg.", flush=True)
            run([
                "/usr/bin/swift", "build", "--package-path", str(source),
                "--scratch-path", str(scratch), "--configuration", "release",
                "--product", EXECUTABLE,
            ])
            bin_path = pathlib.Path(run([
                "/usr/bin/swift", "build", "--package-path", str(source),
                "--scratch-path", str(scratch), "--configuration", "release", "--show-bin-path",
            ], capture=True))
            built_binary = bin_path / EXECUTABLE
            if not built_binary.is_file():
                fail(f"SwiftPM did not produce the expected executable: {built_binary}")

            app = output_root / "Unsigned" / f"{BUNDLE_NAME}.app"
            contents = app / "Contents"
            macos = contents / "MacOS"
            resources = contents / "Resources"
            app.mkdir(mode=0o755)
            contents.mkdir(mode=0o755)
            macos.mkdir(mode=0o755)
            resources.mkdir(mode=0o755)
            for directory in (app, contents, macos, resources):
                directory.chmod(0o755)
            app_binary = macos / EXECUTABLE
            shutil.copyfile(built_binary, app_binary)
            app_binary.chmod(0o755)
            write_info_plist(contents / "Info.plist", version, raw_build)
            (contents / "Info.plist").chmod(0o644)
            icon = source / "Sources/App/Resources/AppIcon.icns"
            if not icon.is_file():
                fail(f"The established app icon is missing: {icon}")
            shutil.copyfile(icon, resources / "AppIcon.icns")
            shutil.copyfile(source / "ATTRIBUTIONS.md", resources / "ATTRIBUTIONS.md")
            (resources / "AppIcon.icns").chmod(0o644)
            (resources / "ATTRIBUTIONS.md").chmod(0o644)

            info = plistlib.loads((contents / "Info.plist").read_bytes())
            for key, expected in (
                ("CFBundleDisplayName", DISPLAY_NAME),
                ("CFBundleIdentifier", BUNDLE_ID),
                ("CFBundleShortVersionString", version),
                ("CFBundleVersion", raw_build),
                ("LSMinimumSystemVersion", MINIMUM_SYSTEM_VERSION),
            ):
                if info.get(key) != expected:
                    fail(f"Built Info.plist {key} was {info.get(key)!r}; expected {expected!r}.")
            architectures = sorted(run(["/usr/bin/lipo", "-archs", str(app_binary)], capture=True).split())
            if architectures != ["arm64"]:
                fail(f"Expected Apple Silicon arm64 only; found {architectures}.")
            if (resources / "BundledTools").exists():
                fail("Public output unexpectedly contains a BundledTools directory.")
            resource_bundles = sorted(str(path.relative_to(app)) for path in app.rglob("*.bundle"))
            nested_code = sorted(
                str(path.relative_to(app))
                for extension in ("*.framework", "*.xpc", "*.appex")
                for path in app.rglob(extension)
            )
            if resource_bundles or nested_code:
                fail(f"Unexpected nested bundles in Public app: resources={resource_bundles}, code={nested_code}.")

            attestation = {
                "schema_version": 1,
                "category": "Public",
                "bundle_identifier": BUNDLE_ID,
                "marketing_version": version,
                "build_number": raw_build,
                "development_features_enabled": False,
            }
            attestation_bytes = (json.dumps(attestation, indent=2) + "\n").encode("utf-8")
            attestation_path = app / ATTESTATION_PATH
            attestation_path.write_bytes(attestation_bytes)
            attestation_path.chmod(0o644)
            attestation_hash = hashlib.sha256(attestation_bytes).hexdigest()

            manifests = output_root / "Manifests"
            app_manifest = render_manifest(
                source / "distribution/public-app-verification.template.json",
                version,
                raw_build,
                attestation_hash,
            )
            write_json(manifests / "Public-App.json", app_manifest, private=True)
            write_json(
                manifests / "macos-signing-plan.json",
                json.loads((source / "distribution/macos-signing-plan.json").read_text(encoding="utf-8")),
                private=True,
            )
            record.update({
                "status": "unsigned_app_ready",
                "architectures": architectures,
                "development_features_enabled": False,
                "resource_bundles": resource_bundles,
                "nested_code": nested_code,
                "bundled_ffmpeg_tools": False,
                "attestation_sha256": attestation_hash,
                "unsigned_app_sha256": app_tree_sha256(app),
                "unsigned_app": str(app),
                "source_after_build": capture_source(require_clean=False)[0],
            })
            if record["source_after_build"] != source_record:
                fail("Repository source changed while the committed snapshot was building.")
            write_json(record_path, record, private=True)
        except (OSError, plistlib.InvalidFileException, subprocess.CalledProcessError, ValueError, KeyError, TypeError) as error:
            mark_failure(record, record_path, "build-or-artifact-check", str(error))
            fail(f"Public build failed; build {build} remains consumed: {error}")
        except SystemExit as error:
            mark_failure(record, record_path, "build-or-artifact-check", str(error))
            raise

        print(f"Unsigned app: {app}")
        print(f"Public build evidence: {record_path}")
        print(f"Candidate folder: {output_root}")


if __name__ == "__main__":
    main()
