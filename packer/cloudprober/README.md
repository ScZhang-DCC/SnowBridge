# CloudProber Packer AMI

这个Packer配置用于构建包含CloudProber网络监控工具的AMI，支持Snowflake连接监控和外部探测脚本。

## 构建步骤

1. **准备二进制文件**:
   ```bash
   # 确保二进制文件已下载到binaries目录
   ls binaries/cloudprober-tip-linux-x86_64.zip
   ```

2. **初始化Packer**:
   ```bash
   cd packer/cloudprober
   packer init cloudprober.pkr.hcl
   ```

3. **验证配置**:
   ```bash
   packer validate -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl
   ```

4. **构建AMI**:
   ```bash
   packer build -var-file="variables.pkrvars.hcl" cloudprober.pkr.hcl
   ```

## 包含的组件

- **CloudProber v0.14.0-17-ge701b997**: 网络探测和监控工具
- **SnowSQL v1.2.28**: Snowflake CLI工具
- **Python 3**: 支持JWT认证脚本
- **PyJWT + cryptography**: Python JWT库用于Snowflake认证
- **Amazon Linux 2023**: 基础操作系统

## 探测配置

### 内置探测
- **HTTP探测**: 标准HTTP/HTTPS连接检查
- **DNS探测**: DNS解析延迟测试

### 外部探测脚本 (shellforcloudprober/)
- **stage_creation**: Snowflake stage创建测试
- **snowsight**: Snowflake Web界面访问测试
- **create_warehouse**: 数据仓库创建测试
- **avg_duration**: 平均持续时间计算

### JWT认证支持
- **generate_jwt.py**: 生成Snowflake JWT认证Token
- **rsa_key.pem**: RSA私钥文件 (权限644)
- **rsa_key.pub**: RSA公钥文件

## 服务配置

- **服务名**: cloudprober.service
- **运行用户**: cloudprober
- **工作目录**: /home/ec2-user
- **配置文件**: /home/ec2-user/cloudprober-config/cloudprober.cfg
- **日志文件**: /home/ec2-user/cloudprober-config/cloudprober.log
- **服务端口**: 9313

## 部署后访问

```bash
# Web状态界面
http://<instance-ip>:9313/status

# Prometheus指标端点
http://<instance-ip>:9313/metrics

# 检查服务状态
systemctl status cloudprober

# 查看日志
journalctl -u cloudprober -f
```

## 文件结构

```
packer/cloudprober/
├── cloudprober.pkr.hcl              # 主Packer配置
├── variables.pkrvars.hcl            # Packer变量文件
├── install-cloudprober.sh           # CloudProber安装脚本
├── install-snowsql.sh               # SnowSQL安装脚本
├── setup-cloudprober-config.sh     # CloudProber配置脚本
├── configure-services.sh            # 系统服务配置脚本
├── binaries/                        # 二进制文件存储
│   └── cloudprober-tip-linux-x86_64.zip
└── cloudprober-config/              # CloudProber配置和脚本
    ├── cloudprober.cfg              # 主配置文件
    └── shellforcloudprober/         # 外部探测脚本
        ├── generate_jwt.py          # JWT生成脚本
        ├── stage_creation.sh        # Stage创建探测
        ├── snowsight.sh            # Snowsight访问探测
        ├── create_warehouse.sh     # 仓库创建探测
        ├── avg_duration.sh         # 持续时间计算
        ├── rsa_key.pem            # RSA私钥
        └── rsa_key.pub            # RSA公钥
```

## 关键特性

### 本地二进制上传
- 避免网络下载问题（中国区网络限制）
- 确保二进制文件完整性
- 支持自定义CloudProber版本

### 目录权限修复
- `/home/ec2-user` 目录权限设置为755
- 确保cloudprober服务用户可以访问配置文件和脚本
- RSA密钥权限设置为644支持服务访问

### 动态路径解析
- 所有脚本使用动态路径解析
- 支持不同环境下的脚本执行
- 避免硬编码路径问题

### JWT认证集成
- 预安装PyJWT和cryptography库
- 构建时测试JWT生成功能
- 支持Snowflake API认证

## 故障排除

### 服务启动失败
```bash
# 检查服务状态
systemctl status cloudprober

# 查看详细日志
journalctl -u cloudprober -n 50

# 检查配置文件
cat /home/ec2-user/cloudprober-config/cloudprober.cfg
```

### 外部探测脚本问题
```bash
# 手动测试脚本
cd /home/ec2-user/shellforcloudprober
./stage_creation.sh

# 检查JWT生成
python3 generate_jwt.py

# 验证权限
ls -la /home/ec2-user/shellforcloudprober/
```

### 网络连接问题
```bash
# 检查防火墙状态
systemctl status firewalld

# 测试端口连通性
netstat -tlnp | grep 9313

# 检查安全组配置（AWS控制台）
```

## 注意事项

1. **二进制文件**: 构建前必须确保 `binaries/cloudprober-tip-linux-x86_64.zip` 存在
2. **密钥文件**: RSA密钥对需要预先生成并放置在正确位置
3. **服务权限**: cloudprober服务以专用用户运行，需要正确的目录权限
4. **Snowflake配置**: 外部探测脚本需要有效的Snowflake连接参数
5. **安全组**: 确保AWS安全组开放9313端口用于指标访问