"""
Lambda handler: triggered by S3 ObjectCreated events on Bucket A.
Downloads the .jpg, strips all EXIF metadata using Pillow, and
uploads the clean image to Bucket B at the same key path.
"""

import io
import logging
import os
import urllib.parse

import boto3
from PIL import Image

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3 = boto3.client("s3")

BUCKET_B = os.environ["DEST_BUCKET"]


def strip_exif(image_bytes: bytes) -> bytes:
    """
    Open a JPEG image from bytes, discard all metadata, and return
    a clean JPEG byte string.

    Pillow re-encodes the image without any Exif, IPTC, or XMP blocks
    when exif=b"" and no other metadata kwargs are passed.
    """
    with Image.open(io.BytesIO(image_bytes)) as img:
        # Convert to RGB to ensure compatibility (handles CMYK edge cases)
        rgb_img = img.convert("RGB")
        output = io.BytesIO()
        # Save without any metadata; explicitly pass empty exif block
        rgb_img.save(output, format="JPEG", exif=b"")
        return output.getvalue()


def handler(event: dict, context) -> dict:
    """
    Entry point for the Lambda function.

    Processes each S3 record in the event. Skips non-.jpg keys.
    """
    processed = []
    skipped = []

    for record in event.get("Records", []):
        bucket_a = record["s3"]["bucket"]["name"]
        # Keys are URL-encoded by S3 event notifications
        key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])

        if not key.lower().endswith(".jpg"):
            logger.info("Skipping non-jpg key: %s", key)
            skipped.append(key)
            continue

        logger.info("Processing s3://%s/%s", bucket_a, key)

        # Download original image
        response = s3.get_object(Bucket=bucket_a, Key=key)
        original_bytes = response["Body"].read()

        # Strip EXIF
        clean_bytes = strip_exif(original_bytes)

        # Upload to Bucket B at identical path
        s3.put_object(
            Bucket=BUCKET_B,
            Key=key,
            Body=clean_bytes,
            ContentType="image/jpeg",
        )

        logger.info("Saved clean image to s3://%s/%s", BUCKET_B, key)
        processed.append(key)

    return {
        "statusCode": 200,
        "processed": processed,
        "skipped": skipped,
    }
