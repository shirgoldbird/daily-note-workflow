# Daily Note Workflow - Agent Architecture

This document describes the complete daily note workflow, including Slack integration.

## Overview

The `/daily-note` command orchestrates specialized agents to create comprehensive daily notes with calendar briefings, Slack activity summaries, and organized tasks.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────┐
│              /daily-note (Orchestrator)                │
└─────────────────────────────────────────────────────────┘
                          │
                ┌─────────┴──────────┐
                │    Phase 1: Gather │
                └─────────┬──────────┘
                          │
        ┌─────────────────┼─────────────────┐
        │                 │                 │
        ▼                 ▼                 ▼
┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│daily-briefing│  │slack-activity│  │  find-tasks  │
│    agent     │  │    agent     │  │    agent     │
└──────┬───────┘  └──────┬───────┘  └──────┬───────┘
       │                 │                 │
       │                 │                 │
       │                 └────┬────────────┘
       │                      │
       │                      ▼
       │              ┌──────────────┐
       │              │   standup    │
       │              │    agent     │
       │              └──────┬───────┘
       │                     │
       └─────────────────────┼──────────────┐
                             │              │
                 ┌───────────┴────────┐     │
                 │ Phase 2: Write All │     │
                 └───────────┬────────┘     │
                             │              │
                             ▼              │
                    ┌──────────────┐        │
                    │ Daily Note   │        │
                    │ w/ Briefing  │        │
                    │ + Standup    │        │
                    │ + Tasks      │        │
                    └──────────────┘        │
```

## Agents

### 1. daily-briefing Agent

**Purpose**: Generate calendar briefing with meeting context and prep tasks

**Inputs**: None (reads calendar via Google Workspace MCP)

**Outputs**: Plain text markdown containing:
- Today's meetings with times, titles, RSVP status
- Context from meeting notes (for recurring/small meetings)
- Prep reminders (retrospectives, backlog refinement, etc.)

**Key Behaviors**:
- Fetches today's events using 3-step flow (discover calendars → fetch events → filter RSVP)
- Categorizes meetings (work vs personal) using config
- Searches for context in meetings directory
- Returns formatted markdown (does NOT write files)

### 2. slack-activity Agent

**Purpose**: Analyze Slack messages to find completed work and potential tasks

**Inputs**: None (searches Slack via MCP)

**Outputs**: JSON structure containing:
```json
{
  "yesterday_date": "YYYY-MM-DD",
  "completed_work": [...],
  "potential_tasks": [...],
  "statistics": { "total_messages": 0, "channels_active": [], "top_topics": [] }
}
```

**Key Behaviors**:
- Searches for messages from configured user from yesterday
- Uses context-on-demand thread fetching (caps at 4 thread fetches max)
- Distinguishes completed work from discussed work
- Extracts actionable commitments
- Can be disabled via config (`features.use_slack: false`)

### 3. standup Agent

**Purpose**: Generate standup "Yesterday" summary combining daily note completions and Slack activity

**Inputs**:
- `slack_data`: JSON from slack-activity agent
- `yesterday_date`: Date string (YYYY-MM-DD)

**Outputs**: Plain text markdown with 2-3 bullet summary

**Key Behaviors**:
- Uses weekday logic to determine last working day
- Reads last working day's daily note for completed tasks
- Combines with Slack completed work
- Returns plain text (does NOT write files)

### 4. find-tasks Agent

**Purpose**: Extract tasks from meeting notes, bring forward incomplete daily note tasks, integrate Slack tasks

**Inputs** (optional):
- `slack_tasks`: Array of potential tasks from slack-activity agent

**Outputs**: JSON structure with organized tasks by project

**Key Behaviors**:
- Uses `actions_extracted` frontmatter to track processed meetings
- Two-step approach: finds meetings marked `false` AND meetings missing the field
- Marks meetings as processed after extraction
- Cross-references with Slack tasks to avoid duplicates
- Returns tasks with continuous letter labels (A, B, C...)
- All tasks include Obsidian Tasks created date (`➕ YYYY-MM-DD`)

### 5. weekly-cleanup Agent

**Purpose**: Audit all open tasks and project files for hygiene issues

**Inputs**: None (reads project files and daily notes)

**Outputs**: Structured report with stale tasks, likely completed, duplicates, overdue, unclear tasks

**Key Behaviors**:
- Read-only audit — does not modify files
- Triggered on first working day of the week
- Checks task staleness (>6 weeks), duplicates, project file health
- Returns report for user to approve changes

## Workflow Execution

### Phase 1: Information Gathering

**Step 1**: Launch daily-briefing and slack-activity agents in parallel

**Step 2**: Wait for slack-activity to complete, then launch standup and find-tasks

**Step 3**: Present all tasks to user for approval (tasks not mentioned = approved by default)

### Phase 2: File Writing (After Approval)

1. Create new project files if approved
2. Add approved tasks to project files (with `➕ YYYY-MM-DD` created dates)
3. Update Project Dashboard with new hashtags
4. Write briefing and standup to today's daily note
5. Add carryover tasks under "Bonus" subsection (preserving original created dates)
6. Update CLAUDE.md timestamps
7. Offer weekly cleanup on first working day of the week
8. Confirm completion

## Coordination Mechanisms

### Timestamp-Based Processing
- Location: `CLAUDE.md` in project root
- Ensures idempotent execution (safe to run multiple times)
- Agents only process files modified since last run

### Meeting Frontmatter Tracking
- `actions_extracted: true/false` in meeting note frontmatter
- More reliable than date-only filtering
- Catches meetings created without the field

### Data Passing Between Agents
- Orchestrator launches agents and captures outputs
- Passes outputs to dependent agents
- Agents return structured data, orchestrator writes files

## Key Design Principles

1. **Modularity**: Each agent has single, well-defined responsibility
2. **Composability**: Agents can run standalone or together
3. **Idempotency**: Safe to run multiple times (timestamp + frontmatter tracking)
4. **User Control**: Explicit approval before file modifications
5. **Clear Separation**: Agents return data, orchestrator writes files
6. **Efficient Processing**: Context-on-demand, only read modified files
7. **Data-Driven**: Structured outputs enable coordination
