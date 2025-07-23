#!/bin/bash  

SNOWFLAKE_HOST="aj27118.cn-northwest-1.aws.snowflakecomputing.cn"  
WAREHOUSE="TEST"  
ROLE="ACCOUNTADMIN"  

# get JWT Token  
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JWT_TOKEN=$(python3 "$SCRIPT_DIR/generate_jwt.py" 2>/dev/null)  
if [[ -z "$JWT_TOKEN" || "$JWT_TOKEN" == "null" ]]; then  
  echo "status=failure reason=jwt_generation_failed"  
  exit 1  
fi  

# define SQL query to create Stage 
SQL_CREATE_STAGE="  
CREATE OR REPLACE STAGE TEST.PUBLIC.cloudprober  
  URL = 's3china://fake-bucket-name/fake-path/'  
  FILE_FORMAT = (TYPE = 'CSV');"  

# define JSON request  
JSON_PAYLOAD_CREATE=$(jq -n \
  --arg sql "$SQL_CREATE_STAGE" \
  --arg wh "$WAREHOUSE" \
  --arg role "$ROLE" \
  '{statement: $sql, warehouse: $wh, role: $role}')  

# send JSON request  
RESPONSE_CREATE=$(curl -s -X POST "https://${SNOWFLAKE_HOST}/api/v2/statements" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: KEYPAIR_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$JSON_PAYLOAD_CREATE")  

# check and fetch data  
if echo "$RESPONSE_CREATE" | grep -q "Stage area CLOUDPROBER successfully created."; then  
  echo "status=success reason=stage_created"  
else  
  echo "status=failure reason=stage_creation_failed"  
  echo "error_message=$(echo "$RESPONSE_CREATE" | jq -r '.message // empty')"  
  exit 1  
fi  

# define sql query to delet stage  
SQL_DROP_STAGE="DROP STAGE TEST.PUBLIC.cloudprober;"  
JSON_PAYLOAD_DROP=$(jq -n \
  --arg sql "$SQL_DROP_STAGE" \
  --arg wh "$WAREHOUSE" \
  --arg role "$ROLE" \
  '{statement: $sql, warehouse: $wh, role: $role}')  

# send request  
RESPONSE_DROP=$(curl -s -X POST "https://${SNOWFLAKE_HOST}/api/v2/statements" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: KEYPAIR_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$JSON_PAYLOAD_DROP")  

# ehco error only if delet warehouse failed 
if ! echo "$RESPONSE_DROP" | grep -q "CLOUDPROBER successfully dropped"; then  
  echo "status=failure reason=stage_dropping_failed"  
  echo "drop_error_message=$(echo "$RESPONSE_DROP" | jq -r '.message // empty')"  
fi  

exit 0