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

2. **Verify Notion permissions.** Before doing any work, test that the Notion
   MCP can both read and write to the configured `home_directory`. Fetch the
   home directory page using `notion-fetch`. If the fetch fails or returns an
   access error:
   - Tell the user: "The Notion integration does not have access to your
     home directory page. Please re-authorize the Notion MCP connection
     (run `/mcp` to check status) and ensure the integration has edit
     access to the target page."
   - **STOP.** Do not proceed until permissions are confirmed.

3. **Fetch the Scoping Document** from Notion via MCP. Find and fetch the
   linked PRD as well.

4. **Validate that both the Scoping Doc and PRD are complete.** Scan both
   documents for any sections that require human intervention. Check for ALL
   of the following markers in each document:
   - `⚠️ NEEDS HUMAN INPUT` or `NEEDS HUMAN INPUT`
   - Open Questions marked as unresolved (`OQ-x` items without an answer)
   - Sections containing `TBD`, `TODO`, `[placeholder]`, or `[to be defined]`
   - Empty or stub sections (e.g. a heading with no content underneath)
   - Unresolved risks without mitigations in the Scoping Doc
   - PRD requirements (`REQ-xx`) referenced in the Scoping Doc that are
     incomplete or missing from the PRD

   **Classify each marker as blocking or non-blocking:**

   A marker is **non-blocking** (warn only) when ALL of these are true:
   - It is a `TBD` or `TODO` inside a table cell
   - The same row has a Resolution, Notes, or similar column that explicitly
     acknowledges it (e.g. "Not relevant in this moment", "Deferred to
     scoping", "Will be determined during engineering estimation")
   - The field is inherently a downstream concern — such as Duration,
     Estimate, or Timeline fields whose values are outputs of a later
     process, not inputs to this one

   Everything else is **blocking** — including `NEEDS HUMAN INPUT`, unresolved
   Open Questions, empty sections, and any `TBD` without an accompanying
   resolution.

   **If blocking items exist:**
   - List **every single one** to the user, grouped by document and section,
     including the exact marker text and its location.
   - Tell the user: "The source documents have unresolved items that must be
     completed before a Jot Down can be generated. Please resolve them in
     Notion and re-run this skill."
   - **STOP. Do NOT proceed.** Do not generate a partial Jot Down.

   **If only non-blocking items exist:**
   - List them in an "Acknowledged TBDs (non-blocking)" section so the user
     is aware.
   - **Proceed** with generation.

5. **Identify affected repositories** from the Scoping Doc. For each one,
   navigate to the repo path and read its `CLAUDE.md`.

6. **Read relevant source code** in the affected repos to understand current
   implementation details: data models, API endpoints, service interactions,
   existing patterns.

7. **If a Jot Down template is configured** in workspace.yaml, follow its
   structure. Otherwise, use the default structure below.

8. **Generate the Jot Down Implementation Spec:**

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

9. **Create a new Notion page** under the workspace home directory.
   Title format: `Jot Down: <Feature Name>`.

10. **Return the Notion page URL** to the user.

## Important

- This document must be specific enough that a coding agent can implement from
  it without ambiguity. Vague descriptions like "update the API" are failures.
- Include actual field names, types, endpoint paths, and status codes.
- Reference the CLAUDE.md conventions for each repo (e.g. if the repo uses
  a specific error handling pattern, the Jot Down should use that pattern).
- If you cannot determine something from the codebase, mark it as
  `⚠️ NEEDS HUMAN INPUT: <what's needed>` — do not guess.