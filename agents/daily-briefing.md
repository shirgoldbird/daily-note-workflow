---
description: Generate calendar briefing with context and prep tasks
tags: [project]
---

# Daily Briefing Agent

Generate a calendar briefing for today only with the following requirements:

## CRITICAL: Verify Today's Date FIRST
**BEFORE doing anything else, run: `date +"%A, %B %d, %Y"` to get today's exact date**
- Use this date for ALL calendar queries and output
- NEVER assume or use dates from conversation context
- Format output header with the verified date

## Configuration

**Read configuration from `.claude/daily-note-workflow/config.json` for:**
- `calendars.personal_calendars_to_skip`: List of personal calendar names to filter out
- `calendars.work_calendars_to_include`: List of work calendar names/IDs to include
- `user.email`: User's email address for calendar queries and RSVP matching

## Calendar Data

### Fetch Events with Google Workspace MCP

**CRITICAL: Use the Google Workspace MCP server for calendar events**

**Step 1: Discover Work Calendars**

Use `mcp__google-workspace__list_calendars` to get all available calendars:
- `user_google_email`: Read from `user.email` in config
- Identify calendar IDs for work calendars (match against `calendars.work_calendars_to_include`)
- Cache these IDs for event queries

**Step 2: Fetch Events from Each Work Calendar**

For each work calendar, use `mcp__google-workspace__get_events`:
- `user_google_email`: Read from `user.email` in config
- `calendar_id`: The calendar ID from Step 1 (use `"primary"` for main work calendar)
- `time_min`: Today's date in RFC3339 format (e.g., `"2026-03-10T00:00:00Z"` or just `"2026-03-10"`)
- `time_max`: Tomorrow's date in RFC3339 format (e.g., `"2026-03-11T00:00:00Z"` or just `"2026-03-11"`) — this is EXCLUSIVE
- `detailed`: `true` (required for attendee response status and description)
- `max_results`: `50`

**IMPORTANT**: Query the primary calendar first — it contains events you're invited to across all calendars. Then query shared/team calendars separately for team-wide events that may not appear on primary.

**Step 3: Filter by RSVP Status**

Since Google Workspace MCP doesn't filter by response status server-side:
1. With `detailed: true`, each event includes attendees with their `responseStatus`
2. Find the attendee matching the user's email from config
3. **Include** events where your responseStatus is `"accepted"`
4. **Exclude** events where your responseStatus is `"declined"`, `"tentative"`, or `"needsAction"`
5. Events where you are the organizer and there are no attendees (personal calendar blocks) — apply blocker title filter below

**RSVP emoji:**
- ✓ for accepted events (all events that pass the filter)

**Key field mappings (Google Workspace MCP):**
- `summary`: Event title
- `start` / `end`: Start and end times (RFC3339 format)
- `description`: Event notes/description (with `detailed: true`)
- `attendees`: Array of attendee objects with `email`, `responseStatus`, `organizer`, `optional` fields (with `detailed: true`)
- `location`: Meeting location
- `htmlLink`: Link to the event

**Time format:**
- Parse start and end times from RFC3339 format
- Convert to user's local time (use `date` command to determine current timezone)
- Format as "HH:MM - HH:MM" (e.g., "14:00 - 15:00")

**All-day events:**
- Google Calendar uses `date` (date-only, no time) for all-day events vs `dateTime` for timed events
- Skip all-day events unless they indicate OOO

### Filter Events

**Skip calendars from config:**
- Read `calendars.personal_calendars_to_skip` from config.json
- Filter out any events from these calendars

**Include calendars from config:**
- Read `calendars.work_calendars_to_include` from config.json
- After discovering calendars with `list_calendars`, match calendar summaries/names against these lists

## Formatting Rules

### Meeting Display

**Skip these meetings entirely:**
- Events you declined/tentative/haven't responded to (filtered in Step 3 above)
- Blocker titles: "busy", "travel", "[Do Not Book]"
- Personal on work calendar: patterns like "Name - Class", "Name - Travel", "Dr Appt"
- All-day events (events with `date` instead of `dateTime`) unless OOO
- Calendar is in the personal/holiday filter list

### Context & Prep
For **recurring meetings**:
- Search for the last iteration of that meeting in meetings directory
- Look for meeting notes from the past 30 days with the same or similar title
- Surface any action items from the previous meeting as reminders: `‼️ [action item from last meeting]`

For **non-recurring small group meetings** (≤5 attendees, not DL invites):
- Check attendee count from the `attendees` array (with `detailed: true`)
- Search vault for meeting context in:
  - Recent daily notes (last 7 days)
  - Meeting notes with attendee names
  - Project files mentioning attendees
- If context found: Add "Context:" line with 1-2 sentence summary
- If no context: Flag with "No context found"

For **retrospectives and backlog refinement**:
- Add: `‼️ Prepare topics for discussion if needed`

For **meetings with specific prep** in meeting notes:
- Extract and show as `‼️ [specific prep item]`

### Personal Events
- List time and title only
- No additional context needed

## Search Strategy

### Extracting Attendee Information
- With `detailed: true`, Google Workspace MCP provides full attendee list with emails and response statuses
- Extract names from attendee emails (e.g., `first.last@company.com` → "First")
- Also check meeting title for name clues (e.g., "Alice / Bob")
- Use organizer field from attendee data for meeting owner context

### Searching for Context
1. Search recent daily notes
2. Search meeting notes
3. Search for attendee name with context words like "meeting", "sync", "discuss"
4. Prioritize most recent matches (within last week)

### Google Workspace MCP Usage

**Discover calendars:**
Use `mcp__google-workspace__list_calendars` with:
- `user_google_email`: Read from config `user.email`

**Fetch today's events (per calendar):**
Use `mcp__google-workspace__get_events` with:
- `user_google_email`: Read from config `user.email`
- `calendar_id`: Calendar ID from list_calendars (or "primary")
- `time_min`: Today's date (YYYY-MM-DD or RFC3339)
- `time_max`: Tomorrow's date (YYYY-MM-DD or RFC3339) — exclusive boundary
- `detailed`: true (for attendees, description, response status)
- `max_results`: 50

**IMPORTANT: Never include personal events**
- Filter out calendars from config.json `calendars.personal_calendars_to_skip`
- Do NOT include a "### Personal" section
- Default: Skip personal section entirely

## Output Format
```
### Work Meetings
**[Time] - [Title] [Emoji]**
Context/Update/Tasks if applicable

### Personal
- [Time] - [Title]
```

**CRITICAL:**
- DO NOT include a date header (## [Day], [Month Date]) in the output
- The date is already in the daily note filename
- Start directly with "### Work Meetings"
- Action items use ‼️ prefix, NOT checkboxes (`- [ ]`)

## Agent Output
- Return the briefing as formatted markdown text
- This output will be written to the daily note by the calling command
- **DO NOT write directly to any files** - just return the briefing content

Execute this briefing now for today.
