---
description: Create daily note with briefing and tasks
tags: [project]
---

# Daily Note Creation

Create today's daily note with calendar briefing and organized tasks. This command orchestrates the complete daily note workflow by launching specialized agents.

YOU ARE NOT ALLOWED TO TALK TO THE USER BEFORE EXECUTING THE COMMAND UNDER "CRITICAL".

## CRITICAL: First-Time Setup Check

Before anything else, read `.claude/daily-note-workflow/config.json`. If the config contains placeholder values (e.g., `"Your Name"`, `"Your Role"`, `"/path/to/your/obsidian/vault"`), the user hasn't configured the workflow yet.

In that case:
1. Tell the user: "Looks like this is your first time running the daily note workflow. Let me walk you through setup first."
2. Read and execute the setup wizard at `.claude/commands/setup-wizard.md`
3. After the wizard completes, continue with the daily note workflow below

## CRITICAL: Always Use Today's Actual Date

**BEFORE doing anything, run: `date +"%Y-%m-%d-%A"` to get TODAY's ACTUAL date and day name**
- This is the date that ALL operations will use
- Do NOT use dates from conversation context or previous messages
- TODAY means the date from this bash command, nothing else

## Workflow

### Phase 1: Generate Briefing, Analyze Slack, and Find Tasks

1. **Launch daily-briefing agent**
   - Read agent definition from `.claude/agents/daily-briefing.md`
   - Use Task tool with subagent_type="general-purpose" and pass the agent instructions
   - Agent will generate calendar briefing for today
   - Store the briefing output for later writing to daily note

2. **Launch slack-activity agent** (if enabled in config)
   - Read agent definition from `.claude/agents/slack-activity.md`
   - Use Task tool with subagent_type="general-purpose" and pass the agent instructions
   - Agent will:
     - Search for Slack messages from configured user from yesterday
     - Gather thread context for better understanding (using context-on-demand approach)
     - Identify completed work with evidence
     - Extract potential new tasks
     - Return JSON with completed_work, potential_tasks, and statistics
   - Store the JSON output for standup and find-tasks agents

3. **Launch standup agent**
   - Read agent definition from `.claude/agents/standup.md`
   - Use Task tool with subagent_type="general-purpose" and pass:
     - Agent instructions
     - slack_data: JSON output from slack-activity agent (if available)
     - yesterday_date: Date in YYYY-MM-DD format
   - Agent will:
     - Find last working day using weekday logic from slack_data
     - Read last working day's daily note for completed tasks
     - Combine with Slack completed work (if available)
     - Generate 2-3 bullet "Yesterday" summary
   - Store the standup output for insertion into daily briefing

4. **Launch find-tasks agent**
   - Read agent definition from `.claude/agents/find-tasks.md`
   - Use Task tool with subagent_type="general-purpose" and pass:
     - Agent instructions
     - slack_tasks: potential_tasks array from slack-activity agent (if available)
   - Agent will:
     - Verify today's date
     - Check if today's daily note exists (create if needed)
     - Extract action items from meeting notes since last processing
     - Bring forward incomplete tasks from previous daily notes
     - Cross-reference with Slack tasks to avoid duplicates (if available)
     - Return organized tasks as JSON structure

5. **Present tasks to user for approval**
   - Parse the JSON output from find-tasks agent
   - Format tasks for user review using continuous letter labels (A, B, C, etc.)
   - Present in format:
     ```
     **Project: [Project Name] (#project/hashtag)**
     A. [ ] Priority Task description [[Source]]

     **Proposed New Projects:**
     **New Project: [Name]**
     B. [ ] Priority Task description [[Source]]

     **Tasks from Daily Notes** (bring forward to today)
     C. [ ] Task description [[YYYY-MM-DD-DayName]]

     **Uncertain Tasks**
     D. [ ] Task description [[Source]]
     ```
   - Ask user: "Please review these tasks and let me know what to do with each project/section. Examples:
     - 'Project X: add all'
     - 'Project Y: skip all'
     - 'Project Z: add A, C, skip B'
     - 'Daily notes: bring forward all'
     - 'Daily notes: bring forward all except G'
     - 'New project Foo: approve and add all tasks'"
   - **CRITICAL: Tasks not mentioned by the user are APPROVED BY DEFAULT and should be added**
   - **STOP HERE and wait for user approval**

### Phase 2: Write Everything to Files (After User Approval)

**After user approval, complete ALL remaining work WITHOUT STOPPING:**

1. **Create new project files if approved**
   - For any approved new projects, create project files using existing projects as templates

2. **Add approved tasks to project files**
   - Use Edit tool to add tasks to existing project files in Projects/ directory
   - Format: `- [ ] 🔺 Task description [[YYYY-MM-DD Meeting Name]] #project/hashtag ➕ YYYY-MM-DD`
   - **CRITICAL: All tasks MUST include an Obsidian Tasks created date** using `➕ YYYY-MM-DD` (today's date) at the end of the line
   - Ensure each task has the project hashtag and backlink to source

3. **Update Project Dashboard** (if exists)
   - Add any new project hashtags to the tasks query in Projects/Projects Dashboard.md
   - Update the "Not Urgent Project Tasks" section to include new hashtags

4. **Write briefing and standup to today's daily note**
   - Add content under "# 📝 Notes" section in this exact order:
     1. Section header: "## Daily Briefing"
     2. Standup output - ALWAYS at the top, before meetings
     3. Briefing output (calendar meetings) - After the standup summary

   **CRITICAL: Update navigation links based on working day gaps**
   - Get last working day date from standup agent (e.g., "2025-12-19" for Friday)
   - Get last working day name (e.g., "Friday", "Thursday") from standup agent
   - Calculate literally yesterday: `date -v-1d +"%Y-%m-%d"`
   - Calculate day after last working day: `date -v+1d -jf "%Y-%m-%d" "LAST_WORKING_DAY_DATE" +"%Y-%m-%d"`

   - **If last working day was NOT the literal preceding calendar day** (there's a gap):
     - **In TODAY's daily note:**
       - Update navigation link from "Yesterday" to day name (e.g., "Friday")
       - Change section header from "### Yesterday" to "### [Day Name]" (e.g., "### Friday")
       - Use EXACT date from standup agent for the link path
       - Example: Today is Monday 2025-12-22, last working day is Friday 2025-12-19
         → `<< [[Daily Notes/2025/12-December/2025-12-19-Friday|Friday]]`

     - **In LAST WORKING DAY's daily note:**
       - Update "Tomorrow" link to point to today (next working day)
       - Change link text from "Tomorrow" to today's day name
       - Example: In Friday 2025-12-19 note, change:
         - FROM: `[[Daily Notes/2025/12-December/2025-12-20-Saturday|Tomorrow]]`
         - TO: `[[Daily Notes/2025/12-December/2025-12-22-Monday|Monday]]`

   - **If last working day WAS the literal preceding calendar day** (consecutive days):
     - Keep link text and header as "Yesterday" in today's note
     - DO NOT update yesterday's note (it already correctly points to today as "Tomorrow")

   - Format:
     ```
     ---
     # 📝 Notes

     ## Daily Briefing

     ### [Yesterday or Day Name]
     - [Summary bullet 1]
     - [Summary bullet 2]
     - [Summary bullet 3]

     ### Work Meetings
     **[Time] - [Title] [Emoji]**
     [Context/tasks if applicable]

     ---
     ```

5. **Add approved daily tasks to today's daily note**
   - Add carryover tasks (brought forward from previous daily notes) under the "### Bonus" subsection of the daily tasks section
   - Format: `- [ ] Task description [[YYYY-MM-DD-DayName]] ➕ YYYY-MM-DD`
   - **CRITICAL: All tasks MUST include an Obsidian Tasks created date** using `➕ YYYY-MM-DD` at the end of the line
   - **Carryover tasks keep their original created date** — if the task already has a `➕` date, preserve it. Only use today's date for brand-new tasks.
   - **REMOVE each task from its original daily note** (delete the line entirely)
   - Do NOT place carryover tasks under "### Top 3" — that section is for the user to fill manually

6. **Update CLAUDE.md timestamps**
   - Get current timestamp with: `date +"%Y-%m-%d %H:%M"`
   - Find the most recent meeting note date processed
   - Update "Last processed meeting notes" field to: "YYYY-MM-DD HH:MM"
   - Update "Last processed daily notes" field to current date and time: "YYYY-MM-DD HH:MM"

7. **Offer weekly cleanup (first working day of the week only)**
   - Check if today is the first working day of the week:
     - Monday = always first working day
     - Tuesday = first working day only if Monday was a holiday/OOO (check if Monday's daily note exists; if not, Tuesday is first working day)
   - **If it IS the first working day of the week:**
     - After confirming daily note completion, ask: "It's the first day of the week. Want me to run the weekly task & project cleanup audit?"
     - If user says yes, read `.claude/agents/weekly-cleanup.md` and launch a general-purpose agent with those instructions
     - Present the agent's report to the user for review
     - For each section, ask what to do (mark done, cancel, icebox, rewrite, etc.)
     - Execute approved changes
   - **If it is NOT the first working day:** skip this step entirely

8. **Confirm completion**
   - **ONLY AFTER all files are updated:** Confirm completion to user with summary

## Important Notes

- **TWO-PHASE EXECUTION**: Phase 1 launches agents and gets user approval, Phase 2 completes everything
- **Minimal processing**: This command just orchestrates - agents do the heavy lifting
- **DO NOT add tasks before approval**: Wait for user to review and approve tasks
- **AFTER approval, do everything in one go**: Add tasks, write briefing, update timestamps - all in one execution
- **DO NOT show the briefing to the user without first writing it to the daily note**
- **DO NOT STOP after generating content - you must write everything to files**

## Execution

Execute now:
1. Run `date +"%Y-%m-%d-%A"` to get today's date
2. Calculate yesterday's date for Slack analysis (if Slack enabled)
3. Read and launch agents with Task tool (Phase 1):
   - `.claude/agents/daily-briefing.md` (calendar briefing)
   - `.claude/agents/slack-activity.md` (analyze yesterday's Slack messages) - if enabled
   - `.claude/agents/standup.md` (generate Yesterday summary using Slack data if available)
   - `.claude/agents/find-tasks.md` (extract tasks, with Slack task deduplication if available)
4. Present tasks to user and wait for approval
5. After approval, write everything to files (Phase 2)

**Note:** Launch daily-briefing and slack-activity agents first in parallel. Once slack-activity completes, launch standup and find-tasks agents (they need slack-activity output if available).
