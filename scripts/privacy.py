#!/usr/bin/env python3
"""Offline privacy checks for the Git index, outgoing history and published files."""
import argparse
import binascii
import os
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
import sys
import urllib.parse


class PrivacyError(ValueError):
    pass


def require(ok, reason):
    if not ok:
        raise PrivacyError(reason)


def git(*args):
    return subprocess.check_output(["git", *args])


# No system profiles, EXIF, free text, timestamps, or arbitrary ancillary data.
PNG_HEADER = b"\x89PNG\r\n\x1a\n"
PNG_ALLOWED = {b"IHDR", b"PLTE", b"tRNS", b"IDAT", b"IEND", b"sRGB"}


def check_png(data):
    require(data.startswith(PNG_HEADER), "Not a PNG")
    pos = 8
    types = []
    while pos < len(data):
        require(pos + 12 <= len(data), "Truncated PNG")
        n, kind = struct.unpack_from(">I4s", data, pos)
        end = pos + 8 + n
        require(end + 4 <= len(data), "Incomplete PNG chunk")
        require(kind in PNG_ALLOWED, "Unexpected PNG metadata. Regenerate with the preview renderer.")
        crc, = struct.unpack_from(">I", data, end)
        require(crc == binascii.crc32(data[pos+4:end]), "Bad PNG checksum")
        if kind == b"sRGB":
            require(n == 1 and data[pos+8] <= 3, "Bad sRGB marker")
        types.append(kind)
        pos = end + 4
        if kind == b"IEND":
            require(n == 0 and pos == len(data), "Trailing PNG data")
    require(types and types[0] == b"IHDR" and types[-1] == b"IEND" and
            types.count(b"sRGB") == 1 and b"IDAT" in types, "Expected a complete sRGB PNG")


# No false positives for the generic paths used in the documentation and build scripts.
PATTERNS = {
    "local path": rb"/(?:Users|Volumes)/[\w.\-]|/private/(?:tmp|var)/[\w.\-]|/(?:var)/folders/|/home/[\w.\-]|~/(?:Documents|Desktop|Downloads)/",
    "email address": rb"\b[\w.+%-]{1,100}@(?!users\.noreply\.github\.com\b|github\.com\b)[a-z0-9.-]{1,150}\.[a-z]{2,}\b",
    "credential": rb"-----BEGIN [A-Z0-9 ]*PRIVATE KEY|github_pat_[\w-]{20,}|gh[pousr]_[a-z0-9]{28,}|(?:AKIA|ASIA)[A-Z0-9]{16}|sk-(?:proj-)?[\w-]{24,}|xox[baprs]-[\w-]{18,}|https?://[^/\s:]{2,100}:[^/\s@]{4,100}@",
}
CHECKS = [(reason, re.compile(pattern, re.I)) for reason, pattern in PATTERNS.items()]


def check_content(data):
    # Include UTF-16 paths and URL-encoded strings without printing matched data.
    raw = data.replace(b"\0", b"")
    if b"%" in raw:
        raw = urllib.parse.unquote_to_bytes(raw)
    for reason, check in CHECKS:
        require(not check.search(raw), "Possible " + reason)
    account = Path.home().name.casefold()
    if len(account) >= 5 and account not in ("runner", "admin", "developer", "build", "guest"):
        require(account.encode() not in raw.lower(), "Local account name")


def check_path(path):
    check_content(path.encode())
    p = PurePosixPath(path.lower())
    if path in (".impeccable/design.json", "scripts/Info.plist"):
        return
    local = {".agents", ".codex", ".impeccable", ".build", ".swiftpm", "deriveddata",
             "xcuserdata", "backups", "dayfold backups", "dist", ".ds_store"}
    require(not local.intersection(p.parts) and path != "PRODUCT.md" and
            not any(x.startswith((".env", "._")) or x.endswith(".app") for x in p.parts)
            and not re.search(r"\.(?:jsonl?|plist|zip|log|bak|sqlite\w*|db|key|pem|cer|p8|p12|pfx|mobileprovision|provisionprofile|local|keychain|keychain-db)$|\.local\.", p.name), "Local data or build product")


def check_file(path, data):
    if path.lower().endswith(".png"):
        check_png(data)
    else:
        require(b"\x00" not in data, "Unexpected binary file")
        data.decode("utf-8")
        check_content(data)


def check_identity(line):
    require(line.endswith(b" +0000"), "Non-UTC Git date. Commit with TZ=UTC or use git dayfold-commit.")
    if re.fullmatch(rb"GitHub <noreply@github\.com> \d+ \+0000", line):
        return
    match = re.fullmatch(rb"([\w-]+) <(?:\d+\+)?([\w-]+)@users\.noreply\.github\.com> \d+ \+0000", line)
    require(match and match[1] in (b"Dayfold", match[2]),
            "Use Dayfold or your public login with a matching GitHub no-reply address.")


def check_tree(tree, checked):
    for row in git("ls-tree", "-r", "-z", tree).split(b"\0"):
        if not row:
            continue
        meta, name = row.split(b"\t", 1)
        mode, kind, oid = meta.decode().split()
        path = name.decode()
        if (oid, path) in checked:
            continue
        try:
            require(mode in ("100644", "100755") and kind == "blob", "Link or submodule")
            check_path(path)
            check_file(path, git("cat-file", "blob", oid))
        except (PrivacyError, UnicodeError) as err:
            raise PrivacyError("File " + oid[:10] + " failed privacy checks: " +
                               (str(err) if isinstance(err, PrivacyError) else "Non-text data")) from None
        checked.add((oid, path))


def history(tips):
    if not tips:
        return
    require(git("rev-parse", "--is-shallow-repository").strip() == b"false", "Fetch full history first")
    for tip in tips:
        require(re.fullmatch(r"[a-f0-9]{40,64}", tip), "Expected a full Git object ID")
        kind = git("cat-file", "-t", tip).strip()
        require(kind in (b"tag", b"commit"), "Only commits and release tags can be pushed")
        if kind == b"tag":
            tag = git("cat-file", "tag", tip)
            check_content(tag)
            header = tag.split(b"\n\n", 1)[0].splitlines()
            require(b"type commit" in header, "Tag must point directly to a commit")
            taggers = [line[7:] for line in header if line.startswith(b"tagger ")]
            require(len(taggers) == 1, "Missing tagger")
            check_identity(taggers[0])
    checked = set()
    commits = git("rev-list", *tips).decode().splitlines()
    for commit in commits:
        raw = git("cat-file", "commit", commit)
        check_content(raw)
        header = raw.split(b"\n\n", 1)[0].splitlines()
        for key in (b"author ", b"committer "):
            lines = [line[len(key):] for line in header if line.startswith(key)]
            require(len(lines) == 1, "Invalid commit metadata")
            check_identity(lines[0])
        check_tree(commit, checked)
    print(f"Privacy checks passed for {len(commits)} commits and {len(checked)} file versions.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scope", choices=("staged", "push", "history", "files"))
    parser.add_argument("paths", nargs="*")
    args = parser.parse_args()
    if args.scope == "staged":
        for ident in ("GIT_AUTHOR_IDENT", "GIT_COMMITTER_IDENT"):
            check_identity(git("var", ident).strip())
        check_tree(git("write-tree").decode().strip(), set())
    elif args.scope == "push":
        tips = []
        for line in sys.stdin.buffer:
            local, oid, remote, previous = line.split()
            if not oid.strip(b"0"):
                continue
            check_content(remote)
            require(remote.startswith((b"refs/heads/", b"refs/tags/")), "Unexpected remote ref")
            tips.append(oid.decode())
        history(tips)
    elif args.scope == "history":
        refs = git("for-each-ref", "--format=%(objectname)", "refs/heads", "refs/tags", "refs/remotes").decode().splitlines()
        history(refs + [git("rev-parse", "HEAD").decode().strip()])
    else:
        require(args.paths, "Specify files to check")
        for path in args.paths:
            check_file(path, Path(path).read_bytes())


if __name__ == "__main__":
    try:
        main()
    except (PrivacyError, UnicodeError, subprocess.CalledProcessError) as err:
        sys.exit("Privacy check stopped: " + (str(err) if isinstance(err, PrivacyError) else "Could not verify input"))
