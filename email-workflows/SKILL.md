# Email Automation Suite

Intelligent email management with smart filtering, template-based responses, and multi-account support for Gmail, Outlook, and custom IMAP.

## Trigger Conditions

Use this skill when the user wants to:
- Check for new important emails
- Send templated responses
- Filter and categorize messages
- Set up auto-responses for common inquiries
- Archive or delete bulk messages
- Schedule email sending
- Extract data from emails (invoices, receipts, etc.)
- Monitor specific senders or keywords

Keywords: "email", "inbox", "send email", "reply", "unread", "messages from", "draft", "newsletter"

## Instructions

### Supported Email Providers

1. **Gmail** (via Gmail API or IMAP)
2. **Outlook/Office 365** (via Microsoft Graph API or IMAP)
3. **Custom IMAP** (any provider: ProtonMail, FastMail, etc.)
4. **Exchange** (via EWS)

### Setup

Configure credentials in `references/email-config.json`:

**Gmail (OAuth2):**
1. Enable Gmail API in Google Cloud Console
2. Create OAuth2 credentials
3. Authorize and get refresh token

**Outlook (OAuth2):**
1. Register app in Azure AD
2. Grant Mail.ReadWrite permissions
3. Get authorization code and tokens

**IMAP (username/password):**
- Standard IMAP connection (less features, universal support)

### Basic Operations

**Fetch unread messages (Gmail API):**
```bash
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=is:unread" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

**Get message details:**
```bash
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages/$MESSAGE_ID" \
  -H "Authorization: Bearer $ACCESS_TOKEN" | \
  jq '{
    from: .payload.headers[] | select(.name=="From").value,
    subject: .payload.headers[] | select(.name=="Subject").value,
    date: .payload.headers[] | select(.name=="Date").value
  }'
```

**Send email (Gmail API):**
```bash
# Construct RFC 2822 message
MESSAGE=$(cat <<EOF
From: you@gmail.com
To: recipient@example.com
Subject: Test Email

This is the email body.
EOF
)

# Base64url encode
ENCODED=$(echo -n "$MESSAGE" | base64 | tr '+/' '-_' | tr -d '=')

# Send
curl -X POST \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages/send" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"raw\": \"$ENCODED\"}"
```

**Mark as read:**
```bash
curl -X POST \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages/$MESSAGE_ID/modify" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"removeLabelIds": ["UNREAD"]}'
```

**Archive message:**
```bash
curl -X POST \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages/$MESSAGE_ID/modify" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"removeLabelIds": ["INBOX"]}'
```

### Smart Filtering

**Priority inbox check:**
```bash
# Check for emails matching criteria:
# - From important contacts
# - Contains keywords (urgent, invoice, meeting)
# - Not newsletters or promotions

IMPORTANT=$(curl -s \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=from:($IMPORTANT_SENDERS)+OR+subject:(urgent+OR+invoice+OR+meeting)+-category:promotions+-category:social" \
  -H "Authorization: Bearer $ACCESS_TOKEN")

# Parse and summarize
echo "$IMPORTANT" | jq '.messages | length'
```

**Filter by sender:**
```bash
# Get all emails from specific sender
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=from:boss@company.com+is:unread" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

**Date range queries:**
```bash
# Last 24 hours
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=newer_than:1d" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

### Template-Based Responses

**Define templates in `references/email-templates.json`:**
```json
{
  "meeting_confirmation": {
    "subject": "Re: Meeting Request",
    "body": "Thanks for reaching out! I'm available for a meeting on {{date}} at {{time}}. Let me know if that works for you.\n\nBest,\n{{signature}}"
  },
  "support_response": {
    "subject": "Re: {{original_subject}}",
    "body": "Thank you for contacting support. {{custom_message}}\n\nIf you need further assistance, please don't hesitate to reach out.\n\nBest regards,\nSupport Team"
  }
}
```

**Use template:**
```bash
# Load template
TEMPLATE=$(jq -r '.meeting_confirmation.body' references/email-templates.json)

# Fill variables
RESPONSE=$(echo "$TEMPLATE" | \
  sed "s/{{date}}/March 25th/g" | \
  sed "s/{{time}}/2:00 PM/g" | \
  sed "s/{{signature}}/John Doe/g")

# Send response
send_email "$RECIPIENT" "Re: Meeting Request" "$RESPONSE"
```

### Auto-Response Rules

**Example: Vacation auto-reply**
```bash
# Check for new messages
# If sender not in exceptions list
# Send auto-reply once per sender
# Mark as read but keep in inbox

while true; do
  NEW_MESSAGES=$(get_unread_messages)
  
  for MSG in $NEW_MESSAGES; do
    SENDER=$(get_sender "$MSG")
    
    # Check if already responded
    if ! grep -q "$SENDER" /tmp/vacation-replied.txt; then
      send_template "$SENDER" "vacation_reply"
      echo "$SENDER" >> /tmp/vacation-replied.txt
    fi
    
    mark_as_read "$MSG"
  done
  
  sleep 300  # Check every 5 minutes
done
```

**Example: Newsletter cleanup**
```bash
# Automatically archive newsletters older than 7 days
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=category:promotions+older_than:7d" \
  -H "Authorization: Bearer $ACCESS_TOKEN" | \
  jq -r '.messages[].id' | \
  while read MSG_ID; do
    archive_message "$MSG_ID"
  done
```

### Scheduled Sending

**Draft now, send later:**
```bash
# Create draft
DRAFT_ID=$(create_draft "recipient@example.com" "Subject" "Body")

# Schedule with cron or OpenClaw scheduling
# Send at 9 AM tomorrow
echo "0 9 * * * send_draft $DRAFT_ID" | crontab -
```

### Data Extraction

**Extract invoice data:**
```bash
# Get emails from billing@vendor.com with attachments
INVOICES=$(curl -s \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=from:billing@vendor.com+has:attachment" \
  -H "Authorization: Bearer $ACCESS_TOKEN")

# Download attachments and extract data
for MSG in $(echo "$INVOICES" | jq -r '.messages[].id'); do
  # Get attachment metadata
  ATTACHMENT_ID=$(get_attachment_id "$MSG")
  
  # Download
  download_attachment "$MSG" "$ATTACHMENT_ID" "/tmp/invoice.pdf"
  
  # Extract amount and date (using pdftotext or OCR)
  AMOUNT=$(pdftotext "/tmp/invoice.pdf" - | grep -oP '\$\d+\.\d+' | head -1)
  DATE=$(pdftotext "/tmp/invoice.pdf" - | grep -oP '\d{2}/\d{2}/\d{4}' | head -1)
  
  echo "Invoice: $DATE - $AMOUNT"
done
```

**Track shipping notifications:**
```bash
# Find tracking numbers in emails
SHIPPING=$(curl -s \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=tracking+number+OR+shipment" \
  -H "Authorization: Bearer $ACCESS_TOKEN")

# Extract tracking numbers
echo "$SHIPPING" | \
  jq -r '.messages[].snippet' | \
  grep -oP '1Z[A-Z0-9]{16}|92\d{22}' # UPS or USPS patterns
```

### Multi-Account Management

**Check all accounts:**
```bash
# Iterate through configured accounts
for ACCOUNT in $(jq -r '.accounts[].email' references/email-config.json); do
  echo "Checking $ACCOUNT..."
  
  # Get token for this account
  TOKEN=$(get_token_for "$ACCOUNT")
  
  # Check unread count
  UNREAD=$(curl -s \
    "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=is:unread" \
    -H "Authorization: Bearer $TOKEN" | jq '.resultSizeEstimate')
  
  echo "  $UNREAD unread messages"
done
```

### Smart Summaries

**Daily digest:**
```bash
# Generate summary of important emails
SUMMARY=$(cat <<EOF
📬 Email Digest - $(date +%Y-%m-%d)

**Inbox Zero Status:** $(get_unread_count) unread

**Priority Messages:**
$(get_important_messages | format_summary)

**Action Required:**
$(get_flagged_messages | format_summary)

**Waiting For Replies:**
$(get_sent_awaiting_reply | format_summary)

**Calendar Invites:**
$(get_meeting_requests | format_summary)
EOF
)

echo "$SUMMARY"
```

### Advanced Filters

**Conversation threads:**
```bash
# Get entire email thread
curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/threads/$THREAD_ID" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

**Labels/Folders:**
```bash
# Apply label
curl -X POST \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages/$MESSAGE_ID/modify" \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"addLabelIds\": [\"$LABEL_ID\"]}"
```

**Search with complex queries:**
```bash
# Gmail advanced search
# "Important emails from last week that haven't been replied to"
QUERY="is:important newer_than:7d -in:sent"

curl -X GET \
  "https://gmail.googleapis.com/gmail/v1/users/me/messages?q=$QUERY" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

### Best Practices

1. **Rate limiting** - Gmail API: 250 quota units/user/second
2. **Batch requests** - Combine multiple operations
3. **Use push notifications** - Gmail Pub/Sub for real-time updates
4. **Cache results** - Don't re-fetch same messages
5. **Respect privacy** - Don't log sensitive content
6. **Handle attachments** - Large files need special handling
7. **Thread-aware** - Keep conversations grouped

### Error Handling

- **401 Unauthorized:** Refresh OAuth token
- **429 Rate Limit:** Implement exponential backoff
- **404 Message not found:** May have been deleted
- **Invalid grant:** Re-authorize OAuth
- **Attachment too large:** Use resumable upload

## Configuration

See `references/email-config.json` for account settings and OAuth tokens.

## References

- `references/email-config.json` - Account credentials and settings
- `references/email-templates.json` - Response templates
- `references/filters.json` - Auto-categorization rules
- `references/important-contacts.json` - Priority sender list
- `scripts/daily-digest.sh` - Generate daily email summary
- `scripts/cleanup-newsletters.sh` - Bulk newsletter management
- `scripts/extract-invoices.sh` - Invoice data extraction

## Limitations

- OAuth tokens expire (need refresh mechanism)
- API rate limits (250/user/sec for Gmail)
- Attachment size limits (25MB for Gmail)
- Cannot access encrypted emails (ProtonMail E2E)
- IMAP has fewer features than native APIs

## Example Interactions

**User:** "Check my email"  
**Agent:** *Fetches and summarizes*  
"📬 You have 7 unread messages:

**Priority (3):**
1. Sarah Chen - "Q1 Budget Review" (2 hours ago)
2. Boss - "Quick sync today?" (45 min ago) ⚠️
3. Invoice from AWS - $247.50 due Mar 30

**Regular (4):**
- Newsletter from TechCrunch
- GitHub notification (3 new PRs)
- LinkedIn connection request
- Promotional email from Adobe

Need me to open any of these?"

**User:** "Reply to my boss saying I'm available at 2 PM"  
**Agent:** *Uses template, sends response*  
"✓ Sent reply to boss@company.com:

---
Subject: Re: Quick sync today?

Hi [Boss Name],

I'm available for a sync at 2:00 PM today. Let me know if that works or if you prefer another time.

Best,
[Your name]
---

Email sent successfully."

**User:** "Show me emails about the project launch"  
**Agent:** *Searches across threads*  
"Found 12 emails about 'project launch':

**Recent (Last 7 days):**
1. Product Team - "Launch checklist final review" (Mar 20)
   - Confirmed: All systems go ✅
   
2. Marketing - "Press release draft" (Mar 19)
   - Status: Awaiting your approval
   
3. Sarah - "Launch day timeline" (Mar 18)
   - 9 AM: Press release
   - 10 AM: Blog post
   - 2 PM: Product Hunt
   
**Action needed:**
- Approve marketing press release (📎 attachment)
- Review timeline with Sarah

Want me to pull up any specific email?"

**User:** "Set up auto-reply for the next week - I'm on vacation"  
**Agent:** *Creates vacation responder*  
"✓ Vacation auto-reply activated:

**Schedule:** Mar 22 - Mar 29, 2026
**Message:**
'Thank you for your email. I'm currently out of office with limited access to email. I'll respond to your message when I return on March 30th. For urgent matters, please contact sarah@company.com.

Best regards,
[Your name]'

**Rules:**
- Send once per sender (avoid spam)
- Don't reply to newsletters/automated emails
- Exceptions: [Boss, Emergency Contact]

Your inbox will be monitored for critical emails. Enjoy your vacation! 🏖️"
