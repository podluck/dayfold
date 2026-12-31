"""Synthetic negative checks. No access to any user's calendar or host profile."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import privacy
import package


class PrivacyTests(unittest.TestCase):
    def reject(self, check, *args):
        with self.assertRaises(privacy.PrivacyError):
            check(*args)

    def test_metadata(self):
        image = (ROOT / "docs/sunrise.png").read_bytes()
        privacy.check_png(image)
        for tag in (b"iCCP", b"eXIf", b"tEXt", b"zTXt", b"iTXt", b"tIME"):
            payload = tag + b"example"
            chunk = struct.pack(">I", 7) + payload + struct.pack(">I", zlib.crc32(payload))
            self.reject(privacy.check_png, image[:33] + chunk + image[33:])
        self.reject(privacy.check_png, image + b"extra")
        self.reject(privacy.check_file, "file.txt", image)

    def test_paths_and_contact(self):
        for path in ["Backups/note", "plan.json", "cert.p12", ".codex/hooks.json",
                     ".agents/skills/tool", ".impeccable/review/test.png", "local.db"]:
            self.reject(privacy.check_path, path)
        for data in [b"/Users/" + b"example/tmp", b"somebody" + b"@example.org",
                     b"ghp_" + b"A" * 36, b"%2FUsers%2F" + b"example", b"/home/" + b"example"]:
            self.reject(privacy.check_content, data)
        privacy.check_path(".impeccable/design.json")
        privacy.check_path("scripts/Info.plist")

    def test_times(self):
        identity = b"GitHub <noreply@github.com> 1700000000 "
        privacy.check_identity(identity + b"+0000")
        for zone in (b"+0100", b"-0300"):
            self.reject(privacy.check_identity, identity + zone)

    def test_package(self):
        with tempfile.TemporaryDirectory() as d:
            base = Path(d)
            app = base / "Dayfold.app"
            for name in package.FILES:
                path = app / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(b"icns" if name.endswith(".icns") else b"sample")
            target = base / "clean.zip"
            package.write_archive(app, target)
            with zipfile.ZipFile(target) as z:
                self.assertEqual(len(z.infolist()), 4)
                self.assertTrue(all(not i.extra and i.date_time == package.EPOCH for i in z.infolist()))
            altered = bytearray(target.read_bytes())
            altered[28] = 4  # Local header fields can differ from the central directory.
            target.write_bytes(altered)
            self.reject(package.check_archive, target)
            (app / "plan.json").write_bytes(b"{}")
            self.reject(package.write_archive, app, base / "other.zip")


if __name__ == "__main__":
    unittest.main()
