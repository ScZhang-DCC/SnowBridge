# Prometheus + Grafana Packer AMI

这个Packer配置用于构建包含Prometheus和Grafana的AMI，用于监控CloudProber数据。

## 构建步骤

1. **初始化Packer**:
   ```bash
   cd packer/prometheus_grafana
   packer init prometheus_grafana.pkr.hcl
   ```

2. **验证配置**:
   ```bash
   packer validate -var-file="variables.pkrvars.hcl" prometheus_grafana.pkr.hcl
   ```

3. **构建AMI**:
   ```bash
   packer build -var-file="variables.pkrvars.hcl" prometheus_grafana.pkr.hcl
   ```

## 包含的组件

- **Prometheus 3.1.0**: 指标收集和存储
- **Grafana 11.5.1**: 数据可视化和仪表板
- **Amazon Linux 2**: 基础操作系统

## 部署后配置

构建的AMI包含一个配置脚本，用于设置CloudProber的IP地址：

```bash
# 在实例启动后运行
sudo /usr/local/bin/configure-prometheus.sh <cloudprober-private-ip>
```

## 服务端口

- **Grafana**: 3000
- **Prometheus**: 9090

## 文件结构

- `prometheus_grafana.pkr.hcl`: 主Packer配置
- `install-prometheus.sh`: Prometheus安装脚本
- `install-grafana.sh`: Grafana安装脚本
- `configure-services.sh`: 服务配置脚本
- `config/prometheus.yml`: Prometheus配置模板
- `variables.pkrvars.hcl`: Packer变量文件

## 注意事项

1. CloudProber的IP地址需要在部署后手动配置
2. 服务默认启用但在构建时不启动
3. Grafana默认用户名/密码: admin/admin（首次登录时需要修改）