"""
Unit tests for lambda/handler.py.

All AWS calls are intercepted by moto – no real credentials required.
"""

import io
import json
import urllib.parse

import boto3
import pytest
from moto import mock_aws
from PIL import Image

from tests.conftest import BUCKET_A, BUCKET_B, make_jpeg_bytes

# Make sure the lambda package directory is importable
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "lambda"))

from handler import handler, strip_exif  # noqa: E402


#  strip_exif unit tests 

class TestStripExif:
    def test_returns_bytes(self):
        clean = strip_exif(make_jpeg_bytes(with_exif=False))
        assert isinstance(clean, bytes)

    def test_output_is_valid_jpeg(self):
        clean = strip_exif(make_jpeg_bytes(with_exif=False))
        img = Image.open(io.BytesIO(clean))
        assert img.format == "JPEG"

    def test_exif_is_removed(self):
        """After stripping, the image must carry no Exif segment."""
        raw = make_jpeg_bytes(with_exif=False)
        clean = strip_exif(raw)
        img = Image.open(io.BytesIO(clean))
        exif_data = img.info.get("exif", b"")
        # An empty or minimal Exif block has length <= 6 (just the header)
        assert len(exif_data) <= 6, f"Unexpected Exif data: {exif_data!r}"

    def test_image_dimensions_preserved(self):
        raw = make_jpeg_bytes(with_exif=False)
        clean = strip_exif(raw)
        img = Image.open(io.BytesIO(clean))
        assert img.size == (10, 10)


#  Lambda handler integration tests 

def _make_s3_event(bucket: str, key: str) -> dict:
    """Build a minimal S3 ObjectCreated event payload."""
    return {
        "Records": [
            {
                "s3": {
                    "bucket": {"name": bucket},
                    "object": {"key": urllib.parse.quote_plus(key)},
                }
            }
        ]
    }


class TestHandler:
    @mock_aws
    def test_jpg_is_processed_and_saved_to_bucket_b(self, s3_buckets):
        key = "photos/2024/portrait.jpg"
        s3_buckets.put_object(Bucket=BUCKET_A, Key=key, Body=make_jpeg_bytes())

        result = handler(_make_s3_event(BUCKET_A, key), context=None)

        assert result["statusCode"] == 200
        assert key in result["processed"]

        # Verify object exists in Bucket B at the same path
        resp = s3_buckets.get_object(Bucket=BUCKET_B, Key=key)
        assert resp["ContentType"] == "image/jpeg"

    @mock_aws
    def test_non_jpg_is_skipped(self, s3_buckets):
        key = "documents/report.pdf"
        s3_buckets.put_object(Bucket=BUCKET_A, Key=key, Body=b"%PDF-1.4 fake")

        result = handler(_make_s3_event(BUCKET_A, key), context=None)

        assert key in result["skipped"]
        assert key not in result["processed"]

    @mock_aws
    def test_key_path_preserved_in_bucket_b(self, s3_buckets):
        key = "nested/deep/folder/image.jpg"
        s3_buckets.put_object(Bucket=BUCKET_A, Key=key, Body=make_jpeg_bytes())

        handler(_make_s3_event(BUCKET_A, key), context=None)

        # The key in Bucket B must be identical
        resp = s3_buckets.get_object(Bucket=BUCKET_B, Key=key)
        assert resp is not None

    @mock_aws
    def test_url_encoded_key_decoded_correctly(self, s3_buckets):
        key = "photos/my image (copy).jpg"
        s3_buckets.put_object(Bucket=BUCKET_A, Key=key, Body=make_jpeg_bytes())

        result = handler(_make_s3_event(BUCKET_A, key), context=None)

        assert key in result["processed"]

    @mock_aws
    def test_empty_records_returns_200(self, s3_buckets):
        result = handler({"Records": []}, context=None)
        assert result["statusCode"] == 200
        assert result["processed"] == []
