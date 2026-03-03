---
name: generate-scoping-doc
description: Generate a Scoping Document from a PRD
disable-model-invocation: true
---

# /generate-scoping-doc

Generate a Scoping Document from a PRD. The Scoping Doc is the engineering
team's response to "how will we build this?"

## Input

$ARGUMENTS — A Notion URL or page ID pointing to an existing PRD.

## Procedure

1. **Load workspace.yaml** from the monorepo root. Read Notion config and
   the list of allowed repositories.

2. **Verify Notion permissions.** Before doing any work, test that the Notion
   MCP can both read and write to the configured `home_directory`. Fetch the
   home directory page using `notion-fetch`. If the fetch fails or returns an
   access error:
   - Tell the user: "The Notion integration does not have access to your
     home directory page. Please re-authorize the Notion MCP connection
     (run `/mcp` to check status) and ensure the integration has edit
     access to the target page."
   - **STOP.** Do not proceed until permissions are confirmed.

3. **Fetch the PRD** from Notion using the MCP. Read it completely.

3. **Validate the PRD is complete.** Scan the entire document for any sections
   that require human intervention. Check for ALL of the following markers:
   - `⚠️ NEEDS HUMAN INPUT` or `NEEDS HUMAN INPUT`
   - Open Questions marked as unresolved (`OQ-x` items without an answer)
   - Sections containing `TBD`, `TODO`, `[placeholder]`, or `[to be defined]`
   - Empty or stub sections (e.g. a heading with no content underneath)
   - Business Case section (Section 2) missing numbers or KPIs

   **Classify each marker as blocking or non-blocking:**

   A marker is **non-blocking** (warn only) when ALL of these are true:
   - It is a `TBD` or `TODO` inside a table cell
   - The same row has a Resolution, Notes, or similar column that explicitly
     acknowledges it (e.g. "Not relevant in this moment", "Deferred to
     scoping", "Will be determined during engineering estimation")
   - The field is inherently a downstream concern — such as Duration,
     Estimate, or Timeline fields whose values are outputs of the scoping
     process, not inputs to it

   Everything else is **blocking** — including `NEEDS HUMAN INPUT`, unresolved
   Open Questions, empty sections, and any `TBD` without an accompanying
   resolution.

   **If blocking items exist:**
   - List **every single one** to the user, grouped by section, including the
     exact marker text and its location in the document.
   - Tell the user: "The PRD has unresolved items that must be completed before
     a Scoping Document can be generated. Please resolve them in Notion and
     re-run this skill."
   - **STOP. Do NOT proceed.** Do not generate a partial scoping doc.

   **If only non-blocking items exist:**
   - List them in an "Acknowledged TBDs (non-blocking)" section so the user
     is aware.
   - **Proceed** with generation.

5. **Identify which repositories** from workspace.yaml are relevant to this
   feature. If unclear, ask the user.

6. **For each relevant repository**, read its `CLAUDE.md` to understand
   architecture, patterns, and constraints.

7. **Surface architectural decisions.** Before generating, identify any
   design choices where multiple valid approaches exist. Common examples:

   - Synchronous (HTTP) vs asynchronous (message queue / events) processing
   - New model/table within an existing service vs new microservice
   - Existing database vs new dedicated database
   - REST vs gRPC vs GraphQL for a new API surface
   - Streaming vs batch for data processing
   - Monorepo module vs separate repository
   - Server-side rendering vs client-side for a new page/flow

   For each decision found, present it to the user using `AskUserQuestion`
   with concrete options. Explain the trade-offs briefly (1-2 sentences per
   option). Include relevant context from the codebase (e.g. "the existing
   service already uses RabbitMQ for X").

   The user can:
   - **Pick an option** — the scoping doc will use that decision.
   - **Choose "Pending"** — the decision is recorded in the scoping doc as
     `⚠️ PENDING DECISION: <description>` so it can be resolved later.

   Batch related decisions into a single question set when possible (up to
   4 questions per `AskUserQuestion` call). Do NOT silently pick an approach
   — always ask.

8. **If a scoping doc template is configured** in workspace.yaml, fetch and
   follow its structure. Otherwise, use the default structure below.

9. **Generate the Scoping Document:**

   ### Title: Scoping — <Feature Name>
   ### PRD Reference: [link to PRD]
   ### Author / Date / Status: Draft

   ### 1. Context
   Brief summary of the problem and business case from the PRD. Reference the
   PRD's Problem Statement (Section 1) and Business Case (Section 2). Link
   back to the PRD. Include the PRD's Goal IDs (G-x) that this scoping doc
   addresses.

   ### 2. Problem
   Technical restatement of the problem. What needs to change in our systems?

   ### 3. Solution
   High-level approach. Which services are affected and how.

   #### 3.1 Steps & Milestones
   Break the solution into deliverable milestones. Each milestone should be
   independently deployable or testable.

   ### 4. Scope
   #### In Scope (for this iteration)
   #### Out of Scope (deferred / separate effort)

   ### 5. Risks & Mitigations
   Technical risks, dependencies, unknowns. Each risk must have a mitigation.

   ### 6. Architectural Decisions
   Table: Decision | Options Considered | Chosen Approach | Rationale

   Include every decision surfaced in step 7. For pending decisions, set
   Chosen Approach to `⚠️ PENDING DECISION` and Rationale to the context
   that will help the team resolve it later.

   ### 7. Affected Services
   Table: Service | Changes Required | Estimated Complexity (S/M/L)

10. **Create a new Notion page** under the workspace home directory.
    Title format: `Scoping: <Feature Name>`.

11. **Return the Notion page URL** to the user.

## Important

- Ground the scoping doc in the actual codebase. Reference specific services,
  modules, and patterns from the repo CLAUDE.md files.
- The validation in step 4 ensures the PRD is complete before generation begins.
  If validation was somehow bypassed, STOP and re-run validation. Do not fill
  in assumptions silently.
- Milestones must be concrete and ordered. "Build the thing" is not a milestone.
- When referencing PRD requirements in the scoping doc, use the PRD's REQ-xx
  IDs to maintain traceability. The Affected Services table should note which
  REQ-xx items each service change addresses.