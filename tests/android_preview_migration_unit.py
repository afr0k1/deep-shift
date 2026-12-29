import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import zipfile
import json
import hashlib

spec = importlib.util.spec_from_file_location("migration", Path(__file__).parents[1] / "tools/android_preview_save_migration.py")
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)

class MigrationTest(unittest.TestCase):
    def test_allowed_save_paths_only(self):
        for value in ["campaign.cfg", "campaign_position.cfg.bak", "graphics.cfg", "mission_checkpoints/m22.rrs",
                      "campaign_positions/2/belt_practice.rrs.bak", "campaign_positions/5/campaign.cfg"]:
            self.assertTrue(m.allowed(value), value)
        for value in ["../../campaign.cfg", "logs/godot.log", "campaign_positions/1/campaign.cfg", "mission_save.rrs.tmp", "private.p12", "/campaign.cfg"]:
            self.assertFalse(m.allowed(value), value)

    def test_backup_restore_no_old_writes(self):
        with tempfile.TemporaryDirectory() as d:
            archive = Path(d) / "backup.zip"
            old = {"campaign.cfg":b"profile", "mission_save.rrs":b"slot"}
            target = {}
            def paths(adb,pkg):
                return sorted(old if pkg == m.OLD else target)
            def read(adb,pkg,name):
                return (old if pkg == m.OLD else target)[name]
            def write(adb,pkg,command,*,data=None):
                self.assertEqual(pkg,m.PREVIEW)
                name=command.rsplit("files/",1)[1].removesuffix(")")
                target[name]=data
                return b""
            with patch.object(m,"require_closed"), patch.object(m,"list_saves",side_effect=paths), patch.object(m,"read_save",side_effect=read), patch.object(m,"remote",side_effect=write):
                self.assertEqual(m.backup("fake",archive),2)
                self.assertEqual(m.load_backup(archive),old)
                self.assertEqual(m.restore("fake",archive),2)
                self.assertEqual(target,old)
                with self.assertRaises(RuntimeError):m.restore("fake",archive)
                with self.assertRaises(FileExistsError):m.backup("fake",archive)

    def test_reject_traversal_and_tamper(self):
        with tempfile.TemporaryDirectory() as d:
            for name,digest in [("../campaign.cfg",hashlib.sha256(b"x").hexdigest()),("campaign.cfg","bad")]:
                p=Path(d)/"backup.zip"
                with zipfile.ZipFile(p,"w") as z:
                    z.writestr(name,b"x")
                    z.writestr(m.INDEX,json.dumps({"source":m.OLD,"files":{name:digest}}))
                with self.assertRaises(RuntimeError):m.load_backup(p)
if __name__=="__main__":unittest.main()
