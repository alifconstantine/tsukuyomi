import importlib.machinery
import importlib.util
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HARNESS_BIN = (
    Path(__file__).resolve().parents[2]
    / "desktop"
    / "rootfs"
    / "usr"
    / "bin"
    / "tsukuyomi-harness"
)


def load_harness_module():
    loader = importlib.machinery.SourceFileLoader("tsukuyomi_harness_mod", str(HARNESS_BIN))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class HarnessCliTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mod = load_harness_module()

    def test_compare_versions(self):
        self.assertEqual(self.mod.compare_versions("0.0.4", "0.0.3"), 1)
        self.assertEqual(self.mod.compare_versions("0.0.3", "0.0.3"), 0)
        self.assertEqual(self.mod.compare_versions("0.0.2", "0.0.3"), -1)
        self.assertEqual(self.mod.compare_versions("1.2.0", "0.9.9"), 1)

    def test_allowed_download_urls(self):
        self.assertTrue(
            self.mod.is_allowed_download_url(
                "https://github.com/alifconstantine/const-harness-release/releases/download/harness-v0.0.3/Const-Harness-0.0.3-x64.pacman"
            )
        )
        self.assertTrue(
            self.mod.is_allowed_download_url(
                "https://harness.const.web.id/api/app-updates/download?asset=123&tag=harness-v0.0.3"
            )
        )
        self.assertFalse(self.mod.is_allowed_download_url("http://github.com/alifconstantine/const-harness-release/releases/download/x/y"))
        self.assertFalse(self.mod.is_allowed_download_url("https://github.com/evil/repo/releases/download/v1/pkg.pacman"))
        self.assertFalse(self.mod.is_allowed_download_url("https://evil.example.com/pkg.pacman"))

    def test_parse_sha256sums(self):
        digest = "a" * 64
        content = f"{digest}  Const Harness-0.0.3-x64.pacman\n{'b'*64}  other.AppImage\n"
        self.assertEqual(self.mod.parse_sha256sums(content, "Const Harness-0.0.3-x64.pacman"), digest)
        self.assertIsNone(self.mod.parse_sha256sums(content, "missing.pacman"))

    def test_pacman_x64_asset_regex(self):
        self.assertIsNotNone(self.mod.PACMAN_X64_RE.search("Const.Harness-0.0.3-x64.pacman"))
        self.assertIsNotNone(self.mod.PACMAN_X64_RE.search("Const Harness-0.0.3-x86_64.pacman"))
        self.assertIsNotNone(self.mod.PACMAN_X64_RE.search("const-harness_0.0.3_amd64-1.pacman"))
        self.assertIsNone(self.mod.PACMAN_X64_RE.search("Const.Harness-0.0.3-arm64.pacman"))
        self.assertIsNone(self.mod.PACMAN_X64_RE.search("Const.Harness-0.0.3-x86_64.AppImage"))

    def test_build_launch_args_includes_keyring_and_vm_guard(self):
        with mock.patch.dict(os.environ, {"TSUKUYOMI_SOFTWARE_RENDERER": "0", "TSUKUYOMI_VM": "0"}, clear=False):
            args = self.mod.build_launch_args("/opt/Const Harness/const-harness", [])
            self.assertIn("--password-store=gnome-libsecret", args)
            self.assertIn("--ozone-platform-hint=auto", args)
            self.assertNotIn("--disable-gpu-compositing", args)

        with mock.patch.dict(os.environ, {"TSUKUYOMI_SOFTWARE_RENDERER": "1"}, clear=False):
            args = self.mod.build_launch_args("/opt/Const Harness/const-harness", ["--foo"])
            self.assertIn("--disable-gpu-compositing", args)
            self.assertEqual(args[-1], "--foo")

    def test_set_model_and_automation_writes_config_and_hub_status(self):
        with tempfile.TemporaryDirectory() as tmp:
            fake_home = Path(tmp)
            with mock.patch.object(Path, "home", return_value=fake_home):
                h_dir = fake_home / ".const" / "harness"
                h_dir.mkdir(parents=True, exist_ok=True)
                (h_dir / "hub-status.json").write_text(json.dumps({"loggedIn": True, "activeModel": "old"}), encoding="utf-8")

                rc = self.mod.cmd_set_model("const-router", "claude-sonnet-5.5")
                self.assertEqual(rc, 0)
                cfg = json.loads((h_dir / "config.json").read_text(encoding="utf-8"))
                snap = json.loads((h_dir / "hub-status.json").read_text(encoding="utf-8"))
                self.assertEqual(cfg["activeProvider"], "const")
                self.assertEqual(cfg["activeModel"], "claude-sonnet-5.5")
                self.assertGreater(cfg["hubModelUpdatedAt"], 0)
                self.assertEqual(snap["activeModel"], "claude-sonnet-5.5")

                rc2 = self.mod.cmd_set_automation("computer", "true")
                self.assertEqual(rc2, 0)
                cfg2 = json.loads((h_dir / "config.json").read_text(encoding="utf-8"))
                self.assertTrue(cfg2["enableComputerUse"])

    def test_summon_noop_when_disabled_or_uninstalled(self):
        with mock.patch.object(self.mod, "detect_installed", return_value={"installed": False, "binaryPath": None}), \
             mock.patch.object(self.mod, "cmd_launch") as mock_launch:
            self.assertEqual(self.mod.cmd_summon(), 0)
            mock_launch.assert_not_called()

        with mock.patch.object(self.mod, "detect_installed", return_value={"installed": True, "binaryPath": "/usr/bin/const-harness"}), \
             mock.patch.object(self.mod, "load_tsukuyomi_settings", return_value={"enabled": False}), \
             mock.patch.object(self.mod, "cmd_launch") as mock_launch:
            self.assertEqual(self.mod.cmd_summon(), 0)
            mock_launch.assert_not_called()


if __name__ == "__main__":
    unittest.main()
