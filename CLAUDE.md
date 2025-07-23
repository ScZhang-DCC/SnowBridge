# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Terraform infrastructure project that provisions a monitoring stack on AWS China (cn-northwest-1) region. The infrastructure includes:

- **CloudProber instance**: Network probing and monitoring (port 9313)
- **Prometheus/Grafana instance**: Metrics collection and visualization (ports 3000, 9090)
- **Lambda function**: Processes Grafana alerts and sends notifications to Feishu
- **SNS topic**: Connects Grafana alerts to Lambda function

## Key Commands

### Integrated Workflow (推荐使用)
```bash
# 一键部署 - Terraform自动构建AMI并创建基础设施
terraform apply

# 一键清理 - 删除所有资源包括AMI
terraform destroy

# 查看状态
terraform show
terraform output cloudprober_ami_id
```

### 传统Packer Operations (手动AMI构建)
```bash
# Navigate to CloudProber Packer directory
cd packer/cloudprober

# Initialize Packer
packer init cloudprober.pkr.hcl

# Validate Packer configuration
packer validate cloudprober.pkr.hcl

# Build CloudProber AMI
packer build -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl

# Build Prometheus/Grafana AMI
cd ../prometheus_grafana
packer build -var-file="variables.pkrvars.hcl" prometheus_grafana.pkr.hcl
```

### Terraform Operations
```bash
# Initialize Terraform
terraform init

# Plan infrastructure changes
terraform plan

# Apply infrastructure changes
terraform apply

# Destroy infrastructure
terraform destroy

# Format Terraform files
terraform fmt

# Validate Terraform configuration
terraform validate
```

### AWS CLI Operations
```bash
# Configure AWS credentials for China region
aws configure set region cn-northwest-1

# Test Lambda function
aws lambda invoke --function-name trigger_calls_to_feishu_1 response.json

# Check SNS topic
aws sns list-topics --region cn-northwest-1
```

## Architecture

The infrastructure follows a monitoring-alerting pattern:

1. **CloudProber EC2 Instance** (`main.tf:87-96`): Runs network probes and exposes metrics on port 9313
   - Uses custom AMI built with Packer containing CloudProber and SnowSQL
   - AMI automatically detected via data source filtering for Packer-built images
2. **Prometheus/Grafana EC2 Instance** (`main.tf:98-107`): Collects metrics from CloudProber and provides dashboards
3. **Alert Flow**: Grafana → SNS Topic → Lambda → Feishu notifications

### CloudProber自定义AMI (Packer构建)
- **Base OS**: Amazon Linux 2023
- **Installed Components**:
  - CloudProber v0.14.0-17-ge701b997 (本地上传二进制文件)
  - SnowSQL v1.2.28 (Snowflake CLI工具)
  - Python 3 + PyJWT + cryptography (JWT认证支持)
  - Custom CloudProber configuration with Snowflake probes
  - Shell scripts for external probes (`shellforcloudprober/`)
- **Service Configuration**: 
  - CloudProber作为systemd服务自动启动
  - Metrics在9313端口通过Prometheus端点提供
  - 外部探测脚本位于 `/home/ec2-user/shellforcloudprober/`
  - 配置了SnowSQL和JWT认证环境
  - 修复了目录权限问题(755)以支持服务用户访问

### Prometheus/Grafana自定义AMI (Packer构建)
- **Base OS**: Amazon Linux 2
- **Installed Components**:
  - Prometheus (从生产备份恢复)
  - Grafana (完整功能版本,非最小实现)
  - 预配置的CloudProber数据源
  - 失败监控仪表板 (stage_creation, snowsight)
- **Service Configuration**:
  - Prometheus: 9090端口
  - Grafana: 3000端口,默认凭据admin/admin
  - 自动配置的仪表板预配置系统

### Security Groups
- `cloudprober_sg`: 
  - 端口9313: CloudProber metrics访问
  - 端口22: SSH访问用于故障排除
  - 入站源: 0.0.0.0/0
- `prometheus_grafana_sg`: 
  - 端口3000: Grafana Web界面
  - 端口9090: Prometheus Web界面
  - 端口22: SSH访问用于故障排除
  - 入站源: 0.0.0.0/0

### Lambda Integration
- Function: `trigger_calls_to_feishu_1`
- Runtime: Python 3.13
- Handler: `lambda_function.lambda_handler`
- Source: `lambda/feishu_alert.zip`

## Configuration

All configuration is managed through `terraform.tfvars`:
- Uses AWS China region (`cn-northwest-1`)
- Custom AMIs for both CloudProber and Prometheus/Grafana instances
- t2.medium instance types for both services
- Pre-configured IAM role for Lambda execution

## File Structure

### Terraform核心文件
- `main.tf`: Main infrastructure resources (EC2, Lambda, SNS, Security Groups)
- `variables.tf`: Variable definitions for all configurable parameters
- `outputs.tf`: Outputs for public DNS names and resource identifiers
- `terraform.tfvars`: Actual values for variables (AWS China specific)
- `packer-integration.tf`: 集成Packer和Terraform的自动化构建逻辑

### Packer AMI构建
- `packer/cloudprober/`: CloudProber AMI构建配置
  - `cloudprober.pkr.hcl`: Main Packer configuration
  - `variables.pkrvars.hcl`: Packer variable values
  - `install-cloudprober.sh`: CloudProber installation script
  - `install-snowsql.sh`: SnowSQL installation script
  - `setup-cloudprober-config.sh`: CloudProber配置脚本
  - `configure-services.sh`: Service configuration script
  - `binaries/`: 本地二进制文件存储
  - `cloudprober-config/`: CloudProber配置文件和脚本
- `packer/prometheus_grafana/`: Prometheus/Grafana AMI构建配置
  - `prometheus_grafana.pkr.hcl`: Main Packer configuration
  - `install-prometheus.sh`: Prometheus安装脚本
  - `install-grafana.sh`: Grafana安装脚本
  - `setup-grafana-config.sh`: Grafana配置脚本
  - `grafana-dashboards/cloudprober-dashboard.json`: 失败监控仪表板

### 其他组件
- `lambda/feishu_alert.zip`: Lambda function code for Feishu notifications
- `key-pairs/`: SSH密钥对存储
- `ami-lookup.tf.disabled`: AMI自动查找配置(可选启用)

## Development Notes

- The project uses AWS China region which may have different AMI IDs and service availability
- CloudProber now uses custom Packer-built AMI instead of hardcoded AMI ID
- Lambda function processes Grafana webhook alerts and formats them for Feishu
- Security groups allow wide access (`0.0.0.0/0`) - consider restricting in production
- EC2 instances require pre-existing key pairs specified in terraform.tfvars

### Workflow for AMI Updates
1. Modify Packer scripts in `packer/cloudprober/` as needed
2. Build new AMI: `packer build -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl`
3. Terraform will automatically use the latest Packer-built AMI on next apply
4. For future custom scripts, add them to the Packer configuration before building

### AMI Fallback Mechanism
- Currently uses `cloudprober_ami_fallback` (fallback AMI) to avoid lookup errors
- This allows the infrastructure to work before building the first custom AMI
- Check `terraform output cloudprober_ami_source` to see current AMI source
- After building the first Packer AMI, follow the steps below to enable auto-detection

### Enabling Custom AMI Auto-Detection
After building your first custom AMI with Packer:

1. **Rename the AMI lookup file**:
   ```bash
   mv ami-lookup.tf.disabled ami-lookup.tf
   ```

2. **Update the locals block in main.tf**:
   ```hcl
   locals {
     cloudprober_ami = data.aws_ami.cloudprober_custom.id
   }
   ```

3. **Update the output in outputs.tf**:
   ```hcl
   output "cloudprober_ami_source" {
     description = "Source of the CloudProber AMI (custom or fallback)."
     value       = "custom-packer-built"
   }
   ```

4. **Run terraform plan/apply** to use the custom AMI

## 🚀 集成工作流程

### 优势
- **一键部署**: `terraform apply` 自动构建AMI并创建基础设施
- **一键清理**: `terraform destroy` 删除所有资源包括AMI
- **自动依赖**: EC2实例等待AMI构建完成
- **变更检测**: Packer文件变更时自动重建AMI

### 自动AMI管理
- `packer-integration.tf` 包含AMI生命周期管理逻辑
- `null_resource.packer_build` 在文件变更时触发Packer构建
- `data.aws_ami.cloudprober_packer_built` 获取构建的AMI
- 销毁时自动清理AMI和快照

### 变更检测触发文件
AMI在以下文件变更时自动重建:
- `packer/cloudprober/cloudprober.pkr.hcl`
- `packer/cloudprober/variables.pkrvars.hcl` 
- `packer/cloudprober/install-cloudprober.sh`
- `packer/cloudprober/install-snowsql.sh`
- `packer/cloudprober/setup-cloudprober-config.sh`
- `packer/cloudprober/configure-services.sh`
- `packer/cloudprober/cloudprober-config/cloudprober.cfg`

## 📊 部署后访问

### CloudProber实例
- **Web界面**: `http://<cloudprober_public_dns>:9313/status`
- **Metrics端点**: `http://<cloudprober_public_dns>:9313/metrics`

### Prometheus/Grafana实例
- **Grafana界面**: `http://<prometheus_grafana_public_dns>:3000`
  - 默认凭据: admin/admin
  - 包含CloudProber失败监控仪表板
    - **stage_creation**: 监控Snowflake stage创建失败 (10分钟窗口)
    - **snowsight**: 监控Snowflake平台访问失败 (5分钟窗口)
- **Prometheus界面**: `http://<prometheus_grafana_public_dns>:9090`

## 🔍 故障排除

### AMI构建失败
```bash
# 检查Packer日志
cd packer/cloudprober
packer validate cloudprober.pkr.hcl
```

### 强制AMI重建
```bash
# 标记资源为需要重建
terraform taint null_resource.packer_build
terraform apply
```

### 手动清理
如果destroy失败:
```bash
# 列出你的AMI
aws ec2 describe-images --owners self --region cn-northwest-1

# 手动删除AMI
aws ec2 deregister-image --image-id ami-xxxxxxxxx --region cn-northwest-1
```