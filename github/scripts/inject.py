#!/usr/bin/env python3
"""
Inject a dylib into an iOS IPA and repackage it.

Steps:
  1. Unzip IPA
  2. Find Payload/*.app/<binary>
  3. Copy dylib into Payload/*.app/Frameworks/
  4. Add LC_LOAD_DYLIB to the main binary using LIEF
  5. Re-zip everything back as .ipa
"""

import argparse
import os
import shutil
import sys
import zipfile
from pathlib import Path

import lief


def find_main_binary(payload_app: Path) -> Path:
    """Find the Mach-O executable matching the app's CFBundleExecutable."""
    import plistlib
    with open(payload_app / "Info.plist", "rb") as f:
        info = plistlib.load(f)
    exe_name = info.get("CFBundleExecutable")
    if not exe_name:
        raise SystemExit("CFBundleExecutable missing in Info.plist")
    exe = payload_app / exe_name
    if not exe.is_file():
        raise SystemExit(f"Executable {exe} not found")
    return exe


def inject_dylib(binary_path: Path, dylib_name: str) -> None:
    """Add LC_LOAD_DYLIB pointing to @executable_path/Frameworks/<name>."""
    print(f"[*] Loading Mach-O: {binary_path}")
    fat = lief.MachO.parse(str(binary_path))
    if fat is None:
        raise SystemExit("Failed to parse Mach-O")

    dylib_path = f"@executable_path/Frameworks/{dylib_name}"

    for i, binary in enumerate(fat):
        # Check if already present (idempotent)
        existing = [c.name for c in binary.libraries]
        if dylib_path in existing:
            print(f"[*] Slice {i}: LC_LOAD_DYLIB already present, skipping")
            continue
        cmd = lief.MachO.DylibCommand.load_dylib(dylib_path)
        binary.add(cmd)
        print(f"[*] Slice {i}: added LC_LOAD_DYLIB {dylib_path}")

    # Write back to a temp file then replace
    tmp = binary_path.with_suffix(".patched")
    fat.write(str(tmp))
    tmp.replace(binary_path)
    os.chmod(binary_path, 0o755)


def repackage(ipa_in: Path, out_path: Path, workdir: Path) -> None:
    """Re-zip the Payload folder as an .ipa (zip, no compression on binary)."""
    print(f"[*] Repackaging to {out_path}")
    if out_path.exists():
        out_path.unlink()
    payload = workdir / "Payload"
    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
        for root, _, files in os.walk(payload):
            for name in files:
                full = Path(root) / name
                arc = full.relative_to(workdir)
                # Binary inside .app must be stored, not compressed (App Store rule)
                # For sideload signing it doesn't matter, but keep it consistent.
                compress = zipfile.ZIP_DEFLATED
                z.write(full, arc, compress_type=compress)
    print(f"[*] Wrote {out_path} ({out_path.stat().st_size / 1e6:.1f} MB)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ipa", required=True, type=Path)
    ap.add_argument("--dylib", required=True, type=Path)
    ap.add_argument("--out", required=True, type=Path)
    args = ap.parse_args()

    if not args.ipa.is_file():
        raise SystemExit(f"IPA not found: {args.ipa}")
    if not args.dylib.is_file():
        raise SystemExit(f"dylib not found: {args.dylib}")

    workdir = args.ipa.parent / "work"
    if workdir.exists():
        shutil.rmtree(workdir)
    workdir.mkdir(parents=True)

    print(f"[*] Unzipping {args.ipa}")
    with zipfile.ZipFile(args.ipa, "r") as z:
        z.extractall(workdir)

    payload = workdir / "Payload"
    if not payload.is_dir():
        raise SystemExit("No Payload/ folder in IPA")

    apps = [p for p in payload.iterdir() if p.suffix == ".app"]
    if not apps:
        raise SystemExit("No .app bundle in Payload/")
    app = apps[0]
    print(f"[*] App bundle: {app}")

    # Copy dylib into Frameworks/
    fw = app / "Frameworks"
    fw.mkdir(exist_ok=True)
    target_dylib = fw / args.dylib.name
    shutil.copy2(args.dylib, target_dylib)
    os.chmod(target_dylib, 0o755)
    print(f"[*] Copied dylib to {target_dylib}")

    # Inject LC_LOAD_DYLIB
    binary = find_main_binary(app)
    inject_dylib(binary, args.dylib.name)

    # Repackage
    repackage(args.ipa, args.out, workdir)

    # Cleanup
    shutil.rmtree(workdir)
    print("[+] Done")


if __name__ == "__main__":
    sys.exit(main())
