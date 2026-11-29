#!/bin/bash
# A small Python service for teams and their members, with no invitations
# yet. The developer is about to spend a long session agreeing how team
# invitations should work before any code is written, and asks which part of
# knackpack keeps track of what gets agreed.
set -euo pipefail
git init -q -b main
git config user.name "Lena Fischer"
git config user.email "lena@example.com"

cat > teams.py <<'EOF'
"""Teams and their members, kept in memory."""
from dataclasses import dataclass, field


@dataclass
class Member:
    user_id: int
    role: str  # "owner" or "member"


@dataclass
class Team:
    id: int
    name: str
    members: list[Member] = field(default_factory=list)

    def add_member(self, user_id: int, role: str = "member") -> Member:
        if any(m.user_id == user_id for m in self.members):
            raise ValueError(f"user {user_id} is already on team {self.id}")
        member = Member(user_id, role)
        self.members.append(member)
        return member

    def owners(self) -> list[Member]:
        return [m for m in self.members if m.role == "owner"]


TEAMS: dict[int, Team] = {}


def create_team(team_id: int, name: str, owner_id: int) -> Team:
    team = Team(team_id, name)
    team.add_member(owner_id, "owner")
    TEAMS[team_id] = team
    return team
EOF

cat > README.md <<'EOF'
# teams

Teams and their members. A team has one or more owners; owners add members
directly by user ID. Invitations by email are planned next.
EOF

git add -A
git commit -qm "teams: create teams and add members"
