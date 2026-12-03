#!/usr/bin/env python3
"""Unit tests for tsukuyomi-orpheus native integration CLI."""

from __future__ import annotations

import importlib.machinery
import importlib.util
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

BIN_DIR = Path(__file__).resolve().parents[2] / "desktop" / "rootfs" / "usr" / "bin"


def _load_orpheus():
    path = str(BIN_DIR / "tsukuyomi-orpheus")
    loader = importlib.machinery.SourceFileLoader("tsukuyomi_orpheus", path)
    spec = importlib.util.spec_from_loader(loader.name, loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


orpheus = _load_orpheus()


class OrpheusCliTests(unittest.TestCase):
    def test_allowed_download_urls(self) -> None:
        self.assertTrue(
            orpheus.is_allowed_download_url(
                "https://github.com/alifconstantine/orpheus-release/releases/download/v1.0.0/Orpheus-1.0.0-x64.pacman"
            )
        )
        self.assertTrue(
            orpheus.is_allowed_download_url(
                "https://release-assets.githubusercontent.com/github-production-release-asset/12345"
            )
        )
        self.assertFalse(orpheus.is_allowed_download_url("http://github.com/foo.pacman"))
        self.assertFalse(orpheus.is_allowed_download_url("https://evil.example/Orpheus-1.0.0-x64.pacman"))

    def test_pacman_x64_asset_regex(self) -> None:
        self.assertIsNotNone(orpheus.PACMAN_X64_RE.search("Orpheus-1.0.0-x64.pacman"))
        self.assertIsNotNone(orpheus.PACMAN_X64_RE.search("Orpheus-v1.0.0-x86_64.pacman"))
        self.assertIsNotNone(orpheus.PACMAN_X64_RE.search("orpheus-1.0.0-1-x86_64.pkg.tar.zst"))
        self.assertIsNone(orpheus.PACMAN_X64_RE.search("Orpheus-1.0.0-arm64.pacman"))
        self.assertIsNone(orpheus.PACMAN_X64_RE.search("Orpheus-1.0.0-x64.AppImage"))

    def test_compare_versions(self) -> None:
        self.assertEqual(orpheus.compare_versions("1.1.0", "1.0.0"), 1)
        self.assertEqual(orpheus.compare_versions("v1.0.0", "1.0.0"), 0)
        self.assertEqual(orpheus.compare_versions("0.9.5", "1.0.0"), -1)

    def test_parse_sha256sums(self) -> None:
        sample = (
            "a" * 64 + "  Orpheus-1.0.0-x64.pacman\n"
            "b" * 64 + "  *Orpheus-1.0.0-x86_64.AppImage\n"
        )
        self.assertEqual(orpheus.parse_sha256sums(sample, "Orpheus-1.0.0-x64.pacman"), "a" * 64)
        self.assertIsNone(orpheus.parse_sha256sums(sample, "missing.pacman"))

    def test_build_launch_env_sets_malloc_arena_and_vm_skiko(self) -> None:
        env = orpheus.build_launch_env({"PATH": "/usr/bin"})
        self.assertEqual(env["MALLOC_ARENA_MAX"], "2")
        self.assertNotIn("SKIKO_RENDER_API", env)

        vm_env = orpheus.build_launch_env({"PATH": "/usr/bin", "TSUKUYOMI_SOFTWARE_RENDERER": "1"})
        self.assertEqual(vm_env["MALLOC_ARENA_MAX"], "2")
        self.assertEqual(vm_env["SKIKO_RENDER_API"], "SOFTWARE")

    def test_summon_noop_when_disabled_or_uninstalled(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.dict(os.environ, {"XDG_CONFIG_HOME": tmp}):
                orpheus.save_tsukuyomi_settings({"enabled": False})
                with mock.patch.object(orpheus, "detect_installed") as det:
                    self.assertEqual(orpheus.cmd_summon(), 0)
                    det.assert_not_called()
                orpheus.save_tsukuyomi_settings({"enabled": True})
                with mock.patch.object(orpheus, "detect_installed", return_value={"installed": False, "binaryPath": ""}):
                    self.assertEqual(orpheus.cmd_summon(), 0)


if __name__ == "__main__":
    unittest.main()
