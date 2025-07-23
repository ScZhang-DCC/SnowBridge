
output "cloudprober_1_public_dns" {
  description = "Public IPv4 DNS for the cloudprober-1 instance."
  value       = aws_instance.cloudprober_1.public_dns
}

output "prometheus_grafana_1_public_dns" {
  description = "Public IPv4 DNS for the prometheus_grafana-1 instance."
  value       = aws_instance.prometheus_grafana_1.public_dns
}

output "lambda_function_name" {
  description = "The name of the created Lambda function."
  value       = aws_lambda_function.trigger_calls_to_feishu_1.function_name
}

output "sns_topic_arn" {
  description = "The ARN of the created SNS topic."
  value       = aws_sns_topic.grafana_alerts_topic_1.arn
}

output "cloudprober_ami_used" {
  description = "The AMI ID used for the CloudProber instance."
  value       = local.cloudprober_ami
}

output "cloudprober_ami_source" {
  description = "Source of the CloudProber AMI (custom or fallback)."
  value       = "custom-packer-built"
}
