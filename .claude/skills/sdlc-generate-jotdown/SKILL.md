---
name: sdlc-generate-jotdown
description: Generate a Jot Down Implementation Spec from a Scoping Doc and its linked PRD
disable-model-invocation: true
---

# /sdlc-generate-jotdown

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

5. **Select milestone scope.** Check if the Scoping Doc contains milestones
   (look for a "Steps & Milestones" section, a numbered milestone list, or a
   phasing table). If milestones are found:

   - Present them to the user via `AskUserQuestion`, listing each milestone
     by name/number (e.g. "Milestone 1: Activity Log Backend",
     "Milestone 2: Export Backend"). Include a brief scope summary for each.
   - Let the user pick **one or more** milestones (`multiSelect: true`).
   - At least one milestone must be selected to proceed.

   **Each selected milestone produces a separate Jot Down document.** If the
   user selects milestones 1, 2, and 3, the skill generates three independent
   Notion pages:
   - `Jot Down — <Feature> (Milestone 1: Activity Log Backend)`
   - `Jot Down — <Feature> (Milestone 2: Export Backend)`
   - `Jot Down — <Feature> (Milestone 3: Import Backend)`

   Steps 6–11 are executed **once per selected milestone**. Each iteration
   is scoped to that milestone only — database changes, API specs, service
   interactions, and deployment stages must be relevant to that milestone.
   Cross-milestone dependencies should be noted but not detailed.

   If no milestones are found in the Scoping Doc, skip this step and
   generate a single Jot Down covering the entire scope.

6. **Identify affected repositories** from the Scoping Doc (filtered to the
   current milestone). For each one, navigate to the repo path and read
   its `CLAUDE.md`.

7. **Read relevant source code** in the affected repos to understand current
   implementation details: data models, API endpoints, service interactions,
   existing patterns.

8. **Surface architectural decisions.** Before generating, identify any
   design choices where multiple valid approaches exist that were not already
   resolved in the Scoping Doc. Common examples:

   - Synchronous (HTTP) vs asynchronous (message queue / events) processing
   - New model/table within an existing service vs new microservice
   - Existing database vs new dedicated database
   - REST vs gRPC vs GraphQL for a new API surface
   - Streaming vs batch for data processing
   - Specific library or framework choices (e.g. which CSV parser, which
     validation library)
   - Schema design trade-offs (embedded vs referenced documents, normalized
     vs denormalized)

   For each decision found, present it to the user using `AskUserQuestion`
   with concrete options. Explain the trade-offs briefly (1-2 sentences per
   option). Include relevant context from the codebase (e.g. "the existing
   service uses Mongoose with embedded documents for similar data").

   The user can:
   - **Pick an option** — the Jot Down will use that decision.
   - **Choose "Pending"** — the decision is recorded in the Jot Down as
     `⚠️ PENDING DECISION: <description>` so it can be resolved later.

   Skip decisions that were already made in the Scoping Doc — reference
   them instead. Batch related decisions into a single question set when
   possible (up to 4 questions per `AskUserQuestion` call). Do NOT silently
   pick an approach — always ask.

9. **If a Jot Down template is configured** in workspace.yaml, follow its
   structure. Otherwise, use the default structure below.

10. **Generate the Jot Down Implementation Spec:**

   ### Title: Jot Down — <Feature Name> (Milestone N: <Milestone Name>)
   If covering the full scope (no milestones), omit the parenthetical.
   ### References: [PRD link] | [Scoping Doc link]
   ### Milestone: N of M — <Milestone Name>
   ### Author / Date / Status: Draft

   ### 1. Architectural Decisions
   Table: Decision | Options Considered | Chosen Approach | Rationale

   Include every decision surfaced in step 7 and any already resolved in
   the Scoping Doc. For pending decisions, set Chosen Approach to
   `⚠️ PENDING DECISION` and Rationale to the context that will help the
   team resolve it later.

   ### 2. Overall Solution
   Technical narrative: what are we building, how do the pieces fit together,
   and what's the end-to-end flow?

   ### 3. Database Model Changes
   For each affected database:
   - Current schema (relevant tables/collections)
   - Proposed changes (new fields, new tables, indexes)
   - Migration strategy
   - Backward compatibility notes

   ### 4. API Specifications
   For each new or modified endpoint:
   - Method, path, description
   - Request schema (with types)
   - Response schema (with types)
   - Error responses
   - Authentication requirements

   ### 5. System Design
   - Component diagram or description of service interactions
   - Data flow for the primary use case
   - Sequence of operations

   ### 6. Service Interactions
   Which services call which? New inter-service communication. Message
   formats if using queues/events.

   ### 7. Dependencies
   External services, third-party APIs, shared libraries that need updates.

   ### 8. Feature Flags
   Which feature flags are needed? Default states. Rollout strategy.

   ### 9. Deployment Stages
   Ordered list of what gets deployed when. Rollback plan for each stage.

   ### 10. Testing Strategy
   What needs to be tested at each level (unit, integration, e2e)?
   Key test scenarios.

11. **Create a new Notion page** under the workspace home directory.
    Title format: `Jot Down: <Feature Name> (Milestone N: <Name>)`.
    If covering the full scope (no milestones): `Jot Down: <Feature Name>`.

12. **Repeat steps 6–11** for each remaining selected milestone.

13. **Return all Notion page URLs** to the user, listed by milestone.

## Important

- This document must be specific enough that a coding agent can implement from
  it without ambiguity. Vague descriptions like "update the API" are failures.
- Include actual field names, types, endpoint paths, and status codes.
- Reference the CLAUDE.md conventions for each repo (e.g. if the repo uses
  a specific error handling pattern, the Jot Down should use that pattern).
- If you cannot determine something from the codebase, mark it as
  `⚠️ NEEDS HUMAN INPUT: <what's needed>` — do not guess.