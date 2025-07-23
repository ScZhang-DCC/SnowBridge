
variable "aws_region" {
  description = "The AWS region where resources will be created."
  type        = string
}

# variable "cloudprober_ami" {
#   description = "The AMI ID for the cloudprober EC2 instance."
#   type        = string
# }
# Note: Commented out because we now use data source to find the latest Packer-built AMI

variable "cloudprober_ami_fallback" {
  description = "Fallback AMI ID for the cloudprober EC2 instance if no custom AMI is found."
  type        = string
}

variable "cloudprober_instance_type" {
  description = "The instance type for the cloudprober EC2 instance."
  type        = string
}

variable "cloudprober_key_name" {
  description = "The name of the key pair for the cloudprober EC2 instance."
  type        = string
}

variable "prometheus_grafana_ami" {
  description = "The AMI ID for the Prometheus/Grafana EC2 instance."
  type        = string
}

variable "prometheus_grafana_instance_type" {
  description = "The instance type for the Prometheus/Grafana EC2 instance."
  type        = string
}

variable "prometheus_grafana_key_name" {
  description = "The name of the key pair for the Prometheus/Grafana EC2 instance."
  type        = string
}

variable "lambda_function_name" {
  description = "The name of the Lambda function."
  type        = string
}

variable "lambda_iam_role_arn" {
  description = "The ARN of the IAM role for the Lambda function."
  type        = string
}

variable "lambda_handler" {
  description = "The handler for the Lambda function."
  type        = string
}

variable "lambda_runtime" {
  description = "The runtime environment for the Lambda function."
  type        = string
}

variable "lambda_zip_path" {
  description = "The path to the Lambda function's zip file."
  type        = string
}

variable "sns_topic_name" {
  description = "The name of the SNS topic."
  type        = string
}
