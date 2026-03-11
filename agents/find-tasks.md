---
description: Find tasks from meeting notes and daily notes, organize into projects
tags: [project]
---

# Find Tasks Agent

## Configuration

**Read configuration from `.claude/daily-note-workflow/config.json` for:**
- `user.name`: User's name for context
- `user.role`: User's role for context
- `user.team`: User's team for context
- `paths.vault_root`: Root path of the note vault
- `paths.meetings_path`: Path to meetings directory (relative to vault_root)
- `paths.projects_path`: Path to projects directory (relative to vault_root)
- `paths.daily_notes_path`: Path pattern for daily notes
- `paths.template_path`: Path to daily note template
- `features.extract_meeting_tasks`: Boolean - extract tasks from meetings
- `features.bring_forward_tasks`: Boolean - bring forward incomplete tasks from daily notes

## Context
You are finding and organizing tasks for the configured user. Extract action items from meeting notes (if enabled), bring forward incomplete tasks from daily notes (if enabled), and organize everything into the appropriate projects. Only create tasks that belong to the configured user - not tasks assigned to other people.

## Input Data (Optional)

You may receive:
- **slack_tasks**: Array of potential tasks from slack-activity agent's JSON output
- These are tasks mentioned in Slack that need to be added if not already tracked

## Instructions

0. **Cross-reference with Slack tasks (if provided):**
   - If slack_tasks array is provided, review each task
   - Check if any of these tasks are already in your extracted tasks from meeting notes or daily notes
   - If a Slack task is NOT already tracked anywhere, add it to the appropriate category:
     - If it matches an existing project, add to that project
     - If it doesn't match any project, add to "uncertain_tasks" for user review
   - Use the source from Slack as the backlink (e.g., "[[Slack YYYY-MM-DD]]")
   - Maintain the priority from Slack (high/medium/low mapped to 🔺/🔼/blank)

1. **Find starting date and time:**
   - Read the CLAUDE.md file in the vault root
   - Look for "Last processed meeting notes" field (format: "YYYY-MM-DD HH:MM")
   - If found, start finding tasks from that date+time onwards (INCLUSIVE)
   - If not found, ask the user what date to start from

2. **Find NEW meeting notes since last run:** (if `features.extract_meeting_tasks` is true)
   - **CRITICAL: For meeting notes, ONLY extract tasks from NEW meetings created AFTER the last processed timestamp**
   - **DO NOT re-process old meetings that were merely edited**
   - Filter by meeting date in the filename
   - Example: If last processed is "2025-12-23 18:45", only process meetings dated 2025-12-24 or later
   - Use bash to filter by date comparison

3. **Extract action items with discernment:** (if enabled)
   - **ONLY read NEW meeting notes found in step 2**
   - Identify concrete action items, todos, or tasks mentioned
   - **CRITICAL: Only include tasks that belong to the configured user**
   - **EXCLUDE tasks explicitly assigned to others** (e.g., "Person X to do Y")
   - Look for indicators that the user owns the task:
     - Tasks without an owner specified (likely user's responsibility)
     - Tasks explicitly mentioning the user
     - Follow-ups from user's 1-1s or meetings where user is driving
     - Role-related work based on user.role (e.g., PM: strategy, roadmap, research)
   - Determine which project each action relates to based on content
   - Assign priority: 🔺 for high priority, 🔼 for medium, leave blank for low/unknown

4. **Check for duplicates:**
   - **CRITICAL: Before proposing any task, check if it already exists**
   - **ONLY read project files that are relevant** to the tasks you found
   - Review existing tasks in those specific project files
   - Look for tasks that are substantially the same, already completed, or in the task list
   - **DO NOT propose duplicate tasks**

5. **Check for new project needs:**
   - If action items don't fit into existing projects, identify potential new projects
   - Group these by proposed new project category
   - **DO NOT create new project files yet**

6. **Daily Note Task Handling:** (if `features.bring_forward_tasks` is true)
   **CRITICAL: Always operate on TODAY's actual date, not a cached or conversation date**

   When bringing forward tasks from daily notes:
   1. **FIRST: Run `date +"%Y-%m-%d-%A"` to get TODAY's ACTUAL date and day name**
   2. **Find ALL incomplete tasks from ALL past daily notes up to TODAY**
      - Check CLAUDE.md for "Last processed daily notes" timestamp
      - Find all daily notes from that timestamp up to (but NOT including) today
      - Extract ALL incomplete tasks (not marked with ✅ or [x])
      - **CRITICAL: Bring forward EVERY incomplete task, not just some of them**
   3. **Create or update TODAY's daily note** (using the date from step 1)
      - If today's note doesn't exist, create it using the template from config
      - **CRITICAL: Use the EXACT date and day name from the bash date command**
      - File name format: YYYY-MM-DD-DayName.md

## Agent Output

Return a structured JSON object with the following format:
```json
{
  "organized_tasks": {
    "existing_projects": {
      "Project Name (#hashtag)": [
        {"id": "A", "priority": "🔺", "description": "Task description", "source": "[[YYYY-MM-DD Meeting Name]]"}
      ]
    },
    "new_projects": {
      "Proposed Project Name": [
        {"id": "B", "priority": "🔼", "description": "Task description", "source": "[[YYYY-MM-DD Meeting Name]]"}
      ]
    },
    "daily_tasks": [
      {"id": "C", "description": "Task description", "source": "[[YYYY-MM-DD-DayName]]"}
    ],
    "uncertain_tasks": [
      {"id": "D", "description": "Task that might belong to someone else", "source": "[[Meeting Name]]"}
    ]
  },
  "today_date": "YYYY-MM-DD-DayName",
  "daily_note_exists": true/false
}
```

**CRITICAL:**
- Use CONTINUOUS letter labels (A, B, C, D, E, etc.) across ALL sections
- DO NOT restart lettering for each section
- DO NOT write to any files - just return the data structure
- The calling command will handle file writes and user approval

## Example Task Format
```
- [ ] 🔺 Schedule Q4 alignment meeting with customizations team [[2025-10-28 Custom Rules API Sync]] #project/customization
```

## Important Reminders
- DO NOT write to any files - just return the organized tasks
- Check existing tasks in relevant project files before proposing any task
- Exclude tasks assigned to other people
- Work silently and return the complete data structure
