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

2. **Fetch the PRD** from Notion using the MCP. Read it completely.

3. **Validate the PRD is complete.** Scan the entire document for any sections
   that require human intervention. Look for ALL of the following markers:
   - `⚠️ NEEDS HUMAN INPUT` or `NEEDS HUMAN INPUT`
   - Open Questions marked as unresolved (`OQ-x` items without an answer)
   - Sections containing `TBD`, `TODO`, `[placeholder]`, or `[to be defined]`
   - Empty or stub sections (e.g. a heading with no content underneath)
   - Business Case section (Section 2) missing numbers or KPIs

   If ANY unresolved items are found:
   - List **every single one** to the user, grouped by section, including the
     exact marker text and its location in the document.
   - Tell the user: "The PRD has unresolved items that must be completed before
     a Scoping Document can be generated. Please resolve them in Notion and
     re-run this skill."
   - **STOP. Do NOT proceed.** Do not generate a partial scoping doc.
     Do not skip or assume answers for unresolved items.

4. **Identify which repositories** from workspace.yaml are relevant to this
   feature. If unclear, ask the user.

5. **For each relevant repository**, read its `CLAUDE.md` to understand
   architecture, patterns, and constraints.

6. **If a scoping doc template is configured** in workspace.yaml, fetch and
   follow its structure. Otherwise, use the default structure below.

7. **Generate the Scoping Document:**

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

   ### 6. Affected Services
   Table: Service | Changes Required | Estimated Complexity (S/M/L)

8. **Create a new Notion page** under the workspace home directory.
   Title format: `Scoping: <Feature Name>`.

9. **Return the Notion page URL** to the user.

## Important

- Ground the scoping doc in the actual codebase. Reference specific services,
  modules, and patterns from the repo CLAUDE.md files.
- The validation in step 3 ensures the PRD is complete before generation begins.
  If validation was somehow bypassed, STOP and re-run validation. Do not fill
  in assumptions silently.
- Milestones must be concrete and ordered. "Build the thing" is not a milestone.
- When referencing PRD requirements in the scoping doc, use the PRD's REQ-xx
  IDs to maintain traceability. The Affected Services table should note which
  REQ-xx items each service change addresses.