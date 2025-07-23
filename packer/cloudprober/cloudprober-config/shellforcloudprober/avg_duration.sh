#!/bin/bash  

SNOWFLAKE_HOST="aj27118.cn-northwest-1.aws.snowflakecomputing.cn"  

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JWT_TOKEN=$(python3 "$SCRIPT_DIR/generate_jwt.py" 2>/dev/null)  
if [[ -z "$JWT_TOKEN" || "$JWT_TOKEN" == "null" ]]; then  
  echo "status=failure reason=jwt_generation_failed"  
  exit 1  
fi  

SQL_QUERY="  
SELECT AVG(TOTAL_ELAPSED_TIME)*1.0 AS AVERAGE_TIME  
FROM (  
  SELECT TOTAL_ELAPSED_TIME   
  FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY   
  WHERE QUERY_TEXT='CREATE WAREHOUSE IF NOT EXISTS CLOUDPROBER_WH WITH WAREHOUSE_SIZE = ''XSMALL'' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE;'  
  ORDER BY START_TIME DESC   
  LIMIT 50  
);"  

JSON_PAYLOAD=$(jq -n \
  --arg sql "$SQL_QUERY" \
  --arg wh "TEST" \
  '{statement: $sql, warehouse: $wh}')  

RESPONSE=$(curl -s -X POST "https://${SNOWFLAKE_HOST}/api/v2/statements" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: KEYPAIR_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$JSON_PAYLOAD")  

 
AVERAGE_TIME=$(echo "$RESPONSE" | jq -r '.data[0][0]? // empty')  


if [[ -n "$AVERAGE_TIME" && "$AVERAGE_TIME" != "null" ]]; then  
  FORMATTED_AVG=$(printf "%.2f" $AVERAGE_TIME)  
  echo "average_elapsed_time ${FORMATTED_AVG}"  
else  
  echo "cloudprober_snowflake_error{error=\"${ERROR_MESSAGE:-unknown_error}\"} 1"  
fi  

exit 0