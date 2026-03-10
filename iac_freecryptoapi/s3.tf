resource "aws_s3_bucket" "crypto_raw" {
  bucket = var.crypto_free
}

resource "aws_s3_bucket_public_access_block" "crypto_raw_access" {
  bucket = aws_s3_bucket.crypto_raw.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "versioning_raw" {
  bucket = aws_s3_bucket.crypto_raw.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Habilita a notificacao de eventos para o EventBridge
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket = aws_s3_bucket.crypto_raw.id
  eventbridge = true
}


