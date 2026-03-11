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

## Calendar Data

### Fetch Events with Google Workspace MCP

**CRITICAL: Use the Google Workspace MCP server for calendar events and RSVP status**

1. **First, list available calendars** using `mcp__google-workspace__list_calendars` to discover calendar IDs
2. **Then, fetch today's events** using `mcp__google-workspace__get_events`:
   - Set `time_min` to today's date at midnight (ISO 8601, e.g., `2026-03-10T00:00:00`)
   - Set `time_max` to today's date at end of day (e.g., `2026-03-10T23:59:59`)
   - Query each work calendar from config by `calendar_id`
   - Key fields from Google Calendar API:
     - `summary`: Event title
     - `start.dateTime` / `start.date`: Start time (ISO format)
     - `end.dateTime` / `end.date`: End time (ISO format)
     - `organizer`: Meeting organizer
     - `attendees`: List of attendees with `responseStatus`
     - `description`: Event description/notes
     - `recurringEventId`: Present if event is recurring
     - `status`: Event status

**Time format:**
- Parse start and end times from ISO 8601 format
- Extract and format as "HH:MM - HH:MM" (e.g., "09:30 - 10:00")

**RSVP status:**
- Check the user's entry in `attendees` array for `responseStatus`
- ✓ for "accepted" or if user is the `organizer`
- ❓ for "tentative"
- DO NOT LIST meetings where user's `responseStatus` is "declined"

### Filter Events

**Skip calendars from config:**
- Read `calendars.personal_calendars_to_skip` from config.json
- Filter out any events from these calendars

**Include calendars from config:**
- Read `calendars.work_calendars_to_include` from config.json
- Include events from these calendars

## Formatting Rules

### Meeting Display

**Skip these meetings entirely:**
- User RSVP status "declined"
- Blocker titles: "busy", "travel", "[Do Not Book]"
- Personal on work calendar: patterns like "Name - Class", "Name - Travel", "Dr Appt"
- All-day events (events with `start.date` instead of `start.dateTime`) unless OOO
- Calendar is in the personal/holiday filter list

### Context & Prep
For **recurring meetings**:
- Search for the last iteration of that meeting in meetings directory
- Look for meeting notes from the past 30 days with the same or similar title
- Surface any action items from the previous meeting as reminders: `‼️ [action item from last meeting]`

For **non-recurring small group meetings** (≤5 attendees, not DL invites):
- Check attendees array length ≤ 5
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
- Google Calendar API provides full attendees list with email and responseStatus
- Extract names from attendee emails or meeting title
- For meetings without clear names, search for previous iterations in meetings directory
- Look at organizer field for clues about who's involved

### Searching for Context
1. Search recent daily notes
2. Search meeting notes
3. Search for attendee name with context words like "meeting", "sync", "discuss"
4. Prioritize most recent matches (within last week)

### Google Workspace MCP Usage

**List calendars:**
Use `mcp__google-workspace__list_calendars` to discover calendar IDs

**Fetch today's events:**
Use `mcp__google-workspace__get_events` with:
- `calendar_id`: Calendar ID from list_calendars or config
- `time_min`: Today's date at start of day (ISO 8601)
- `time_max`: Today's date at end of day (ISO 8601)

**IMPORTANT: Never include personal events**
- Filter out calendars from config.json personal_calendars_to_skip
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
