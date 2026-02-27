---
name: generate-jotdown
description: Generate a Jot Down Implementation Spec from a Scoping Doc and its linked PRD
disable-model-invocation: true
---

# /generate-jotdown

Generate a Jot Down Implementation Spec from a Scoping Doc and its linked PRD.
The Jot Down is the detailed technical blueprint that coding agents will use.

## Input

$ARGUMENTS — A Notion URL or page ID pointing to an existing Scoping Document.

## Procedure

1. **Load workspace.yaml** from the monorepo root.

2. **Fetch the Scoping Document** from Notion via MCP. Find and fetch the
   linked PRD as well.

3. **Identify affected repositories** from the Scoping Doc. For each one,
   navigate to the repo path and read its `CLAUDE.md`.

4. **Read relevant source code** in the affected repos to understand current
   implementation details: data models, API endpoints, service interactions,
   existing patterns.

5. **If a Jot Down template is configured** in workspace.yaml, follow its
   structure. Otherwise, use the default structure below.

6. **Generate the Jot Down Implementation Spec:**

   ### Title: Jot Down — <Feature Name>
   ### References: [PRD link] | [Scoping Doc link]
   ### Author / Date / Status: Draft

   ### 1. Overall Solution
   Technical narrative: what are we building, how do the pieces fit together,
   and what's the end-to-end flow?

   ### 2. Database Model Changes
   For each affected database:
   - Current schema (relevant tables/collections)
   - Proposed changes (new fields, new tables, indexes)
   - Migration strategy
   - Backward compatibility notes

   ### 3. API Specifications
   For each new or modified endpoint:
   - Method, path, description
   - Request schema (with types)
   - Response schema (with types)
   - Error responses
   - Authentication requirements

   ### 4. System Design
   - Component diagram or description of service interactions
   - Data flow for the primary use case
   - Sequence of operations

   ### 5. Service Interactions
   Which services call which? New inter-service communication. Message
   formats if using queues/events.

   ### 6. Dependencies
   External services, third-party APIs, shared libraries that need updates.

   ### 7. Feature Flags
   Which feature flags are needed? Default states. Rollout strategy.

   ### 8. Deployment Stages
   Ordered list of what gets deployed when. Rollback plan for each stage.

   ### 9. Testing Strategy
   What needs to be tested at each level (unit, integration, e2e)?
   Key test scenarios.

7. **Create a new Notion page** under the workspace home directory.
   Title format: `Jot Down: <Feature Name>`.

8. **Return the Notion page URL** to the user.

## Important

- This document must be specific enough that a coding agent can implement from
  it without ambiguity. Vague descriptions like "update the API" are failures.
- Include actual field names, types, endpoint paths, and status codes.
- Reference the CLAUDE.md conventions for each repo (e.g. if the repo uses
  a specific error handling pattern, the Jot Down should use that pattern).
- If you cannot determine something from the codebase, mark it as
  `⚠️ NEEDS HUMAN INPUT: <what's needed>` — do not guess.