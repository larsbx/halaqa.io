import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from check_host_replay import check, read_capture


class HostCaptureTests(unittest.TestCase):
    def test_declared_host_revision_must_match_expected_revision(self):
        capture = {"format": "halaqa.cross-circle.capture/1", "hostRevision": "rev-a", "scenarios": []}
        check(capture, [], {}, [], expected_host_revision="rev-a")
        with self.assertRaisesRegex(ValueError, "trusted host revision"):
            check(capture, [], {}, [], expected_host_revision="rev-b")

    def test_capture_bytes_must_match_expected_digest(self):
        raw = b'{"format":"halaqa.cross-circle.capture/1"}'
        digest = hashlib.sha256(raw).hexdigest()
        with TemporaryDirectory() as directory:
            path = Path(directory) / "capture.json"
            path.write_bytes(raw)
            self.assertEqual(read_capture(path, expected_capture_sha256=digest)["format"],
                             "halaqa.cross-circle.capture/1")
            path.write_bytes(raw + b" ")
            with self.assertRaisesRegex(ValueError, "trusted capture digest"):
                read_capture(path, expected_capture_sha256=digest)


if __name__ == "__main__":
    unittest.main()
