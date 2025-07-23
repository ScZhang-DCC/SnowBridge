# Configure the AWS Provider
provider "aws" {
  region = var.aws_region
}

# --- Security Groups ---

# Security group for the cloudprober instance
resource "aws_security_group" "cloudprober_sg" {
  name        = "cloudprober_sg"
  description = "Allow port 9313 inbound for cloudprober"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Cloudprober port"
    from_port   = 9313
    to_port     = 9313
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloudprober-sg"
  }
}

# Security group for the prometheus/grafana instance
resource "aws_security_group" "prometheus_grafana_sg" {
  name        = "prometheus_grafana_sg"
  description = "Allow ports 3000 and 9090 inbound for Prometheus/Grafana"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Grafana port"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Prometheus port"
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "prometheus-grafana-sg"
  }
}

# --- Data Sources ---

# Use Packer-built AMIs (automatically managed by Terraform)
locals {
  cloudprober_ami = data.aws_ami.cloudprober_packer_built.id
  prometheus_grafana_ami = data.aws_ami.prometheus_grafana_packer_built.id
}

# --- EC2 Instances ---

# EC2 instance for cloudprober
resource "aws_instance" "cloudprober_1" {
  depends_on = [null_resource.packer_build_cloudprober]
  
  ami                    = local.cloudprober_ami
  instance_type          = var.cloudprober_instance_type
  key_name               = var.cloudprober_key_name
  vpc_security_group_ids = [aws_security_group.cloudprober_sg.id]

  tags = {
    Name = "cloudprober-1"
  }
}

# EC2 instance for prometheus/grafana
resource "aws_instance" "prometheus_grafana_1" {
  depends_on = [null_resource.packer_build_prometheus_grafana, aws_instance.cloudprober_1]
  
  ami                    = local.prometheus_grafana_ami
  instance_type          = var.prometheus_grafana_instance_type
  key_name               = var.prometheus_grafana_key_name
  vpc_security_group_ids = [aws_security_group.prometheus_grafana_sg.id]

  # Configure CloudProber IP after instance creation
  user_data = <<-EOF
    #!/bin/bash
    # Wait for services to be ready
    sleep 30
    
    # Configure CloudProber IP
    /usr/local/bin/configure-prometheus.sh ${aws_instance.cloudprober_1.private_ip}
    
    # Start services
    systemctl start prometheus
    systemctl start grafana-server
  EOF

  tags = {
    Name = "prometheus_grafana-1"
  }
}

# --- Lambda & SNS ---

# Lambda function to be triggered by SNS
resource "aws_lambda_function" "trigger_calls_to_feishu_1" {
  function_name    = var.lambda_function_name
  role             = var.lambda_iam_role_arn
  handler          = var.lambda_handler
  runtime          = var.lambda_runtime
  filename         = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)

  tags = {
    Name = var.lambda_function_name
  }
}

# SNS topic to receive Grafana alerts
resource "aws_sns_topic" "grafana_alerts_topic_1" {
  name = var.sns_topic_name
}

# Subscription to link the SNS topic to the Lambda function
resource "aws_sns_topic_subscription" "lambda_subscription" {
  topic_arn = aws_sns_topic.grafana_alerts_topic_1.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.trigger_calls_to_feishu_1.arn
}

# Permission for SNS to invoke the Lambda function
resource "aws_lambda_permission" "sns_invoke_lambda" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.trigger_calls_to_feishu_1.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.grafana_alerts_topic_1.arn
}
