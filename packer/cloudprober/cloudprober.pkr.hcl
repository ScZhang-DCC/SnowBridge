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
  default     = "al2023-ami-*-x86_64"
}

variable "ami_name" {
  type        = string
  description = "Name of the resulting AMI"
  default     = "cloudprober-snowsql-{{timestamp}}"
}

# Data sources - Use Amazon Linux 2023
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
source "amazon-ebs" "cloudprober" {
  region          = var.aws_region
  source_ami      = data.amazon-ami.amazon_linux.id
  instance_type   = var.instance_type
  ssh_username    = var.ssh_username
  ami_name        = var.ami_name
  ami_description = "CloudProber AMI with SnowSQL - Built with Packer"
  
  # Security group allowing SSH access
  temporary_security_group_source_cidrs = ["0.0.0.0/0"]
  
  tags = {
    Name        = "cloudprober-snowsql-ami"
    Environment = "test"
    Built_with  = "packer"
    Built_by    = "terraform-snowbridge"
  }
}

# Build provisioners
build {
  name = "cloudprober-build"
  sources = [
    "source.amazon-ebs.cloudprober"
  ]

  # Update system and install dependencies (Amazon Linux 2023)
  provisioner "shell" {
    inline = [
      "sudo dnf update -y",
      "# Use dnf swap to replace curl-minimal with full curl properly",
      "sudo dnf swap -y curl-minimal curl",
      "# Install individual development tools instead of full group to avoid conflicts",
      "sudo dnf install -y gcc gcc-c++ make kernel-devel automake autoconf libtool",
      "sudo dnf install -y procps-ng file git wget unzip tar gzip glibc-devel",
      "# Install additional tools needed for compilation",
      "sudo dnf install -y bzip2 findutils patch which"
    ]
  }

  # Upload CloudProber binary from local
  provisioner "file" {
    source      = "binaries/cloudprober-tip-linux-x86_64.zip"
    destination = "/tmp/cloudprober-binary.zip"
  }

  # Install additional tools and Python dependencies for CloudProber
  provisioner "shell" {
    inline = [
      "# Install unzip for extracting CloudProber binary and Python pip",
      "sudo dnf install -y unzip python3-pip",
      "# Install Python JWT library for Snowflake integration",
      "sudo pip3 install PyJWT cryptography",
      "echo 'Additional tools and Python dependencies installed for CloudProber'"
    ]
  }

  # Install CloudProber (fallback script)
  provisioner "shell" {
    script = "install-cloudprober.sh"
  }

  # Install SnowSQL
  provisioner "shell" {
    script = "install-snowsql.sh"
  }

  # Upload CloudProber configuration files
  provisioner "file" {
    source      = "cloudprober-config"
    destination = "/tmp/"
  }

  # Configure CloudProber with custom config and scripts
  provisioner "shell" {
    script = "setup-cloudprober-config.sh"
  }

  # Configure services
  provisioner "shell" {
    script = "configure-services.sh"
  }
}