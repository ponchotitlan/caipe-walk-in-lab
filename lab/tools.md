# Tool allow-lists

Tick exactly these tools, nothing else. `[APPROVAL]` marks the tool that must stop for a human decision
(allowed decisions: approve, edit, reject). Tool names match the official `github/github-mcp-server` (verify in Phase 0 / mock contract test).

## Cluster Agent
Server `k8s-readonly`:
- pods_list_in_namespace
- pods_get
- pods_log
- events_list
- resources_list
- resources_get

## Incident Copilot
Server `github-issues`:
- get_issue
- search_issues
- list_issues
- add_issue_comment
- update_issue   `[APPROVAL]`

Server `knowledge-base` (datasource `runbooks`):
- search
- fetch_document

Sub-agent: `cluster-agent`. Skill: `github-issues-board`.

## Support Agent
Server `github-issues`:
- get_issue
- search_issues

Server `knowledge-base` (datasource `product-docs`):
- search
- fetch_document

Skill: `github-issues-board`.
