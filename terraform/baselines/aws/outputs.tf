output "trail_name" {
  value       = aws_cloudtrail.mgmt.name
  description = "Name of the lab management-event trail."
}

output "trail_bucket" {
  value       = aws_s3_bucket.trail.id
  description = "Dedicated lab log destination."
}

output "securityhub_account_id" {
  value       = aws_securityhub_account.this.id
  description = "Account identifier for the lab Security Hub resource."
  sensitive   = true
}

output "securityhub_standards" {
  value = {
    nist_800_53 = aws_securityhub_standards_subscription.nist_800_53.standards_arn
    fsbp        = aws_securityhub_standards_subscription.fsbp.standards_arn
  }
  description = "Standards declared by this baseline."
}
