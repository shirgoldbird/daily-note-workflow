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
   - Read the CLAUDE.md file and look for the "Last processed meeting notes" field (format: "YYYY-MM-DD HH:MM")
   - If found, start finding tasks from that date+time onwards (INCLUSIVE - include the last processed date)
   - Check meeting notes from the last processed date onwards, filtering by time if available
   - If not found, ask the user what date to start from

2. **Find meeting notes that need action extraction:** (if `features.extract_meeting_tasks` is true)
   - **CRITICAL: A meeting needs processing if `actions_extracted` is `false` OR if the field is entirely absent**
   - Many meetings (especially auto-generated ones) are created WITHOUT the `actions_extracted` field. These are unprocessed and MUST be checked.
   - Use this two-step approach to find ALL unprocessed meetings:
     ```bash
     # Step 1: Find meetings explicitly marked false
     grep -rl "actions_extracted: false" Meetings/ 2>/dev/null | sort

     # Step 2: Find meetings MISSING the field entirely (from last processed date onward)
     # For each meeting file in the date range, check if actions_extracted exists in frontmatter
     for f in $(find Meetings/ -name "*.md" -newer "REFERENCE_FILE" 2>/dev/null | sort); do
       if ! head -20 "$f" | grep -q "actions_extracted"; then
         echo "$f"
       fi
     done
     ```
   - **BOTH sets of files need processing** - combine the results
   - Use the "Last processed meeting notes" timestamp from CLAUDE.md to determine the date range
   - After extracting tasks, add `actions_extracted: true` to the frontmatter (insert it if absent, change false→true if present)

3. **Extract action items with discernment:** (if enabled)
   - **ONLY read meeting notes found in step 2** (where `actions_extracted` is false or absent)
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
   - **AFTER extracting tasks from a meeting, mark it as processed:**
     - If `actions_extracted: false` exists: change it to `actions_extracted: true`
     - If `actions_extracted` field is ABSENT: insert `actions_extracted: true` into the frontmatter (after the last existing field, before the closing `---`)
     - This prevents re-processing the same meeting in future runs

4. **Check for duplicates:**
   - **CRITICAL: Before proposing any task, check if it already exists**
   - **ONLY read project files that are relevant** to the tasks you found
   - Review existing tasks in those specific project files
   - Look for tasks that are:
     - Substantially the same action, even if worded differently
     - Already completed (marked with ✅)
     - Already in the task list (open or closed)
   - **DO NOT propose duplicate tasks**
   - If a similar task exists but this one adds new information, note this in your proposal

5. **Check for new project needs:**
   - If action items don't fit into existing projects, identify potential new projects
   - Group these by proposed new project category
   - **DO NOT create new project files yet**

6. **Daily Note Task Handling:** (if `features.bring_forward_tasks` is true)
   **CRITICAL: Always operate on TODAY's actual date, not a cached or conversation date**

   When bringing forward tasks from daily notes:
   1. **FIRST: Run `date +"%Y-%m-%d-%A"` to get TODAY's ACTUAL date and day name**
      - This date is what you will use for ALL operations
      - Do NOT use dates from conversation context or previous messages
      - TODAY means the date from this bash command, nothing else
   2. **Find ALL incomplete tasks from ALL past daily notes up to TODAY**
      - Check CLAUDE.md for "Last processed daily notes" timestamp
      - Find all daily notes from that timestamp up to (but NOT including) today
      - Extract ALL incomplete tasks (not marked with ✅ or [x])
      - **CRITICAL: Bring forward EVERY incomplete task, not just some of them**
      - Do not filter or skip any incomplete tasks unless they are duplicates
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
- DO NOT restart lettering for each section - continue from where the previous section ended
- This ensures the user can reference tasks unambiguously (e.g., "skip G" means exactly one task)
- DO NOT write to any files - just return the data structure
- The calling command will handle file writes and user approval

## Example Task Format
```
- [ ] 🔺 Schedule Q4 alignment meeting with customizations team [[2025-10-28 Custom Rules API Sync]] #project/customization ➕ 2025-10-28
```

**CRITICAL: All tasks MUST include an Obsidian Tasks created date** using the format `➕ YYYY-MM-DD` at the end of the line (after hashtags). Use today's date for new tasks. For carryover tasks that already have a `➕` date, preserve the original date.

## Important Reminders
- DO NOT write to project files or daily notes - just return the organized tasks (the orchestrator handles that)
- DO update meeting note frontmatter: mark `actions_extracted: true` after extracting tasks from each meeting
- Check existing tasks in relevant project files before proposing any task
- Exclude tasks assigned to other people
- Work silently and return the complete data structure
