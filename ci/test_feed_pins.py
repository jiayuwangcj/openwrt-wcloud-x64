#!/usr/bin/env python3
"""Verify immutable, complete feed manifests against real local Git checkouts."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("verify-feed-pins.sh")
FEEDS = ("packages", "luci", "routing", "telephony", "video")


class FeedPinTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.manifest = self.root / "feeds.conf"
        self.sha = "a" * 40
        self.lines = [f"src-git {name} https://example.invalid/{name}.git^{self.sha}" for name in FEEDS]
        self.manifest.write_text("\n".join(self.lines) + "\n")

    def check(self, *args):
        return subprocess.run(["bash", str(SCRIPT), str(self.manifest), *map(str, args)],
                              capture_output=True, text=True, check=False)

    def test_reviewed_manifest_is_valid(self):
        self.assertEqual(self.check().returncode, 0)

    def test_moving_refs_duplicate_and_missing_feeds_are_rejected(self):
        cases = [
            [self.lines[0].replace("^" + self.sha, ";openwrt-25.12"), *self.lines[1:]],
            [*self.lines, self.lines[0]],
            self.lines[:-1],
            [self.lines[0] + " unexpected", *self.lines[1:]],
            [],
        ]
        for lines in cases:
            with self.subTest(lines=lines):
                self.manifest.write_text("\n".join(lines) + "\n")
                self.assertNotEqual(self.check().returncode, 0)

    def test_actual_checkout_must_match_every_pin(self):
        checkout = self.root / "source"
        for name in FEEDS:
            repo = checkout / "feeds" / name
            repo.mkdir(parents=True)
            subprocess.run(["git", "init", "-q", str(repo)], check=True, capture_output=True)
            subprocess.run(["git", "-C", str(repo), "-c", "user.name=Fixture",
                            "-c", "user.email=fixture@example.invalid", "commit", "-q",
                            "--allow-empty", "-m", name], check=True, capture_output=True,
                           env=dict(os.environ, GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull))
            sha = subprocess.check_output(["git", "-C", str(repo), "rev-parse", "HEAD"], text=True).strip()
            self.lines[FEEDS.index(name)] = f"src-git {name} https://example.invalid/{name}.git^{sha}"
        self.manifest.write_text("\n".join(self.lines) + "\n")
        result = self.check(checkout)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(result.stdout.splitlines()), len(FEEDS))
        self.lines[0] = f"src-git packages https://example.invalid/packages.git^{self.sha}"
        self.manifest.write_text("\n".join(self.lines) + "\n")
        result = self.check(checkout)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("FEED_COMMIT_MISMATCH: packages", result.stderr)


if __name__ == "__main__":
    unittest.main()
