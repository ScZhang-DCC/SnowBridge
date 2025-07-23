# 🌨️ Snowbridge Monitoring Infrastructure

一个基于Terraform + Packer的自动化监控基础设施项目，专为AWS中国区域设计，用于监控Snowflake数据平台的连接性和性能。

## 📋 项目概述

本项目使用现代化的基础设施即代码(IaC)方法，自动构建和部署完整的监控堆栈：

- **🔍 CloudProber**: 网络探测和Snowflake连接监控
- **📊 Prometheus**: 时序数据收集和存储  
- **📈 Grafana**: 数据可视化和告警仪表板
- **⚡ Lambda**: 飞书告警通知集成
- **🔔 SNS**: 消息队列服务

## 🚀 快速开始

### 一键部署（推荐）

```bash
# 1. 初始化Terraform（首次运行）
terraform init

# 2. 一键部署所有资源
terraform apply

# 3. 获取访问地址
terraform output
```

### 一键清理

```bash
# 销毁所有资源（包括AMI和快照）
terraform destroy
```

## 🏗️ 架构设计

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

## 🎯 核心功能

### CloudProber 监控能力
- **Snowflake连接监控**: stage创建、snowsight访问、数据仓库操作
- **JWT认证支持**: 安全的Snowflake API访问
- **实时探测**: HTTP/HTTPS、DNS解析性能测试
- **指标暴露**: Prometheus格式的指标端点 (`:9313/metrics`)

### Grafana 可视化仪表板
- **失败监控面板**:
  - `stage_creation`: Snowflake stage创建失败监控 (10分钟窗口)
  - `snowsight`: Snowflake平台访问失败监控 (5分钟窗口)
- **实时告警**: 自定义阈值告警 (>5失败触发，<1解除)
- **历史趋势**: 长期性能趋势分析

### 自动化部署
- **集成工作流**: Terraform自动管理AMI构建和基础设施部署
- **版本控制**: 基于文件变更的自动AMI重构建
- **一键清理**: 自动清理所有资源包括AMI和快照

## 📂 项目结构

```
snowbridge/
├── README.md                     # 项目主文档
├── CLAUDE.md                     # Claude Code使用指南
├── main.tf                       # 主要基础设施资源
├── variables.tf                  # Terraform变量定义
├── outputs.tf                    # 输出变量
├── terraform.tfvars              # 实际配置值
├── packer-integration.tf         # Packer与Terraform集成
├── ami-lookup.tf.disabled        # AMI自动查找（可选）
│
├── packer/                       # AMI构建配置
│   ├── cloudprober/              # CloudProber AMI
│   │   ├── README.md
│   │   ├── cloudprober.pkr.hcl
│   │   ├── variables.pkrvars.hcl
│   │   ├── install-*.sh          # 安装脚本
│   │   ├── binaries/             # 本地二进制文件
│   │   └── cloudprober-config/   # 配置和脚本
│   │       └── shellforcloudprober/  # Snowflake探测脚本
│   │
│   └── prometheus_grafana/       # Prometheus+Grafana AMI
│       ├── README.md
│       ├── prometheus_grafana.pkr.hcl
│       ├── install-*.sh          # 安装脚本
│       ├── config/               # 服务配置
│       └── grafana-dashboards/   # 监控仪表板
│
├── lambda/                       # Lambda函数
│   └── feishu_alert.zip          # 飞书告警集成
│
└── key-pairs/                    # SSH密钥对
    ├── cloudprober.pem
    └── prometheus_grafana.pem
```

## 🔧 配置要求

### 环境准备
1. **AWS CLI**: 配置中国区域访问权限
2. **Terraform**: >= 1.0
3. **Packer**: >= 1.7
4. **SSH密钥对**: 放置在`key-pairs/`目录

### 必需文件
- `terraform.tfvars`: AWS配置和实例参数
- `packer/cloudprober/binaries/cloudprober-tip-linux-x86_64.zip`: CloudProber二进制文件
- `packer/cloudprober/cloudprober-config/shellforcloudprober/rsa_key.pem`: Snowflake JWT密钥

### AWS权限要求
- EC2: 实例管理、AMI操作、安全组配置
- Lambda: 函数创建和执行
- SNS: 主题和订阅管理
- IAM: 角色和策略管理

## 🌐 部署后访问

### CloudProber监控
```bash
# Web状态界面
http://<cloudprober-ip>:9313/status

# Prometheus指标
http://<cloudprober-ip>:9313/metrics
```

### Grafana仪表板
```bash
# Grafana Web界面
http://<prometheus-grafana-ip>:3000
# 默认登录: admin/admin

# Prometheus Web界面  
http://<prometheus-grafana-ip>:9090
```

## 🛠️ 高级用法

### 手动AMI构建
```bash
# CloudProber AMI
cd packer/cloudprober
packer build -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl

# Prometheus+Grafana AMI
cd packer/prometheus_grafana  
packer build -var-file="variables.pkrvars.hcl" prometheus_grafana.pkr.hcl
```

### 强制AMI重建
```bash
# 标记资源需要重建
terraform taint null_resource.packer_build
terraform apply
```

### 故障排除
```bash
# 检查CloudProber服务
ssh -i key-pairs/cloudprober.pem ec2-user@<cloudprober-ip>
sudo systemctl status cloudprober
sudo journalctl -u cloudprober -f

# 检查Grafana服务
ssh -i key-pairs/prometheus_grafana.pem ec2-user@<grafana-ip>
sudo systemctl status grafana-server
```

## 📊 监控指标

### CloudProber核心指标
- `cloudprober_success`: 探测成功率
- `cloudprober_total`: 探测总数
- `failure{probe="stage_creation"}`: Snowflake Stage创建失败数
- `failure{probe="snowsight"}`: Snowflake Web访问失败数

### 告警规则
- **Stage创建告警**: `floor(increase(failure{probe="stage_creation"}[10m])) > 5`
- **Snowsight访问告警**: `floor(increase(failure{probe="snowsight"}[5m])) > 5`

## 🔒 安全考虑

- **网络访问**: 当前配置允许0.0.0.0/0访问，生产环境建议限制IP范围
- **密钥管理**: SSH密钥和JWT密钥需要妥善保管
- **IAM权限**: 遵循最小权限原则
- **数据传输**: 建议启用HTTPS和加密传输

## 🤝 贡献指南

1. Fork本仓库
2. 创建功能分支: `git checkout -b feature/new-feature`
3. 提交更改: `git commit -am 'Add new feature'`
4. 推送分支: `git push origin feature/new-feature`
5. 创建Pull Request

## 📜 许可证

本项目基于MIT许可证开源。详见[LICENSE](LICENSE)文件。

## 📞 支持与反馈

- **Issue跟踪**: [GitHub Issues](https://github.com/your-username/snowbridge/issues)
- **文档**: 查看`CLAUDE.md`获取详细技术文档
- **最佳实践**: 参考各子目录的README文件

---

⭐ 如果这个项目对你有帮助，请给个Star支持！