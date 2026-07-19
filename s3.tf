resource "aws_s3_bucket" "artifacts" {
  bucket_prefix = "${var.project_name}-artifacts-"

  # This is a lab artifact bucket.
  # Terraform can delete it even when it contains the WAR file.
  force_destroy = true

  tags = {
    Name = "${var.project_name}-artifacts"
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "vprofile_war" {
  bucket = aws_s3_bucket.artifacts.id
  key    = "vprofile-v2.war"

  source      = var.war_file_path
  source_hash = filemd5(var.war_file_path)

  content_type = "application/java-archive"

  tags = {
    Name = "${var.project_name}-application-war"
  }
}

resource "aws_s3_object" "db_backup" {
  bucket = aws_s3_bucket.artifacts.id
  key    = "db_backup.sql"

  source      = var.db_backup_file_path
  source_hash = filemd5(var.db_backup_file_path)

  content_type = "application/sql"

  tags = {
    Name = "${var.project_name}-database-backup"
  }
}
