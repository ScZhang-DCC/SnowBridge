# 🌨️ Snowbridge Monitoring Infrastructure

An automated monitoring infrastructure project based on Terraform + Packer, designed specifically for AWS China region to monitor Snowflake data platform connectivity and performance.

## 📋 Project Overview

This project uses modern Infrastructure as Code (IaC) approach to automatically build and deploy a complete monitoring stack:

- **🔍 CloudProber**: Network probing and Snowflake connectivity monitoring
- **📊 Prometheus**: Time-series data collection and storage  
- **📈 Grafana**: Data visualization and alerting dashboards
- **⚡ Lambda**: Feishu alert notification integration
- **🔔 SNS**: Message queue service

## 🚀 Quick Start

### One-Click Deployment (Recommended)

```bash
# 1. Initialize Terraform (first time only)
terraform init

# 2. Deploy all resources with one command
terraform apply

# 3. Get access URLs
terraform output
```

### One-Click Cleanup

```bash
# Destroy all resources (including AMIs and snapshots)
terraform destroy
```

## 🏗️ System Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   CloudProber   │────│ Prometheus      │────│    Grafana      │
│   EC2 Instance  │    │ + Grafana       │    │   Dashboards    │
│                 │    │   EC2 Instance  │    │                 │
│ ┌─────────────┐ │    └─────────────────┘    │ ┌─────────────┐ │
│ │ Snowflake   │ │                           │ │ Failure     │ │
│ │ Monitoring  │ │    ┌─────────────────┐    │ │ Monitoring  │ │
│ │ Probes      │ │    │ SNS Topic       │    │ │ Dashboards  │ │
│ └─────────────┘ │    └─────────────────┘    │ └─────────────┘ │
└─────────────────┘            │               └─────────────────┘
                                │
                    ┌─────────────────┐
                    │ Lambda Function │
                    │ Feishu Alerts   │
                    └─────────────────┘
```

## 🎯 Core Features

### CloudProber Monitoring Capabilities
- **Snowflake Connection Monitoring**: Stage creation, Snowsight access, data warehouse operations
- **JWT Authentication Support**: Secure Snowflake API access
- **Real-time Probing**: HTTP/HTTPS, DNS resolution performance testing
- **Metrics Exposure**: Prometheus-format metrics endpoint (`:9313/metrics`)

### Grafana Visualization Dashboards
- **Failure Monitoring Panels**:
  - `stage_creation`: Snowflake stage creation failure monitoring (10-minute window)
  - `snowsight`: Snowflake platform access failure monitoring (5-minute window)
- **Real-time Alerting**: Custom threshold alerts (trigger >5 failures, resolve <1)
- **Historical Trends**: Long-term performance trend analysis

### Automated Deployment
- **Integrated Workflow**: Terraform automatically manages AMI building and infrastructure deployment
- **Version Control**: Automatic AMI rebuilding based on file changes
- **One-Click Cleanup**: Automatic cleanup of all resources including AMIs and snapshots

## 📂 Project Structure

```
snowbridge/
├── README.md                     # Main project documentation
├── CLAUDE.md                     # Claude Code usage guide
├── main.tf                       # Main infrastructure resources
├── variables.tf                  # Terraform variable definitions
├── outputs.tf                    # Output variables
├── terraform.tfvars              # Actual configuration values
├── packer-integration.tf         # Packer and Terraform integration
│
├── packer/                       # AMI build configurations
│   ├── cloudprober/              # CloudProber AMI
│   │   ├── README.md
│   │   ├── cloudprober.pkr.hcl
│   │   ├── variables.pkrvars.hcl
│   │   ├── install-*.sh          # Installation scripts
│   │   ├── binaries/             # Local binary files
│   │   └── cloudprober-config/   # Configuration and scripts
│   │       └── shellforcloudprober/  # Snowflake probe scripts
│   │
│   └── prometheus_grafana/       # Prometheus+Grafana AMI
│       ├── README.md
│       ├── prometheus_grafana.pkr.hcl
│       ├── install-*.sh          # Installation scripts
│       ├── config/               # Service configurations
│       └── grafana-dashboards/   # Monitoring dashboards
│
├── lambda/                       # Lambda functions
│   └── feishu_alert.zip          # Feishu alert integration
│
└── key-pairs/                    # SSH key pairs
    ├── cloudprober.pem
    └── prometheus_grafana.pem
```

## 🔧 Configuration Requirements

### Environment Setup
1. **AWS CLI**: Configure access permissions for China region
2. **Terraform**: >= 1.0
3. **Packer**: >= 1.7
4. **SSH Key Pairs**: Place in `key-pairs/` directory

### Required Files
- `terraform.tfvars`: AWS configuration and instance parameters
- `packer/cloudprober/binaries/cloudprober-tip-linux-x86_64.zip`: CloudProber binary
- `packer/cloudprober/cloudprober-config/shellforcloudprober/rsa_key.pem`: Snowflake JWT key

### AWS Permissions Required
- EC2: Instance management, AMI operations, security group configuration
- Lambda: Function creation and execution
- SNS: Topic and subscription management
- IAM: Role and policy management

## 🌐 Post-Deployment Access

### CloudProber Monitoring
```bash
# Web status interface
http://<cloudprober-ip>:9313/status

# Prometheus metrics
http://<cloudprober-ip>:9313/metrics
```

### Grafana Dashboards
```bash
# Grafana Web interface
http://<prometheus-grafana-ip>:3000
# Default login: admin/admin

# Prometheus Web interface  
http://<prometheus-grafana-ip>:9090
```

## 🛠️ Advanced Usage

### Manual AMI Building
```bash
# CloudProber AMI
cd packer/cloudprober
packer build -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl

# Prometheus+Grafana AMI
cd packer/prometheus_grafana  
packer build -var-file="variables.pkrvars.hcl" prometheus_grafana.pkr.hcl
```

### Force AMI Rebuild
```bash
# Mark resource for rebuild
terraform taint null_resource.packer_build
terraform apply
```

### Troubleshooting
```bash
# Check CloudProber service
ssh -i key-pairs/cloudprober.pem ec2-user@<cloudprober-ip>
sudo systemctl status cloudprober
sudo journalctl -u cloudprober -f

# Check Grafana service
ssh -i key-pairs/prometheus_grafana.pem ec2-user@<grafana-ip>
sudo systemctl status grafana-server
```

## 📊 Monitoring Metrics

### CloudProber Core Metrics
- `cloudprober_success`: Probe success rate
- `cloudprober_total`: Total probe count
- `failure{probe="stage_creation"}`: Snowflake Stage creation failures
- `failure{probe="snowsight"}`: Snowflake Web access failures

### Alert Rules
- **Stage Creation Alert**: `floor(increase(failure{probe="stage_creation"}[10m])) > 5`
- **Snowsight Access Alert**: `floor(increase(failure{probe="snowsight"}[5m])) > 5`

## 🔒 Security Considerations

- **Network Access**: Current configuration allows 0.0.0.0/0 access, consider restricting IP ranges in production
- **Key Management**: SSH keys and JWT keys require proper safekeeping
- **IAM Permissions**: Follow principle of least privilege
- **Data Transmission**: Recommend enabling HTTPS and encrypted transmission

## 🤝 Contributing

1. Fork this repository
2. Create feature branch: `git checkout -b feature/new-feature`
3. Commit changes: `git commit -am 'Add new feature'`
4. Push branch: `git push origin feature/new-feature`
5. Create Pull Request

## 📜 License

This project is open source under the MIT License. See [LICENSE](LICENSE) file for details.

## 📞 Support & Feedback

- **Issue Tracking**: [GitHub Issues](https://github.com/Haolei96/jenkinstest/issues)
- **Documentation**: Check `CLAUDE.md` for detailed technical documentation
- **Best Practices**: Refer to README files in subdirectories

---

⭐ If this project helps you, please give it a Star for support!