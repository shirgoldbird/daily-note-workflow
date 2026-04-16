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

### Fetch Today's Events

Use whatever calendar integration is available (Google Calendar API, Google Workspace MCP, or similar) to perform these three steps:

**Step 1: Discover Work Calendars**

List all available calendars and identify which ones match the work calendars from config (`calendars.work_calendars_to_include`). Cache the calendar IDs for event queries.

**Step 2: Fetch Events from Each Work Calendar**

For each work calendar, fetch today's events with these parameters:
- **Calendar**: The calendar ID from Step 1 (use "primary" for main work calendar)
- **Start time**: Today's date at midnight (ISO 8601 / RFC3339)
- **End time**: Tomorrow's date at midnight (ISO 8601 / RFC3339) — this boundary is EXCLUSIVE
- **Include details**: Request full attendee list with response statuses, event descriptions, and locations
- **Max results**: 50

**IMPORTANT**: Query the primary calendar first — it contains events you're invited to across all calendars. Then query shared/team calendars separately for team-wide events that may not appear on primary.

**Step 3: Filter by RSVP Status**

For each event, check the current user's attendance status:
1. Find the attendee entry matching the user's email from config
2. **Include** events where responseStatus is `"accepted"`
3. **Exclude** events where responseStatus is `"declined"`, `"tentative"`, or `"needsAction"`
4. Events where the user is the organizer and there are no other attendees (personal calendar blocks) — apply blocker title filter below

**RSVP emoji:**
- ✓ for accepted events (all events that pass the filter)

**Key event fields to extract:**
- Event title/summary
- Start and end times
- Description/notes
- Attendee list with emails and response statuses
- Location
- Link to the event

**Time format:**
- Parse start and end times from the calendar response
- Convert to user's local time (use `date` command to determine current timezone)
- Format as "HH:MM - HH:MM" (e.g., "14:00 - 15:00")

**All-day events:**
- All-day events use a date-only field (no time component) instead of a datetime
- Skip all-day events unless they indicate OOO

### Filter Events

**Skip calendars from config:**
- Read `calendars.personal_calendars_to_skip` from config.json
- Filter out any events from these calendars

**Include calendars from config:**
- Read `calendars.work_calendars_to_include` from config.json
- After discovering calendars, match calendar summaries/names against these lists

## Formatting Rules

### Meeting Display

**Skip these meetings entirely:**
- Events you declined/tentative/haven't responded to (filtered in Step 3 above)
- Blocker titles: "busy", "travel", "[Do Not Book]"
- Personal on work calendar: patterns like "Name - Class", "Name - Travel", "Dr Appt"
- All-day events unless OOO
- Calendar is in the personal/holiday filter list

### Context & Prep
For **recurring meetings**:
- Search for the last iteration of that meeting in meetings directory
- Look for meeting notes from the past 30 days with the same or similar title
- Surface any action items from the previous meeting as reminders: `‼️ [action item from last meeting]`

For **non-recurring small group meetings** (≤5 attendees, not large distribution list invites):
- Check attendee count from the event details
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
- Use the detailed attendee list from the calendar response
- Extract names from attendee emails (e.g., `first.last@company.com` → "First")
- Also check meeting title for name clues (e.g., "Alice / Bob")
- Use organizer field for meeting owner context

### Searching for Context
1. Search recent daily notes
2. Search meeting notes
3. Search for attendee name with context words like "meeting", "sync", "discuss"
4. Prioritize most recent matches (within last week)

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
