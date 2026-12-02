"""Read the opened issue event saved by Actions, using the issue form's field order."""
# Python's standard library lets us parse the ordered Markdown fields, validate
# versions, and encode multiline highlights as one JSON output without shell quoting.
import json
import os
import re
from pathlib import Path

fields = ["Operation", "Project", "Branch", "Release version", "Release highlights"]
body = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())["issue"]["body"] or ""
# GitHub renders the form as Markdown. Parse ordered fields once, leaving the
# final textarea intact even when the highlights include their own headings.
values = []
for line in body.splitlines():
    if len(values) < len(fields) and line == "### " + fields[len(values)]:
        values.append([])
    elif values:
        values[-1].append(line)
    elif line.strip():
        raise SystemExit("Use the release command form.")
if len(values) != len(fields):
    raise SystemExit("Submit all release command form headings in their original order.")
answers = ("\n".join(lines).strip() for lines in values)
operation, project, branch, version, highlights = (
    "" if value == "_No response_" else value for value in answers
)
if operation not in {"Release dry run", "Release", "Snapshot"}:
    raise SystemExit("Select a valid publication operation.")
if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", project) or not re.fullmatch(r"main|[0-9]+\.[0-9]+", branch):
    raise SystemExit("Select a configured Hibernate project and main or a numbered series branch.")
if version and not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+(?:\.(?:Final|(?:Alpha|Beta|CR)[0-9]+))?", version):
    raise SystemExit("Enter a valid release version.")
if operation == "Snapshot" and (version or highlights):
    raise SystemExit("Leave the release fields empty for a snapshot.")
if operation != "Snapshot" and branch == "main" and not version:
    raise SystemExit("Enter an explicit release version for main.")
# One JSON value on a single output line preserves multiline notes as data.
request = dict(operation=operation, project=project, branch=branch, version=version, highlights=highlights)
with open(os.environ["GITHUB_OUTPUT"], "a") as outputs:
    print("request=" + json.dumps(request), file=outputs)
