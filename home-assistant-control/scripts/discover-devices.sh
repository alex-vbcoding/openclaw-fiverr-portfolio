#!/bin/bash
# Discover all Home Assistant entities and create a friendly mapping

# Load config
CONFIG_FILE="$(dirname "$0")/../references/config.json"
HA_URL=$(jq -r '.homeAssistant.url' "$CONFIG_FILE")
TOKEN=$(jq -r '.homeAssistant.token' "$CONFIG_FILE")

echo "Discovering Home Assistant devices..."
echo "URL: $HA_URL"
echo ""

# Fetch all states
curl -s -X GET "$HA_URL/api/states" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" | \
  jq -r '.[] | "\(.entity_id)\t\(.state)\t\(.attributes.friendly_name // "No Name")"' | \
  column -t -s $'\t'

echo ""
echo "Total entities: $(curl -s -X GET "$HA_URL/api/states" -H "Authorization: Bearer $TOKEN" | jq '. | length')"
