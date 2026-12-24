"""Filesystem-only checks for the optional Linux release-QA snapshot format."""
import tempfile
import unittest
from pathlib import Path
import durable


class SnapshotTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.out = durable.output(self.root/"qa", False)
        self.profile = self.root/"data"
        self.data = self.profile/durable.DATA
        (self.data/"mission_checkpoints").mkdir(parents=True)
        for k in ("campaign.cfg","mission_save.rrs","mission_checkpoints/m01.rrs","shader-cache"):
            (self.data/k).write_bytes(k.encode())

    def test_roundtrip_and_tamper(self):
        point = durable.seal(self.out,self.profile)
        self.assertEqual(len(point["files"]),3)
        dest=self.root/"restored"
        durable.restore(self.out,dest,point)
        self.assertEqual((dest/durable.DATA/"mission_checkpoints/m01.rrs").read_bytes(),
                         (self.data/"mission_checkpoints/m01.rrs").read_bytes())
        self.assertFalse((dest/durable.DATA/"shader-cache").exists())
        (self.out/point["folder"]/"mission_save.rrs").write_bytes(b"damage")
        with self.assertRaises(ValueError):durable.restore(self.out,self.root/"other",point)

    def test_wrong_directory_and_symlink(self):
        with self.assertRaises(FileExistsError):durable.output(self.out,False)
        alias=self.root/"alias";alias.symlink_to(self.out)
        with self.assertRaises(ValueError):durable.output(alias,True)
        point=durable.seal(self.out,self.profile)
        snap=self.out/point["folder"];(snap/"mission_save.rrs").unlink()
        (snap/"mission_save.rrs").symlink_to(self.data/"mission_save.rrs")
        with self.assertRaises(ValueError):durable.restore(self.out,self.root/"other",point)


if __name__=="__main__":unittest.main()
