# Analytics Reporter

Generate comprehensive analytics reports from multiple platforms with automated insights and anomaly detection.

## Trigger Conditions

Use this skill when the user wants to:
- Get website traffic statistics
- Compare performance across time periods
- Generate daily/weekly/monthly reports
- Identify traffic spikes or drops
- Track conversion rates and goals
- Analyze user behavior patterns
- Monitor multiple properties/sites

Keywords: "analytics", "traffic", "visitors", "conversions", "report", "stats", "performance", "page views"

## Instructions

### Supported Platforms

1. **Google Analytics 4** (via Google Analytics Data API)
2. **Plausible Analytics** (via REST API)
3. **Matomo/Piwik** (via HTTP API)
4. **Cloudflare Analytics** (via GraphQL API)
5. **Custom/Self-hosted** (generic endpoint support)

### Setup

1. Configure API credentials in `references/analytics-config.json`
2. For Google Analytics: Set up OAuth2 or service account
3. For other platforms: Generate API tokens
4. Test connection with `scripts/test-connection.sh`

### Basic Queries

**Get daily traffic (last 7 days):**
```bash
# Google Analytics 4
curl -X POST \
  "https://analyticsdata.googleapis.com/v1beta/properties/${PROPERTY_ID}:runReport" \
  -H "Authorization: Bearer ${ACCESS_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
    "dateRanges": [{"startDate": "7daysAgo", "endDate": "today"}],
    "dimensions": [{"name": "date"}],
    "metrics": [{"name": "activeUsers"}, {"name": "sessions"}]
  }'
```

**Plausible Analytics:**
```bash
curl "https://plausible.io/api/v1/stats/aggregate?site_id=${SITE_ID}&period=7d&metrics=visitors,pageviews,bounce_rate" \
  -H "Authorization: Bearer ${API_KEY}"
```

### Report Types

#### 1. Daily Summary
- Unique visitors
- Page views
- Bounce rate
- Avg session duration
- Top 5 pages
- Traffic sources

#### 2. Weekly Comparison
- Week-over-week change
- Top performing content
- Device breakdown
- Geographic distribution
- Conversion funnel

#### 3. Monthly Business Report
- Month-over-month trends
- Goal completions
- Revenue tracking (if ecommerce)
- User retention
- Campaign performance

#### 4. Real-time Alert
- Sudden traffic spikes (>200% increase)
- Server errors (4xx/5xx)
- Conversion drops (>30% decrease)
- Geographic anomalies

### Automated Insights

The skill automatically identifies:

**Traffic Patterns:**
- Unusual spikes or drops (±50% from baseline)
- Day-of-week patterns
- Hour-of-day optimization opportunities

**Content Performance:**
- Top growing pages (>100% increase)
- Declining pages (-30% or more)
- High bounce rate pages (>70%)

**User Behavior:**
- New vs returning visitor ratio changes
- Session duration trends
- Exit page analysis

**Technical Issues:**
- Pages with high load times
- Broken link indicators (404s)
- Mobile vs desktop performance gaps

### Scheduling Reports

**Daily morning report (9 AM):**
```bash
# Add to crontab or use OpenClaw scheduling
0 9 * * * /path/to/scripts/daily-report.sh
```

**Weekly summary (Monday 10 AM):**
```bash
0 10 * * 1 /path/to/scripts/weekly-report.sh
```

**Real-time monitoring (every 15 min):**
```bash
*/15 * * * * /path/to/scripts/realtime-check.sh
```

### Multi-Platform Aggregation

Combine data from multiple sources:

```bash
# Example: Get total visitors across all properties
TOTAL=$(
  (plausible_visitors + ga4_users + matomo_visits) | jq -s 'add'
)
echo "Total unique visitors across all sites: $TOTAL"
```

### Data Visualization

Generate charts and graphs:

```bash
# Using gnuplot or termgraph
cat weekly-data.csv | termgraph --title "Weekly Traffic" --color blue
```

For richer visualizations, export to:
- CSV for spreadsheets
- JSON for custom dashboards
- Markdown tables for reports
- PNG/SVG charts via gnuplot

### Error Handling

- **Rate Limits:** Implement exponential backoff
- **Invalid Credentials:** Check token expiry and refresh
- **No Data:** Verify property ID and date range
- **API Changes:** Log full responses for debugging

### Best Practices

1. **Cache results** - Don't query same period repeatedly (store in `cache/`)
2. **Batch requests** - Fetch multiple metrics in single API call
3. **Use relative dates** - "7daysAgo" instead of hardcoded dates
4. **Set reasonable defaults** - Last 7 days for quick queries
5. **Redact sensitive data** - Remove PII before logging
6. **Handle timezones** - Convert to user's local time

### Advanced Features

**Custom Metrics:**
```javascript
// Define in references/custom-metrics.json
{
  "engagement_score": "(pageviews * avg_time_on_page) / bounce_rate",
  "quality_score": "(returning_visitors / total_visitors) * 100"
}
```

**Anomaly Detection:**
```bash
# Compare today vs 7-day moving average
BASELINE=$(get_7day_avg)
TODAY=$(get_today_traffic)
CHANGE=$(echo "scale=2; (($TODAY - $BASELINE) / $BASELINE) * 100" | bc)

if [ $(echo "$CHANGE > 50" | bc) -eq 1 ]; then
  echo "⚠️ Traffic spike: +${CHANGE}% above baseline"
fi
```

**Goal Tracking:**
```bash
# Track conversions and calculate rates
CONVERSIONS=$(get_goal_completions "newsletter_signup")
VISITORS=$(get_total_visitors)
RATE=$(echo "scale=2; ($CONVERSIONS / $VISITORS) * 100" | bc)
echo "Conversion rate: ${RATE}%"
```

## Configuration

See `references/analytics-config.json` for API credentials and property IDs.

## References

- `references/analytics-config.json` - Platform credentials
- `references/custom-metrics.json` - Custom metric definitions
- `references/alert-rules.json` - Anomaly detection thresholds
- `scripts/daily-report.sh` - Automated daily summary
- `scripts/weekly-report.sh` - Weekly comparison report
- `scripts/test-connection.sh` - API connectivity test

## Limitations

- API rate limits vary by platform
- Historical data limited to retention policies
- Real-time data may have 15-60 minute delay
- Some metrics require premium tiers

## Example Interactions

**User:** "How's my website traffic today?"  
**Agent:** *Queries analytics API*  
"📊 Today's traffic (last 24h):
- 1,247 visitors (+12% vs yesterday)
- 3,891 pageviews
- Bounce rate: 42%
- Avg session: 2m 34s
- Top page: /blog/new-feature (487 views)"

**User:** "Give me a weekly report"  
**Agent:** *Generates comprehensive report*  
"📈 Week of Mar 15-21, 2026:
- Total visitors: 8,921 (+18% vs last week)
- Page views: 27,340
- Top traffic source: Organic (62%)
- Best performing page: /pricing (+340% traffic)
- Mobile traffic: 58%

🎯 Key insights:
- Blog post about AI features drove 2.1k visitors
- Newsletter conversion up 45%
- Weekend traffic 30% lower than weekdays"

**User:** "Any unusual activity in the last hour?"  
**Agent:** *Checks real-time data*  
"⚠️ Traffic spike detected!
- Current: 94 active users (5-min avg: 12)
- +683% above normal
- Source: Hacker News referral
- Target page: /blog/product-launch
- Server response time: Normal (180ms avg)"
