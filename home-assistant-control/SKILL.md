# Home Assistant Control

Control your Home Assistant smart home through natural language commands.

## Trigger Conditions

Use this skill when the user wants to:
- Control lights, switches, thermostats, or other devices
- Activate scenes or automation scripts
- Check sensor states or device status
- Adjust climate controls or lighting
- Query device history or state changes

Keywords: "turn on", "turn off", "set temperature", "dim lights", "activate scene", "check sensor", "home status"

## Instructions

### Setup
1. Ensure Home Assistant is accessible via HTTP/HTTPS
2. Generate a long-lived access token from Home Assistant profile
3. Store credentials in `references/config.json`

### Basic Usage

**Turn devices on/off:**
```bash
curl -X POST "$HA_URL/api/services/light/turn_on" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id": "light.living_room"}'
```

**Set brightness:**
```bash
curl -X POST "$HA_URL/api/services/light/turn_on" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id": "light.bedroom", "brightness": 128}'
```

**Activate scenes:**
```bash
curl -X POST "$HA_URL/api/services/scene/turn_on" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id": "scene.movie_time"}'
```

**Check sensor state:**
```bash
curl -X GET "$HA_URL/api/states/sensor.living_room_temperature" \
  -H "Authorization: Bearer $TOKEN"
```

**Set thermostat:**
```bash
curl -X POST "$HA_URL/api/services/climate/set_temperature" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id": "climate.living_room", "temperature": 22}'
```

### Device Discovery

List all entities:
```bash
curl -X GET "$HA_URL/api/states" \
  -H "Authorization: Bearer $TOKEN" | jq '.[] | {entity_id, state, friendly_name: .attributes.friendly_name}'
```

### Common Patterns

**Morning routine:**
1. Turn on bedroom lights at 20% brightness
2. Set thermostat to 21°C
3. Activate "Morning News" scene

**Leaving home:**
1. Check all door/window sensors
2. Turn off all lights except exterior
3. Set thermostat to eco mode
4. Arm security system

**Movie time:**
1. Dim living room lights to 10%
2. Turn off dining room lights
3. Close blinds if motorized
4. Switch TV to movie mode

### Error Handling

- **404 errors:** Entity ID doesn't exist - run discovery first
- **401 errors:** Invalid or expired token - regenerate from HA profile
- **Connection refused:** Check HA URL and network connectivity
- **Service call failed:** Verify entity supports the requested service

### Best Practices

1. **Cache entity states** - Don't query same sensor repeatedly
2. **Use friendly names** - Map entity_ids to human-readable names
3. **Group related actions** - Batch API calls when possible
4. **Verify before destructive actions** - Confirm before turning off heating, etc.
5. **Handle unavailable devices** - Check state before sending commands

### Advanced Features

**Templates (for complex logic):**
```bash
curl -X POST "$HA_URL/api/template" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"template": "{{ states.light | selectattr(\"state\", \"eq\", \"on\") | list | count }}"}'
```

**Webhooks for automation:**
```bash
curl -X POST "$HA_URL/api/webhook/YOUR_WEBHOOK_ID" \
  -H "Content-Type: application/json" \
  -d '{"action": "trigger_routine", "routine": "bedtime"}'
```

## Configuration

See `references/config.json` for required settings.

## References

- `references/config.json` - Home Assistant connection details
- `references/entity-map.json` - Friendly name to entity_id mapping
- `scripts/discover-devices.sh` - Auto-discover all HA entities
- `scripts/create-scenes.sh` - Scene creation helper

## Limitations

- Requires Home Assistant API access
- Some devices may have limited control options
- Webhooks require HA configuration
- Z-Wave/Zigbee devices must be paired with HA first

## Example Interactions

**User:** "Turn on the living room lights"  
**Agent:** *Calls light.turn_on for light.living_room* "Living room lights are now on."

**User:** "Set bedroom temperature to 22 degrees"  
**Agent:** *Calls climate.set_temperature* "Bedroom thermostat set to 22°C."

**User:** "Activate movie mode"  
**Agent:** *Calls scene.turn_on for scene.movie_time* "Movie scene activated - lights dimmed, shades closed."

**User:** "What's the temperature in the living room?"  
**Agent:** *Queries sensor.living_room_temperature* "Living room is currently 21.5°C with 45% humidity."
