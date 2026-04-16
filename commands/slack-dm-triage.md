---
description: Extract and triage action items from Slack DMs
tags: [task-management, slack]
---

# Slack DM Triage

Extract action items from your unread/recent Slack DMs and triage them into Obsidian tasks.

## Configuration

**Read configuration from `.claude/daily-note-workflow/config.json` for:**
- `user.slack_username`: Slack username
- `user.slack_display_name`: Display name for search
- `user.slack_user_id`: Slack user ID for reliable filtering
- `features.use_slack`: Boolean flag - if false, exit immediately

## Overview

This command scans your recent Slack DMs for messages containing potential action items, groups them by person, and lets you triage each one as:
- **Task** - Add to Obsidian with project tags
- **Waiting** - Mark as blocked/waiting on them
- **Skip** - Not an action item, just FYI

## Workflow

### Phase 1: Extract Potential Action Items

1. **Get today's date**
   ```bash
   date +"%Y-%m-%d"
   ```

2. **Search for recent DM messages directed at you**
   Use the Slack MCP server:
   - Search for messages using the Slack integration
   - **RECOMMENDED**: Use user ID from config for reliable filtering
   - Search for messages mentioning you in DMs
   - Filter: last 7-14 days (configurable with `filter_date_after`)
   - Limit: 100 messages

3. **Filter for action-oriented messages**
   Look for messages containing:
   - Questions: "can you", "could you", "would you", "do you have"
   - Requests: "please", "need", "could I ask", "wondering if"
   - Follow-ups: "when will", "any update", "checking in", "reminder"
   - Scheduling: "let's", "should we", "can we schedule"

4. **Group by person/DM**
   Organize messages by sender for easier triage

5. **Analyze each message for context**
   For each potential action item:
   - Extract the ask/question
   - Determine if it requires action from you
   - Check if you've already responded in the thread
   - Assess urgency based on language and date

### Phase 2: Present to User for Triage

Present messages grouped by person in this format:

```
## DM from [Person Name] (@username)

**A.** [Timestamp] - [Channel: #Uxxxxxx]
Message: "[First 200 chars of message...]"
Potential action: [Your interpretation of what needs to be done]
Status: [No response yet / Already responded / In thread]

**B.** [Timestamp] - [Channel: #Uxxxxxx]
Message: "[First 200 chars...]"
...
```

Ask user to triage each item:
- "Task: A, C, F" - Add as tasks to Obsidian
- "Waiting: B, D" - Mark as waiting/blocked
- "Skip: E, G" - Not action items

### Phase 3: Add Approved Tasks to Obsidian

For each approved task:

1. **Determine project/context**
   - Ask user which project it belongs to (or "Daily Tasks" if no project)
   - Suggest project based on keywords in message

2. **Create task format**
   ```markdown
   - [ ] [Action description] [[Slack DM - Person Name - YYYY-MM-DD]] #project/tag #slack/waiting ➕ YYYY-MM-DD
   ```

3. **Add to appropriate location**
   - If project specified: Add to project file in projects directory
   - If daily task: Add to today's daily note under daily tasks section
   - If waiting: Add to "Waiting On" section with follow-up date

4. **Tag appropriately**
   - `#slack/dm` - Came from Slack DM
   - `#waiting` - If blocked on their response
   - `#project/tag` - Associated project

## Configuration Options

- **Days to scan**: Default 7, can adjust to 3, 14, or 30
- **Min message age**: Skip messages from today (they're still "fresh")
- **Auto-filter bots**: Skip messages from Slack apps (Jira, Polly, etc.)
- **Specific people**: Optionally filter to specific DMs only

## Edge Cases

- **Already responded**: If you've replied in thread, note this and ask if still needs tracking
- **Threaded context**: For messages in threads, show 1-2 prior messages for context
- **Duplicate asks**: If same person asked multiple times, combine into one task
- **Vague requests**: Flag messages that are unclear and ask user for interpretation

## Future Enhancements

- **Auto-categorize by urgency**: High (questions/blockers), Medium (reviews), Low (FYI)
- **Smart project detection**: Use keywords to auto-suggest projects
- **Follow-up reminders**: Auto-set reminders for "Waiting" items
- **Integration with existing slack-activity**: Combine with daily-note workflow
