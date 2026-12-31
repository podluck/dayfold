#!/usr/bin/env python3
"""Package the signed app without copying host timestamps, owners or extra fields."""
import argparse
from pathlib import Path
import stat
import struct
import zipfile

from privacy import check_content, require

EPOCH = (1980, 1, 1, 0, 0, 0)
EXECUTABLE = "Contents/MacOS/Dayfold"
FILES = (EXECUTABLE, "Contents/Info.plist", "Contents/Resources/Dayfold.icns",
         "Contents/_CodeSignature/CodeResources")
ROOT = "Dayfold.app/"


def check_member(name, data):
    check_content(data)
    if name.endswith(".icns"):
        # The bundled macOS icon may include EXIF dimensions. Reject colour
        # profiles and textual annotations, including inside the PNG members.
        require(data.startswith(b"icns"), "Invalid app icon")
        for marker in (b"iCCP", b"mmod", b"iTXt", b"tEXt", b"zTXt"):
            require(marker not in data, "Unexpected metadata in the app icon")


def write_archive(app, target):
    require(app.name == "Dayfold.app" and not app.is_symlink(), "Unexpected app path")
    contents = list(app.rglob("*"))
    require(not any(p.is_symlink() for p in contents), "Unexpected link in app bundle")
    require({p.relative_to(app).as_posix() for p in contents if p.is_file()} == set(FILES),
            "Review unexpected or missing app files")
    with zipfile.ZipFile(target, "x") as archive:
        for name in FILES:
            data = (app / name).read_bytes()
            check_member(name, data)
            info = zipfile.ZipInfo(ROOT + name, EPOCH)
            info.create_system = 3
            mode = 0o755 if name == EXECUTABLE else 0o644
            info.external_attr = (stat.S_IFREG | mode) << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    check_archive(target)


def check_archive(target):
    with zipfile.ZipFile(target) as archive, open(target, "rb") as stream:
        require(not archive.comment and sorted(archive.namelist()) == sorted(ROOT + n for n in FILES),
                "Unexpected ZIP entries or comment")
        for info in archive.infolist():
            require(info.date_time == EPOCH and not info.extra and not info.comment,
                    "Unexpected ZIP metadata")
            # Some tools record UID/GID only in the local header.
            stream.seek(info.header_offset)
            header = stream.read(30)
            time, date = struct.unpack_from("<HH", header, 10)
            require((time, date) == (0, 33) and header[28:30] == b"\0\0",
                    "Unexpected ZIP local timestamp or extra fields")
            check_member(info.filename, archive.read(info))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("--app", type=Path, help="Build and check a new ZIP from this signed app")
    args = parser.parse_args()
    if args.app:
        write_archive(args.app, args.zip)
    else:
        check_archive(args.zip)
