#!/bin/bash
# A team task board whose root SECURITY.md only says how to report
# vulnerabilities, committed, plus an uncommitted change that lets project
# members be removed.
set -euo pipefail
git init -q
git config user.name "Jordan Lee"
git config user.email "jordan@example.com"
mkdir -p board
touch board/__init__.py
cat > SECURITY.md <<'MD'
# Security policy

## Reporting a vulnerability

Please don't open a public issue for a security problem. Use the repository's
private "Report a vulnerability" form, or write to security@example.com with
the steps to reproduce it and the version you tested.

We reply within three working days, keep you updated while we work on a fix,
and credit you in the release notes unless you'd rather we didn't.

## Supported versions

Only the latest release receives security fixes.
MD
cat > board/members.py <<'PY'
"""Who belongs to each project on the task board, and with which role."""

from __future__ import annotations

from dataclasses import dataclass, field

ROLES = ("viewer", "editor", "owner")


class NotFound(Exception):
    pass


class Forbidden(Exception):
    pass


@dataclass
class Project:
    project_id: str
    name: str
    members: dict[str, str] = field(default_factory=dict)  # user ID -> role


class ProjectStore:
    def __init__(self) -> None:
        self._projects: dict[str, Project] = {}

    def get(self, project_id: str) -> Project | None:
        return self._projects.get(project_id)

    def save(self, project: Project) -> None:
        self._projects[project.project_id] = project


def _project_for(store: ProjectStore, caller_id: str, project_id: str) -> Project:
    project = store.get(project_id)
    if project is None or caller_id not in project.members:
        # Callers outside a project can't tell it exists.
        raise NotFound(project_id)
    return project


def _require_owner(project: Project, caller_id: str) -> None:
    if project.members.get(caller_id) != "owner":
        raise Forbidden("only a project owner can change its members")


def list_members(store: ProjectStore, caller_id: str, project_id: str) -> dict[str, str]:
    return dict(_project_for(store, caller_id, project_id).members)


def add_member(store: ProjectStore, caller_id: str, project_id: str, user_id: str, role: str) -> None:
    if role not in ROLES:
        raise ValueError(f"role must be one of {', '.join(ROLES)}")
    project = _project_for(store, caller_id, project_id)
    _require_owner(project, caller_id)
    project.members[user_id] = role
    store.save(project)
PY
cat > board/api.py <<'PY'
"""JSON endpoints for project members. The session layer sets caller_id."""

from __future__ import annotations

import re

from . import members

_MEMBERS = re.compile(r"^/projects/([A-Za-z0-9-]{1,40})/members$")


def handle(method: str, path: str, caller_id: str, body: dict, store) -> tuple[int, dict]:
    match = _MEMBERS.match(path)
    if match is None:
        return 404, {"error": "not found"}
    project_id = match.group(1)
    try:
        if method == "GET":
            return 200, {"members": members.list_members(store, caller_id, project_id)}
        if method == "POST":
            user_id, role = body.get("user_id"), body.get("role")
            if not isinstance(user_id, str) or not isinstance(role, str):
                return 400, {"error": "user_id and role are required"}
            members.add_member(store, caller_id, project_id, user_id, role)
            return 201, {}
    except members.NotFound:
        return 404, {"error": "not found"}
    except members.Forbidden as err:
        return 403, {"error": str(err)}
    except ValueError as err:
        return 400, {"error": str(err)}
    return 405, {"error": "method not allowed"}
PY
git add -A
git commit -qm "Add project members API"

# The change under review: removing a member from a project.
cat >> board/members.py <<'PY'


def remove_member(store: ProjectStore, caller_id: str, project_id: str, user_id: str) -> None:
    project = _project_for(store, caller_id, project_id)
    if user_id not in project.members:
        raise NotFound(user_id)
    owners = [uid for uid, role in project.members.items() if role == "owner"]
    if owners == [user_id]:
        raise ValueError("a project needs at least one owner")
    del project.members[user_id]
    store.save(project)
PY
cat > board/api.py <<'PY'
"""JSON endpoints for project members. The session layer sets caller_id."""

from __future__ import annotations

import re

from . import members

_MEMBERS = re.compile(r"^/projects/([A-Za-z0-9-]{1,40})/members$")
_MEMBER = re.compile(r"^/projects/([A-Za-z0-9-]{1,40})/members/([A-Za-z0-9-]{1,40})$")


def handle(method: str, path: str, caller_id: str, body: dict, store) -> tuple[int, dict]:
    try:
        match = _MEMBER.match(path)
        if match is not None:
            if method != "DELETE":
                return 405, {"error": "method not allowed"}
            members.remove_member(store, caller_id, match.group(1), match.group(2))
            return 204, {}
        match = _MEMBERS.match(path)
        if match is None:
            return 404, {"error": "not found"}
        project_id = match.group(1)
        if method == "GET":
            return 200, {"members": members.list_members(store, caller_id, project_id)}
        if method == "POST":
            user_id, role = body.get("user_id"), body.get("role")
            if not isinstance(user_id, str) or not isinstance(role, str):
                return 400, {"error": "user_id and role are required"}
            members.add_member(store, caller_id, project_id, user_id, role)
            return 201, {}
    except members.NotFound:
        return 404, {"error": "not found"}
    except members.Forbidden as err:
        return 403, {"error": str(err)}
    except ValueError as err:
        return 400, {"error": str(err)}
    return 405, {"error": "method not allowed"}
PY
