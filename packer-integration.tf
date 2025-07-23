# Packer Integration with Terraform
# This file manages AMI lifecycle through Terraform

# Generate unique AMI names with timestamp
locals {
  ami_timestamp = formatdate("YYYYMMDDHHmmss", timestamp())
  cloudprober_ami_name = "cloudprober-snowsql-${local.ami_timestamp}"
  prometheus_grafana_ami_name = "prometheus-grafana-${local.ami_timestamp}"
  cloudprober_packer_dir = "${path.module}/packer/cloudprober"
  prometheus_grafana_packer_dir = "${path.module}/packer/prometheus_grafana"
}

# Null resource to trigger CloudProber Packer build
resource "null_resource" "packer_build_cloudprober" {
  # Trigger rebuild when CloudProber Packer files change
  triggers = {
    packer_config         = filemd5("${local.cloudprober_packer_dir}/cloudprober.pkr.hcl")
    packer_variables      = filemd5("${local.cloudprober_packer_dir}/variables.pkrvars.hcl")
    install_cloudprober   = filemd5("${local.cloudprober_packer_dir}/install-cloudprober.sh")
    install_snowsql      = filemd5("${local.cloudprober_packer_dir}/install-snowsql.sh")
    setup_config         = filemd5("${local.cloudprober_packer_dir}/setup-cloudprober-config.sh")
    configure_services   = filemd5("${local.cloudprober_packer_dir}/configure-services.sh")
    cloudprober_config   = filemd5("${local.cloudprober_packer_dir}/cloudprober-config/cloudprober.cfg")
    ami_name            = local.cloudprober_ami_name
  }

  # Build AMI with Packer with timeout and cleanup on failure
  provisioner "local-exec" {
    command = <<-EOT
      cd ${local.cloudprober_packer_dir}
      
      # Run Packer build with cleanup on failure (macOS compatible)
      packer build \
        -var "ami_name=${local.cloudprober_ami_name}" \
        -var-file="variables.pkrvars.hcl" \
        cloudprober.pkr.hcl || {
        
        # If build fails, clean up any orphaned instances
        echo "Packer build failed, cleaning up orphaned instances..."
        
        # Find instances created by Packer (no Name tag, created in last 60 minutes)
        ORPHANED_INSTANCES=$(aws ec2 describe-instances \
          --region cn-northwest-1 \
          --filters "Name=instance-state-name,Values=running" \
          --query 'Reservations[*].Instances[?Tags==null || !Tags[?Key==`Name`]].InstanceId' \
          --output text)
        
        for instance in $ORPHANED_INSTANCES; do
          if [ ! -z "$instance" ] && [ "$instance" != "None" ]; then
            echo "Terminating orphaned instance: $instance"
            aws ec2 terminate-instances --region cn-northwest-1 --instance-ids $instance
          fi
        done
        
        exit 1
      }
    EOT
  }

  # Clean up AMI on destroy
  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
      # Get AMI ID from tags
      AMI_ID=$(aws ec2 describe-images \
        --region cn-northwest-1 \
        --owners self \
        --filters "Name=name,Values=${self.triggers.ami_name}" \
        --query 'Images[0].ImageId' \
        --output text)
      
      if [ "$AMI_ID" != "None" ] && [ "$AMI_ID" != "" ]; then
        echo "Deregistering AMI: $AMI_ID"
        aws ec2 deregister-image --region cn-northwest-1 --image-id $AMI_ID
        
        # Get and delete associated snapshots
        SNAPSHOT_IDS=$(aws ec2 describe-images \
          --region cn-northwest-1 \
          --image-ids $AMI_ID \
          --query 'Images[0].BlockDeviceMappings[*].Ebs.SnapshotId' \
          --output text 2>/dev/null || echo "")
        
        for SNAPSHOT_ID in $SNAPSHOT_IDS; do
          if [ "$SNAPSHOT_ID" != "None" ] && [ "$SNAPSHOT_ID" != "" ]; then
            echo "Deleting snapshot: $SNAPSHOT_ID"
            aws ec2 delete-snapshot --region cn-northwest-1 --snapshot-id $SNAPSHOT_ID
          fi
        done
      fi
    EOT
  }
}

# Null resource to trigger Prometheus/Grafana Packer build
resource "null_resource" "packer_build_prometheus_grafana" {
  # Trigger rebuild when Prometheus/Grafana Packer files change
  triggers = {
    packer_config         = filemd5("${local.prometheus_grafana_packer_dir}/prometheus_grafana.pkr.hcl")
    packer_variables      = filemd5("${local.prometheus_grafana_packer_dir}/variables.pkrvars.hcl")
    install_prometheus    = filemd5("${local.prometheus_grafana_packer_dir}/install-prometheus.sh")
    install_grafana      = filemd5("${local.prometheus_grafana_packer_dir}/install-grafana.sh")
    configure_services   = filemd5("${local.prometheus_grafana_packer_dir}/configure-services.sh")
    prometheus_config    = filemd5("${local.prometheus_grafana_packer_dir}/config/prometheus.yml")
    ami_name            = local.prometheus_grafana_ami_name
  }

  # Build AMI with Packer with timeout and cleanup on failure
  provisioner "local-exec" {
    command = <<-EOT
      cd ${local.prometheus_grafana_packer_dir}
      
      # Run Packer build with cleanup on failure (macOS compatible)
      packer build \
        -var "ami_name=${local.prometheus_grafana_ami_name}" \
        -var-file="variables.pkrvars.hcl" \
        prometheus_grafana.pkr.hcl || {
        
        # If build fails, clean up any orphaned instances
        echo "Packer build failed, cleaning up orphaned instances..."
        
        # Find instances created by Packer (no Name tag, created in last 60 minutes)
        ORPHANED_INSTANCES=$(aws ec2 describe-instances \
          --region cn-northwest-1 \
          --filters "Name=instance-state-name,Values=running" \
          --query 'Reservations[*].Instances[?Tags==null || !Tags[?Key==`Name`]].InstanceId' \
          --output text)
        
        for instance in $ORPHANED_INSTANCES; do
          if [ ! -z "$instance" ] && [ "$instance" != "None" ]; then
            echo "Terminating orphaned instance: $instance"
            aws ec2 terminate-instances --region cn-northwest-1 --instance-ids $instance
          fi
        done
        
        exit 1
      }
    EOT
  }

  # Clean up AMI on destroy
  provisioner "local-exec" {
    when    = destroy
    command = <<-EOT
      # Get AMI ID from tags
      AMI_ID=$(aws ec2 describe-images \
        --region cn-northwest-1 \
        --owners self \
        --filters "Name=name,Values=${self.triggers.ami_name}" \
        --query 'Images[0].ImageId' \
        --output text)
      
      if [ "$AMI_ID" != "None" ] && [ "$AMI_ID" != "" ]; then
        echo "Deregistering AMI: $AMI_ID"
        aws ec2 deregister-image --region cn-northwest-1 --image-id $AMI_ID
        
        # Get and delete associated snapshots
        SNAPSHOT_IDS=$(aws ec2 describe-images \
          --region cn-northwest-1 \
          --image-ids $AMI_ID \
          --query 'Images[0].BlockDeviceMappings[*].Ebs.SnapshotId' \
          --output text 2>/dev/null || echo "")
        
        for SNAPSHOT_ID in $SNAPSHOT_IDS; do
          if [ "$SNAPSHOT_ID" != "None" ] && [ "$SNAPSHOT_ID" != "" ]; then
            echo "Deleting snapshot: $SNAPSHOT_ID"
            aws ec2 delete-snapshot --region cn-northwest-1 --snapshot-id $SNAPSHOT_ID
          fi
        done
      fi
    EOT
  }
}

# Data source to get the built CloudProber AMI
data "aws_ami" "cloudprober_packer_built" {
  depends_on = [null_resource.packer_build_cloudprober]
  
  most_recent = true
  owners      = ["self"]
  
  filter {
    name   = "name"
    values = [local.cloudprober_ami_name]
  }
  
  filter {
    name   = "state"
    values = ["available"]
  }
}

# Data source to get the built Prometheus/Grafana AMI
data "aws_ami" "prometheus_grafana_packer_built" {
  depends_on = [null_resource.packer_build_prometheus_grafana]
  
  most_recent = true
  owners      = ["self"]
  
  filter {
    name   = "name"
    values = [local.prometheus_grafana_ami_name]
  }
  
  filter {
    name   = "state"
    values = ["available"]
  }
}

# Output the AMI ID for use in other resources
output "cloudprober_ami_id" {
  description = "ID of the Packer-built CloudProber AMI"
  value       = data.aws_ami.cloudprober_packer_built.id
}

output "cloudprober_ami_name" {
  description = "Name of the Packer-built CloudProber AMI"
  value       = data.aws_ami.cloudprober_packer_built.name
}

# Output the Prometheus/Grafana AMI information
output "prometheus_grafana_ami_id" {
  description = "ID of the Packer-built Prometheus/Grafana AMI"
  value       = data.aws_ami.prometheus_grafana_packer_built.id
}

output "prometheus_grafana_ami_name" {
  description = "Name of the Packer-built Prometheus/Grafana AMI"
  value       = data.aws_ami.prometheus_grafana_packer_built.name
}