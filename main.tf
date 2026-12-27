# tf-molecule-s3-static-site-aws
# Composes: S3 Bucket + Public Access Block + Encryption + Website Config + CORS + Policy + Notification (opt) + Lifecycle (opt)
# Purpose: S3 static website hosting with security baseline, CORS, and optional event notifications

# --- Core: S3 Bucket ---
module "bucket" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-aws.git?ref=v1.0.4"
  context = module.this.context

  force_destroy = var.force_destroy
}

# --- Security: Public Access Block (always — CloudFront/policy grants access, not ACLs) ---
module "public_access_block" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-public-access-block-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id               = module.bucket.bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  depends_on = [module.bucket]
}

# --- Security: Encryption (AES256 default for static assets) ---
module "encryption" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-encryption-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id          = module.bucket.bucket_id
  sse_algorithm      = var.sse_algorithm
  kms_master_key_id  = var.kms_key_id
  bucket_key_enabled = var.bucket_key_enabled

  depends_on = [module.bucket]
}

# --- Website Configuration (always — defines index + error docs) ---
module "website_configuration" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-website-configuration-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id      = module.bucket.bucket_id
  index_document = var.index_document
  error_document = var.error_document

  depends_on = [module.bucket]
}

# --- CORS Configuration (always — web apps need cross-origin headers) ---
module "cors_configuration" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-cors-configuration-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id  = module.bucket.bucket_id
  cors_rules = var.cors_rules

  depends_on = [module.bucket]
}

# --- Bucket Policy (always — grant read access to CloudFront or public) ---
module "bucket_policy" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-policy-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id = module.bucket.bucket_id
  policy    = var.bucket_policy

  depends_on = [module.bucket]
}

# --- Lifecycle Configuration (optional — cleanup old deploy artifacts) ---
module "lifecycle_configuration" {
  source = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-lifecycle-configuration-aws.git?ref=v1.1.1" # v1.1.1
  count  = var.enable_lifecycle ? 1 : 0

  context         = module.this.context
  bucket_id       = module.bucket.bucket_id
  lifecycle_rules = var.lifecycle_rules

  depends_on = [module.bucket]
}

# --- Notifications (optional — deploy triggers / cache invalidation) ---
module "notification" {
  source = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-notification-aws.git?ref=v1.1.0"
  count  = var.enable_notifications ? 1 : 0

  context   = module.this.context
  bucket_id = module.bucket.bucket_id

  lambda_notifications = var.lambda_notifications
  sns_notifications    = var.sns_notifications
  sqs_notifications    = var.sqs_notifications

  depends_on = [module.bucket]
}
