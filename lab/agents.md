# Agent values

| Field | Cluster Agent | Incident Copilot | Support Agent |
|---|---|---|---|
| ID | `cluster-agent` | `incident-copilot` | `support-agent` |
| Model | gpt-4o (openai) | gpt-4o (openai) | gpt-4o (openai) |
| Description | Troubleshoots the LedgerLite namespace with read-only tools. | Works a GitHub issue end to end: asks the Cluster Agent to investigate, searches the runbooks, comments the diagnosis and, after approval, marks the issue in progress. Changes nothing in the cluster. | Reads a LedgerLite issue and drafts a customer-safe reply from the product docs. |
| System prompt | `prompts/cluster-agent.md` | `prompts/incident-copilot.md` | `prompts/support-agent.md` |
| Tools | see `tools.md` | see `tools.md` | see `tools.md` |
| Skill | none | `github-issues-board` | `github-issues-board` |
| Sub-agent | none | `cluster-agent` | none |
| Approval | none | `update_issue` | none |
| Visible to group | `oncall` | `oncall` | `support` |

## Skill
Name `github-issues-board`; body: `skills/github-issues-board/SKILL.md`.

## Datasources
| Datasource | Upload folder | Group access |
|---|---|---|
| `runbooks` | `docs/runbooks/` (14 files) | `oncall` |
| `product-docs` | `docs/product/` (6 files) | `support`, `oncall` |
