"""Checks for the isolated shelf and mirror capture."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

import stock_review as review


class StockReviewTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        size = patch.object(review, "SIZE", (282, 329))
        size.start()
        self.addCleanup(size.stop)

    def save(self, name, value):
        Image.new("RGB", review.SIZE, (value,) * 3).save(self.root / f"{name}.png")

    def test_frames_and_window(self):
        prior = self.root / "prior"
        prior.mkdir()
        for view in review.VIEWS:
            for state, value in zip(review.FIXED + review.PREVIEWS, (10, 161, 160, 10, 255, 255)):
                self.save(f"{view}-{state}", value)
            if view != "sash":
                self.save(f"prior/{view}-new", 10)
        result = review.verify(self.root, prior)
        self.assertNotIn(str(self.root), json.dumps(result))
        self.assertNotIn("reference_old", result["views"]["sash"])
        self.assertEqual(result["views"]["dusk"]["reference_old"]["changed"], 0)
        self.assertEqual(result["dusk_window"]["shelf"]["share_above_160"], 1)
        self.assertEqual(result["dusk_window"]["new"]["share_above_160"], 0)
        self.assertEqual(result["dusk_window"]["new"]["mean_luma"], 160)
        self.save("service-reset", 11)
        with self.assertRaisesRegex(ValueError, "service shelf_new"):
            review.verify(self.root)
        self.save("service-shelf", 10)
        with self.assertRaisesRegex(ValueError, "service old_shelf"):
            review.verify(self.root)

    def test_missing_or_wrong_preview(self):
        with self.assertRaisesRegex(ValueError, "Missing capture service-before"):
            review.verify(self.root)
        Image.new("RGB", (1, 1)).save(self.root / "service-before.png")
        with self.assertRaisesRegex(ValueError, "Invalid capture service-before"):
            review.verify(self.root)
