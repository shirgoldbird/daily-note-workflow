# Daily Note Workflow

## Overview

The daily note workflow is organized into three modular slash commands:

1. `/daily-note` - Orchestrator command that creates complete daily note
2. `/daily-briefing` - Generates calendar briefing with meeting context
3. `/find-tasks` - Extracts and organizes tasks from meetings and previous days

## Command Architecture

### `/daily-note` (Orchestrator)
**Purpose:** Creates today's daily note with both briefing and organized tasks

**What it does:**
1. Executes `/find-tasks` first (creates note structure, adds tasks)
2. Executes `/daily-briefing` to get calendar briefing
3. Writes briefing output into the daily note under "# 📝 Notes"

**Usage:**
```
/daily-note
```

**Output:** Complete daily note with:
- Calendar briefing (meetings, context, prep)
- Organized daily tasks (brought forward from previous days)
- Meeting-based action items (added to project files)

---

### `/daily-briefing` (Component)
**Purpose:** Generates calendar briefing for today

**What it does:**
1. Fetches today's calendar events from Google Workspace MCP server
2. Searches for meeting context in notes and projects
3. Generates standup updates from recent daily notes
4. Returns formatted briefing output

**Usage:**
```
/daily-briefing
```

**Output:** Calendar briefing text formatted as:
```
## Tuesday, December 02, 2025

### Work Meetings
**9:00-9:30 - Meeting Name ✓**
Context: ...
Update: ...

### Personal
- 10:00-12:30 - Personal Event
```

**Key behaviors:**
- Can be called standalone (shows output to user)
- Can be called by `/daily-note` (returns output for writing)
- **Does NOT write to files** - just returns text

---

### `/find-tasks` (Component)
**Purpose:** Extracts tasks from meetings and brings forward incomplete tasks

**What it does:**
1. Reads last processing timestamp from CLAUDE.md
2. Discovers all active projects
3. Extracts action items from meeting notes (Shir's tasks only)
4. Finds incomplete tasks from previous daily notes
5. Presents organized tasks to user for approval
6. Creates today's daily note (if needed)
7. Adds approved tasks to daily note and project files
8. Removes tasks from old daily notes
9. Updates CLAUDE.md with new timestamp

**Usage:**
```
/find-tasks
```

**Output:**
1. Interactive approval prompt with organized tasks
2. Updated daily note with tasks under "📅 Daily Tasks"
3. Updated project files with meeting-based tasks
4. Clean previous daily notes (tasks removed)

**Key behaviors:**
- Creates today's daily note if it doesn't exist
- Requires user approval for which tasks to add
- Handles all file operations (create, read, write, delete)
- Leaves "# 📝 Notes" section empty for briefing

---

## Workflow Execution

### When to use `/daily-note`:
Use this at the start of your day to create a complete daily note with everything:
```
/daily-note
```

### When to use `/daily-briefing`:
Use standalone if you just want to see today's calendar without task organization:
```
/daily-briefing
```

### When to use `/find-tasks`:
Use standalone if you want to organize tasks without the calendar briefing:
```
/find-tasks
```

---

## File Structure

### Daily Note Location
`Timestamps/YYYY/MM-MonthName/YYYY-MM-DD-DayName.md`

Example: `Timestamps/2025/12-December/2025-12-02-Tuesday.md`

### Daily Note Structure
```markdown
---
created: 2025-12-02
---
tags:: [[+Daily Notes]]

# Tuesday, December 02, 2025

<< [[Yesterday]] | [[Tomorrow]] >>

---
### 📅 Daily Tasks

- [ ] Task from previous day [[2025-12-01-Monday]]
- [ ] Another task [[2025-11-26-Wednesday]]


---
# 📝 Notes

## Daily Briefing

[Calendar briefing inserted here by /daily-note]

---
```

---

## Processing Timestamps

Both `/find-tasks` and `/daily-briefing` use timestamps to avoid duplicate work:

**Location:** `CLAUDE.md` in project root

**Format:**
```markdown
## Meeting Notes Task Processing

Last processed meeting notes: 2025-12-02 10:19
Last processed daily notes: 2025-12-02 10:19
```

**Behavior:**
- `/find-tasks` updates these timestamps after processing
- Next run starts from these timestamps (INCLUSIVE)
- Ensures no tasks are missed or duplicated

---

## Design Principles

1. **Modularity:** Each command has a single responsibility
2. **Composability:** Commands can be used standalone or together
3. **Idempotency:** Safe to run multiple times (uses timestamps)
4. **User Control:** Requires approval before adding tasks
5. **Clear Separation:** Briefing generates text, find-tasks manages files

---

## Common Scenarios

### Scenario 1: Morning routine
```
/daily-note
```
Result: Complete daily note with briefing and tasks

### Scenario 2: Just checking calendar
```
/daily-briefing
```
Result: See today's meetings without task management

### Scenario 3: Catching up on tasks after meetings
```
/find-tasks
```
Result: Extract new tasks, bring forward old ones

### Scenario 4: Re-running briefing later
```
/daily-briefing
```
Result: Get updated briefing without duplicating tasks

---

## Implementation Notes

### Why this architecture?

**Before:** Single monolithic command doing everything
- Hard to maintain
- Couldn't reuse components
- Difficult to test individual pieces

**After:** Modular commands with clear responsibilities
- `/daily-briefing` focuses on calendar intelligence
- `/find-tasks` focuses on task extraction and file management
- `/daily-note` orchestrates both for complete workflow
- Each can be used independently when needed

### Key Design Decisions

1. **find-tasks creates the note:** Makes sense since it needs to write tasks anyway
2. **daily-briefing just returns text:** Keeps it simple, no file operations
3. **daily-note adds briefing to note:** Clean orchestration layer
4. **User approval required:** Prevents unwanted task creation
5. **Timestamps prevent duplicates:** Idempotent execution

---

## Troubleshooting

**Problem:** Daily note not created
- Check if `/find-tasks` completed successfully
- Verify date command output is correct format
- Ensure template file exists at correct path

**Problem:** Briefing not in daily note
- Check if `/daily-note` was used (not `/find-tasks` alone)
- Verify daily note was created before briefing ran
- Check "# 📝 Notes" section in daily note

**Problem:** Tasks duplicated
- Check CLAUDE.md timestamps are updating
- Verify task extraction logic excludes completed tasks
- Review project files for existing tasks

**Problem:** Tasks missing
- Check if user approved tasks during `/find-tasks`
- Verify CLAUDE.md timestamp is correct
- Ensure meeting notes are in correct location
