# MCP servers to register

Add both in the CAIPE UI. Both run inside the pod already; you only register them.
All values below are PROVISIONAL until Phase 0 confirms the service names and ports in the baked image.

| Field | Server 1 | Server 2 |
|---|---|---|
| ID | `k8s-readonly` | `github-issues` |
| Name | Kubernetes (read-only) | GitHub Issues |
| Description | Read-only Kubernetes tools: list and get resources, pod logs, events | LedgerLite demo issues: read, comment, update labels |
| Transport | HTTP | HTTP |
| Endpoint | `http://k8s-readonly-mcp.incident-lab.svc:8000/mcp` | `http://github-issues-mcp.incident-lab.svc:8000/mcp` |

After saving each server, run **Probe**. Expected: `k8s-readonly` lists the Kubernetes tools; `github-issues` lists the issue tools.
