"""Mock GitHub issues MCP server for the Incident Copilot lab.

Tool names and argument shapes follow github/github-mcp-server (get_issue, list_issues,
search_issues, add_issue_comment, update_issue). Data comes from /data/issues.json; writes stay
in memory, so restarting the pod resets the board. Served over MCP streamable HTTP at :8000/mcp.
"""
import json
import re
from datetime import datetime, timezone

from mcp.server.fastmcp import FastMCP

DATA = json.load(open("/data/issues.json"))
OWNER, REPO = DATA["owner"], DATA["repo"]
ISSUES = {i["number"]: i for i in DATA["issues"]}

mcp = FastMCP("github-issues-mock", host="0.0.0.0", port=8000, stateless_http=True)


def _now():
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _check(owner, repo):
    if (owner, repo) != (OWNER, REPO):
        raise ValueError(f"Repository {owner}/{repo} not found")


def _get(owner, repo, number):
    _check(owner, repo)
    if number not in ISSUES:
        raise ValueError(f"Issue #{number} not found")
    return ISSUES[number]


def _url(i):
    return f"https://github.com/{OWNER}/{REPO}/issues/{i['number']}"


def _summary(i):
    return {"number": i["number"], "title": i["title"], "state": i["state"], "labels": i["labels"],
            "user": i["user"], "created_at": i["created_at"], "comments": len(i["comments"]), "html_url": _url(i)}


def _full(i):
    return {**_summary(i), "body": i["body"], "comments_list": i["comments"]}


@mcp.tool()
def get_issue(owner: str, repo: str, issue_number: int) -> dict:
    """Get the contents of an issue: title, body, state, labels, author and comments."""
    return _full(_get(owner, repo, issue_number))


@mcp.tool()
def list_issues(owner: str, repo: str, state: str = "open", labels: list[str] | None = None) -> dict:
    """List issues in a repository, optionally filtered by state (open, closed, all) and labels."""
    _check(owner, repo)
    out = [i for i in ISSUES.values()
           if state.lower() in ("all", i["state"]) and all(l in i["labels"] for l in (labels or []))]
    return {"total_count": len(out), "issues": [_summary(i) for i in out]}


@mcp.tool()
def search_issues(query: str, perPage: int = 30) -> dict:
    """Search issues with GitHub syntax: repo:owner/name, label:x, state:open|closed, is:issue, plus free text."""
    repo = OWNER + "/" + REPO
    labels, state, words = [], None, []
    for tok in re.findall(r'(?:[^\s"]+|"[^"]*")+', query):
        key, _, val = tok.partition(":")
        val = val.strip('"')
        if key == "repo" and val:
            repo = val
        elif key == "label" and val:
            labels.append(val)
        elif key in ("state", "is") and val in ("open", "closed"):
            state = val
        elif key in ("is", "type") and val in ("issue", "pr"):
            continue
        else:
            words.append(tok.strip('"').lower())
    if repo != f"{OWNER}/{REPO}":
        return {"total_count": 0, "items": []}
    out = [i for i in ISSUES.values()
           if (state is None or i["state"] == state) and all(l in i["labels"] for l in labels)
           and all(w in (i["title"] + " " + i["body"]).lower() for w in words)]
    # Search results do not include the issue body.
    return {"total_count": len(out), "items": [_summary(i) for i in out[:perPage]]}


@mcp.tool()
def add_issue_comment(owner: str, repo: str, issue_number: int, body: str) -> dict:
    """Add a comment to an issue."""
    issue = _get(owner, repo, issue_number)
    comment = {"id": sum(len(i["comments"]) for i in ISSUES.values()) + 1, "user": "incident-copilot",
               "created_at": _now(), "body": body}
    issue["comments"].append(comment)
    return comment


@mcp.tool()
def update_issue(owner: str, repo: str, issue_number: int, title: str | None = None, body: str | None = None,
                 state: str | None = None, labels: list[str] | None = None) -> dict:
    """Update an issue's title, body, state (open or closed) or labels. `labels` replaces the whole label set."""
    issue = _get(owner, repo, issue_number)
    if title is not None:
        issue["title"] = title
    if body is not None:
        issue["body"] = body
    if state is not None:
        if state not in ("open", "closed"):
            raise ValueError("state must be 'open' or 'closed'")
        issue["state"] = state
    if labels is not None:
        issue["labels"] = list(labels)
    return _full(issue)


if __name__ == "__main__":
    mcp.run(transport="streamable-http")
