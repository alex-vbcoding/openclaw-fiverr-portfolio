# Plex & Jellyfin Media Control

Control your Plex or Jellyfin media server through natural language - search, play, manage libraries, and get recommendations.

## Trigger Conditions

Use this skill when the user wants to:
- Search for movies, TV shows, or music
- Play media on specific devices/clients
- Browse or organize libraries
- Get watch history or recommendations
- Manage playlists or collections
- Check server status or transcoding
- Download or sync content offline

Keywords: "play", "watch", "find movie", "TV show", "Plex", "Jellyfin", "media server", "cast to", "continue watching"

## Instructions

### Supported Platforms

- **Plex Media Server** (via REST API)
- **Jellyfin** (via REST API)
- Both can be used simultaneously for multi-server setups

### Setup

1. Configure server details in `references/media-config.json`
2. For Plex: Generate X-Plex-Token from account settings
3. For Jellyfin: Create API key from dashboard
4. Run `scripts/discover-clients.sh` to find playback devices

### Basic Operations

**Search library (Plex):**
```bash
PLEX_URL="http://plex.local:32400"
TOKEN="your-plex-token"

curl -X GET "$PLEX_URL/search?query=inception&X-Plex-Token=$TOKEN" | \
  jq '.MediaContainer.Metadata[] | {title, year, rating}'
```

**Search library (Jellyfin):**
```bash
JF_URL="http://jellyfin.local:8096"
API_KEY="your-api-key"

curl -X GET "$JF_URL/Items?searchTerm=inception&api_key=$API_KEY" | \
  jq '.Items[] | {Name, ProductionYear, CommunityRating}'
```

**Play content on device (Plex):**
```bash
# Get client machine identifier first
CLIENT_ID="abc123"
MEDIA_KEY="/library/metadata/12345"

curl -X GET "$PLEX_URL/player/playback/playMedia?key=$MEDIA_KEY&machineIdentifier=$CLIENT_ID&X-Plex-Token=$TOKEN"
```

**Get currently watching (Plex):**
```bash
curl -X GET "$PLEX_URL/status/sessions?X-Plex-Token=$TOKEN" | \
  jq '.MediaContainer.Metadata[] | {
    user: .User.title,
    title: .title,
    progress: .viewOffset,
    device: .Player.device
  }'
```

**Recently added (Jellyfin):**
```bash
curl -X GET "$JF_URL/Users/{userId}/Items/Latest?api_key=$API_KEY&Limit=10" | \
  jq '.[] | {Name, PremiereDate, Type}'
```

### Common Commands

#### Continue Watching
```bash
# Plex: Get in-progress items
curl -X GET "$PLEX_URL/library/onDeck?X-Plex-Token=$TOKEN"
```

#### Get Recommendations
```bash
# Plex: Similar items
curl -X GET "$PLEX_URL/library/metadata/{ratingKey}/similar?X-Plex-Token=$TOKEN"
```

#### Mark as Watched/Unwatched
```bash
# Plex: Mark watched
curl -X GET "$PLEX_URL/:/scrobble?key={ratingKey}&identifier=com.plexapp.plugins.library&X-Plex-Token=$TOKEN"

# Plex: Mark unwatched
curl -X GET "$PLEX_URL/:/unscrobble?key={ratingKey}&identifier=com.plexapp.plugins.library&X-Plex-Token=$TOKEN"
```

#### Library Statistics
```bash
# Plex: Get library counts
curl -X GET "$PLEX_URL/library/sections?X-Plex-Token=$TOKEN" | \
  jq '.MediaContainer.Directory[] | {title, type, count: .Location[0].count}'
```

### Device Control

**List available clients:**
```bash
# Plex
curl -X GET "$PLEX_URL/clients?X-Plex-Token=$TOKEN" | \
  jq '.MediaContainer.Server[] | {name, host, product}'
```

**Playback controls:**
```bash
# Play/Pause
curl -X GET "$PLEX_URL/player/playback/pause?X-Plex-Token=$TOKEN&machineIdentifier=$CLIENT_ID"

# Stop
curl -X GET "$PLEX_URL/player/playback/stop?X-Plex-Token=$TOKEN&machineIdentifier=$CLIENT_ID"

# Skip forward 30 seconds
curl -X GET "$PLEX_URL/player/playback/skipNext?X-Plex-Token=$TOKEN&machineIdentifier=$CLIENT_ID"
```

### Smart Search

The skill understands natural queries:

- "Show me action movies from the 2000s" → Filter by genre + year range
- "Unwatched episodes of The Office" → Filter by series + watch status
- "4K movies" → Filter by resolution
- "Movies with Tom Hanks" → Search by actor
- "Highly rated sci-fi" → Filter by genre + rating threshold

### Playlist Management

**Create playlist (Plex):**
```bash
curl -X POST "$PLEX_URL/playlists?type=video&title=Movie%20Night&smart=0&X-Plex-Token=$TOKEN"
```

**Add items to playlist:**
```bash
curl -X PUT "$PLEX_URL/playlists/{playlistId}/items?uri={itemUri}&X-Plex-Token=$TOKEN"
```

### Server Management

**Check server health:**
```bash
# Plex
curl -X GET "$PLEX_URL/servers?X-Plex-Token=$TOKEN"

# Jellyfin
curl -X GET "$JF_URL/System/Info?api_key=$API_KEY"
```

**Active transcodes:**
```bash
curl -X GET "$PLEX_URL/transcode/sessions?X-Plex-Token=$TOKEN" | \
  jq '.MediaContainer.Video[] | {
    title,
    videoDecision,
    audioDecision,
    progress: .TranscodeSession.progress
  }'
```

### Advanced Features

**Tautulli Integration (for Plex stats):**
```bash
# Get watch history
curl -X GET "http://tautulli.local:8181/api/v2?apikey=$TAUTULLI_KEY&cmd=get_history&length=10"
```

**Overseerr Integration (for requests):**
```bash
# Request movie
curl -X POST "http://overseerr.local:5055/api/v1/request" \
  -H "X-Api-Key: $OVERSEERR_KEY" \
  -H "Content-Type: application/json" \
  -d '{"mediaType": "movie", "mediaId": 550}'
```

**Sonarr/Radarr (for downloads):**
```bash
# Add movie to Radarr
curl -X POST "http://radarr.local:7878/api/v3/movie" \
  -H "X-Api-Key: $RADARR_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Inception",
    "qualityProfileId": 1,
    "titleSlug": "inception-2010",
    "tmdbId": 27205,
    "rootFolderPath": "/movies",
    "monitored": true,
    "addOptions": {"searchForMovie": true}
  }'
```

### Best Practices

1. **Cache library metadata** - Don't re-scan on every query
2. **Use fuzzy matching** - "incpetion" should still find "Inception"
3. **Consider transcoding load** - Warn if too many active streams
4. **Respect remote play limits** - Check bandwidth before remote playback
5. **Verify device availability** - Check client status before playback commands

### Error Handling

- **401 Unauthorized:** Token expired or invalid
- **404 Not Found:** Item doesn't exist in library
- **Device unavailable:** Client offline or unreachable
- **Transcoding failed:** Check server resources

## Configuration

See `references/media-config.json` for server URLs and credentials.

## References

- `references/media-config.json` - Server connection details
- `references/device-map.json` - Friendly names for clients
- `scripts/discover-clients.sh` - Find available playback devices
- `scripts/sync-libraries.sh` - Update cached library metadata

## Limitations

- Remote playback requires port forwarding or Plex Pass
- Some clients don't support remote control API
- Transcoding requires sufficient server resources
- 4K HDR playback may require direct play (no transcode)

## Example Interactions

**User:** "Play Inception on the living room TV"  
**Agent:** *Searches library, finds movie, initiates playback*  
"✓ Playing 'Inception' (2010) on Living Room Roku. Enjoy!"

**User:** "What should I watch tonight?"  
**Agent:** *Analyzes watch history and generates recommendations*  
"Based on your recent sci-fi favorites, I recommend:
1. 'Arrival' (2016) - 94% RT, 2h runtime
2. 'Ex Machina' (2014) - 92% RT, 1h 48m
3. 'Blade Runner 2049' (2017) - 87% RT, 2h 44m

Which interests you?"

**User:** "Show me unwatched episodes of The Office"  
**Agent:** *Filters TV library*  
"You have 47 unwatched episodes of 'The Office':
- Season 3: 12 episodes remaining
- Season 4: 19 episodes remaining
- Season 5: 16 episodes remaining

Continue from S03E14 'The Return'?"

**User:** "Is anyone watching right now?"  
**Agent:** *Checks active sessions*  
"Yes, 2 active streams:
1. Sarah watching 'Stranger Things S04E05' on iPhone (42% complete)
2. Guest watching 'The Matrix' on Living Room TV (transcoding to 1080p)

Server CPU: 45%, no issues."
