packer {
  required_plugins {
    amazon = {
      version = ">= 1.0.0"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

# Variables
variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "cn-northwest-1"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for building"
  default     = "t2.medium"
}

variable "ssh_username" {
  type        = string
  description = "SSH username for the base AMI"
  default     = "ec2-user"
}

variable "base_ami_filter" {
  type        = string
  description = "Filter for base AMI"
  default     = "amzn2-ami-hvm-*-x86_64-gp2"
}

variable "ami_name" {
  type        = string
  description = "Name of the resulting AMI"
  default     = "prometheus-grafana-{{timestamp}}"
}

# Data sources - Use Amazon Linux 2
data "amazon-ami" "amazon_linux" {
  filters = {
    name                = var.base_ami_filter
    root-device-type    = "ebs"
    virtualization-type = "hvm"
  }
  most_recent = true
  owners      = ["amazon"]
  region      = var.aws_region
}

# Build configuration
source "amazon-ebs" "prometheus_grafana" {
  region          = var.aws_region
  source_ami      = data.amazon-ami.amazon_linux.id
  instance_type   = var.instance_type
  ssh_username    = var.ssh_username
  ami_name        = var.ami_name
  ami_description = "Prometheus and Grafana AMI with CloudProber failure monitoring dashboards - Built with Packer"
  
  # Security group allowing SSH access
  temporary_security_group_source_cidrs = ["0.0.0.0/0"]
  
  tags = {
    Name        = "prometheus-grafana-ami"
    Environment = "monitoring"
    Built_with  = "packer"
    Built_by    = "terraform-snowbridge"
  }
}

# Build provisioners
build {
  name = "prometheus-grafana-build"
  sources = [
    "source.amazon-ebs.prometheus_grafana"
  ]

  # Update system and install dependencies
  provisioner "shell" {
    inline = [
      "sudo yum update -y",
      "sudo yum install -y wget curl tar gzip",
      "echo 'System updated and basic tools installed'"
    ]
  }

  # Upload Prometheus backup file
  provisioner "file" {
    source      = "prometheus-backup.tar.gz"
    destination = "/tmp/prometheus-backup.tar.gz"
  }

  # Upload Grafana backup files
  provisioner "file" {
    source      = "grafana-full-backup.tar.gz"
    destination = "/tmp/grafana-full-backup.tar.gz"
  }

  provisioner "file" {
    source      = "grafana-config-backup.tar.gz"
    destination = "/tmp/grafana-config-backup.tar.gz"
  }

  # Install Prometheus
  provisioner "shell" {
    script = "install-prometheus.sh"
  }

  # Install Grafana
  provisioner "shell" {
    script = "install-grafana.sh"
  }

  # Upload configuration files
  provisioner "file" {
    source      = "config"
    destination = "/tmp/"
  }

  # Upload Grafana dashboard
  provisioner "file" {
    source      = "grafana-dashboards"
    destination = "/tmp/"
  }

  # Configure services
  provisioner "shell" {
    script = "configure-services.sh"
  }

  # Setup Grafana configuration
  provisioner "shell" {
    script = "setup-grafana-config.sh"
  }

  # Final system preparations
  provisioner "shell" {
    inline = [
      "echo 'Prometheus and Grafana AMI build completed!'",
      "echo 'Prometheus version:' && /usr/local/bin/prometheus --version | head -1",
      "echo 'Grafana version: Production with CloudProber monitoring dashboards'",
      "echo 'Services enabled but not started during build'",
      "echo 'Use configure-prometheus.sh script to set CloudProber IP after deployment'",
      "echo 'Service ports: Prometheus=9090, Grafana=3000'",
      "echo 'Default Grafana credentials: admin/admin'",
      "echo 'CloudProber dashboards included:'",
      "echo '  - stage_creation: Monitors Snowflake stage creation failures (10m window, alert >5)'",
      "echo '  - snowsight: Monitors Snowflake platform access failures (5m window, alert >5)'",
      "echo 'Dashboard queries: floor(increase(failure{probe=\"probe_name\"}[time_window]))'"
    ]
  }
}