#!/bin/bash

# Snowflake host
SNOWFLAKE_HOST="aj27118.cn-northwest-1.aws.snowflakecomputing.cn"

# run python file to get JWT Token
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JWT_TOKEN=$(python3 "$SCRIPT_DIR/generate_jwt.py" 2>/dev/null)
if [[ -z "$JWT_TOKEN" || "$JWT_TOKEN" == "null" ]]; then
  echo "status=failure reason=jwt_generation_failed"
  exit 1
fi

# define SQL query to create XS Warehouse
SQL_CREATE="CREATE WAREHOUSE IF NOT EXISTS CLOUDPROBER_WH WITH WAREHOUSE_SIZE = 'XSMALL' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE;"
JSON_PAYLOAD_CREATE=$(jq -n --arg sql "$SQL_CREATE" '{statement: $sql}')

# send API request to create Warehouse
RESPONSE_CREATE=$(curl -s -X POST "https://${SNOWFLAKE_HOST}/api/v2/statements" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: KEYPAIR_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$JSON_PAYLOAD_CREATE")

# receive Snowflake API response and check for errors
if [[ -z "$RESPONSE_CREATE" ]]; then
  echo "status=failure reason=no_api_response"
  exit 1
fi

# Check for API errors first
ERROR_MESSAGE=$(echo "$RESPONSE_CREATE" | jq -r '.message // empty')
if [[ -n "$ERROR_MESSAGE" ]]; then
  echo "status=failure reason=api_error message=$ERROR_MESSAGE"
  exit 1
fi

# Check for successful warehouse creation
STATUS_MESSAGE=$(echo "$RESPONSE_CREATE" | jq -r '.data[0][0] // empty')
RESULT_SET_TYPE=$(echo "$RESPONSE_CREATE" | jq -r '.resultSetMetaData.resultSetType // empty')

if [[ "$STATUS_MESSAGE" == *"successfully created"* ]] || [[ "$RESULT_SET_TYPE" == "DDL" ]]; then
  echo "status=success message=warehouse_created"
else
  echo "status=failure reason=unexpected_response data=$STATUS_MESSAGE"
  exit 1
fi

# Define SQL query to delet Warehouse
SQL_DELETE="DROP WAREHOUSE IF EXISTS CLOUDPROBER_WH;"
JSON_PAYLOAD_DELETE=$(jq -n --arg sql "$SQL_DELETE" '{statement: $sql}')

# send API request to delet Warehouse
RESPONSE_DELETE=$(curl -s -X POST "https://${SNOWFLAKE_HOST}/api/v2/statements" \
  -H "Authorization: Bearer $JWT_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: KEYPAIR_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d "$JSON_PAYLOAD_DELETE")

exit 0