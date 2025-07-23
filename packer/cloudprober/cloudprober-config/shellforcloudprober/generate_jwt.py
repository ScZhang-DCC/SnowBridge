import jwt
import datetime
import hashlib
import os
import sys

# 配置信息
SNOWFLAKE_ACCOUNT = "DCCTESTORG-TEST00"  # Snowflake 账号
SNOWFLAKE_USER = "CLOUDPROBER"  # Snowflake 用户
PRIVATE_KEY_PATH = "/home/ec2-user/.snowflake/keys/rsa_key.pem"  # 私钥路径
PUBLIC_KEY_PATH = "/home/ec2-user/.snowflake/keys/rsa_key.pub"  # 公钥路径

# 读取私钥和公钥
try:
    with open(PRIVATE_KEY_PATH, "rb") as key_file:
        private_key = key_file.read()
    
    with open(PUBLIC_KEY_PATH, "rb") as pub_file:
        public_key = pub_file.read()
except FileNotFoundError as e:
    print(f"ERROR: Key file not found: {e}", file=sys.stderr)
    sys.exit(1)
except Exception as e:
    print(f"ERROR: Failed to read key files: {e}", file=sys.stderr)
    sys.exit(1)

# 生成公钥指纹（SHA-256）
#public_key_fingerprint = hashlib.sha256(public_key).hexdigest()
PUBLIC_KEY_FINGERPRINT = "CdvMt5sCCIj5gVuBOHIIa3jtHp6dHbLfg/Oygl/n5oI="
#fingerprint = f"SHA256:{PUBLIC_KEY_FINGERPRINT}"



# 生成 JWT
jwt_payload = {
    "iss": f"{SNOWFLAKE_ACCOUNT}.{SNOWFLAKE_USER}.SHA256:{PUBLIC_KEY_FINGERPRINT}",
    "sub": f"{SNOWFLAKE_ACCOUNT}.{SNOWFLAKE_USER}",
    "iat": int(datetime.datetime.utcnow().timestamp()),  # 当前时间，秒级时间戳
    "exp": int(datetime.datetime.utcnow().timestamp()) + 3600,  # 60 分钟后过期
}

jwt_token = jwt.encode(jwt_payload, private_key, algorithm="RS256")

# 输出 Token
#print(jwt_payload)
print(jwt_token)
