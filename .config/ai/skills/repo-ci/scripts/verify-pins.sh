#!/usr/bin/env bash
# Check workflow pins against their upstream release tags.
#
# For every `uses: OWNER/REPO[/PATH]@REF` in the given workflow files
# (default: .github/workflows/*.yml and *.yaml):
#
# - a 40-character SHA must carry a `# TAG` comment, and the tag must
#   exist as a Git tag in OWNER/REPO and resolve to that commit through
#   the GitHub API;
# - any other ref must be a full version tag (vX.Y.Z) covered by
#   .github/workflows/actions.lock; reusable workflow calls, which the
#   lockfile does not lock, must use a SHA;
# - local (./) and docker:// references are skipped.
#
# Prints one tab-separated line per pin: status, target, pinned tag and its
# release date, latest release and its date. A release newer than the pin
# is information, not a failure: a Dependabot cooldown waits for it on
# purpose. Exits 1 if any pin is wrong or unverified.
#
# Needs Python 3 with PyYAML and an authenticated gh. Read-only.
set -euo pipefail

if (( $# == 0 )); then
  if [[ -L .github || -L .github/workflows ]]; then
    echo "verify-pins: refusing linked workflow directory" >&2
    exit 1
  fi
  shopt -s nullglob
  set -- .github/workflows/*.yml .github/workflows/*.yaml
fi
if (( $# == 0 )); then
  echo "verify-pins: no workflow files found" >&2
  exit 1
fi

lockfile=.github/workflows/actions.lock
if [[ -L .github || -L .github/workflows || -L $lockfile || ( -e $lockfile && ! -f $lockfile ) ]]; then
  echo "verify-pins: refusing linked or nonregular lockfile path" >&2
  exit 1
fi
status=0

valid_repo() {
  local owner name
  [[ $1 =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || return 1
  owner=${1%%/*}
  name=${1#*/}
  [[ $owner != . && $owner != .. && $name != . && $name != .. ]]
}

valid_tag() {
  # Reject path traversal, query/fragment delimiters, empty segments and bare
  # 40-hex commit SHAs (which are not tags).
  [[ $1 =~ ^[A-Za-z0-9._/+~-]+$ ]] || return 1
  [[ $1 != /* && $1 != */ && $1 != *//* && $1 != *..* ]] || return 1
  [[ ! $1 =~ ^[0-9a-fA-F]{40}$ ]]
}

# Resolve a Git tag name in OWNER/REPO to its commit SHA, dereferencing
# annotated tags. Fails if TAG is not an actual tag in OWNER/REPO.
resolve_tag_commit() {
  local repo=$1 tag=$2 obj type sha hops=0
  obj=$(gh api "repos/$repo/git/ref/tags/$tag" --jq '.object.type + " " + .object.sha' 2>/dev/null) || return 1
  type=${obj%% *}
  sha=${obj#* }
  while [[ $type == tag ]]; do
    hops=$((hops + 1))
    (( hops <= 5 )) || return 1
    [[ $sha =~ ^[0-9a-f]{40}$ ]] || return 1
    obj=$(gh api "repos/$repo/git/tags/$sha" --jq '.object.type + " " + .object.sha' 2>/dev/null) || return 1
    type=${obj%% *}
    sha=${obj#* }
  done
  [[ $type == commit && $sha =~ ^[0-9a-f]{40}$ ]] || return 1
  printf '%s\n' "$sha"
}

lockfile_has_key() {
  [[ -f $lockfile ]] || return 1
  awk -v key="'$1':" '$1 == key { found=1; exit } END { exit !found }' "$lockfile"
}

# A failed gh api call still writes the error body to stdout, so keep its
# output only when it succeeds.
release_date() { # repo tag -> publication date, or "-" when the tag has no release
  local date
  if date=$(gh api "repos/$1/releases/tags/$2" --jq .published_at 2>/dev/null); then
    echo "$date"
  else
    echo "-"
  fi
}

latest_release() { # repo -> "tag<TAB>date", or "-<TAB>-"
  local latest
  if latest=$(gh api "repos/$1/releases/latest" --jq '.tag_name + "\t" + .published_at' 2>/dev/null); then
    echo "$latest"
  else
    printf -- '-\t-\n'
  fi
}

# Parse every file before making API requests. A failed command substitution
# stops the script, unlike a failed producer in a process substitution.
pins=$(python3 -I - "$@" <<'PY'
import os
import re
import stat
import sys
from pathlib import Path

import yaml


class WorkflowLoader(yaml.BaseLoader):
    def compose_node(self, parent, index):
        # Reusing a steps sequence in many jobs can multiply the work
        # even when the source file is small.
        if self.check_event(yaml.AliasEvent):
            raise ValueError("YAML aliases are unsupported")
        return super().compose_node(parent, index)


pins = {}
remaining = 1024 * 1024


def read_workflow(path):
    # Open each directory without following links in an untrusted checkout.
    limit = 1024 * 1024
    parents = path.parent.parts[1:] if path.is_absolute() else path.parent.parts
    directory = os.open(path.anchor or ".", os.O_RDONLY | os.O_DIRECTORY)
    try:
        for part in parents:
            child = os.open(part, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=directory)
            os.close(directory)
            directory = child
        fd = os.open(path.name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=directory)
    finally:
        os.close(directory)
    with os.fdopen(fd, "rb") as stream:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            raise ValueError("expected a regular file")
        data = stream.read(limit + 1)
        if len(data) > limit:
            raise ValueError("workflow exceeds 1 MiB")
        return data.decode("utf-8-sig")


def mapping(node):
    if not isinstance(node, yaml.MappingNode):
        raise ValueError("expected a mapping")
    fields = {}
    for key, value in node.value:
        if not isinstance(key, yaml.ScalarNode) or key.value == "<<" or key.value.lower() in fields:
            raise ValueError("unsupported or duplicate key")
        fields[key.value.lower()] = value
    return fields


def collect(fields, source):
    global remaining
    if "uses" not in fields:
        return
    node = fields["uses"]
    if not isinstance(node, yaml.ScalarNode):
        raise ValueError("invalid uses value")
    target = node.value.strip()
    if target.startswith(("./", "docker://", "$/")):
        return
    if (not target.isascii() or not target.isprintable()
            or not re.fullmatch(r"[^@\s]+@[^@\s]+", target)):
        raise ValueError("expected a remote action with a ref")
    # Compose keeps source offsets without constructing arbitrary YAML objects.
    # A release tag must follow the scalar on the same source line.
    match = re.compile(r"[ \t]+#[ \t]*([^\s]+)").match(source, node.end_mark.index)
    tag = match[1] if match else ""
    if tag and not re.fullmatch(r"[!-~]+", tag):
        raise ValueError("invalid version comment")
    # Both fields are ASCII. Account for the tab and newline before
    # storing each unique record, across all input files.
    record = f"{target}\t{tag}"
    if record in pins:
        return
    remaining -= len(record) + 1
    if remaining < 0 or len(record) > 4096 or len(pins) >= 1000:
        raise ValueError("workflow pin limit exceeded")
    pins[record] = None


for filename in sys.argv[1:]:
    try:
        source = read_workflow(Path(filename))
        workflow = mapping(yaml.compose(source, Loader=WorkflowLoader))
        jobs = mapping(workflow.get("jobs"))
        if not jobs:
            raise ValueError("missing jobs")
        for job in jobs.values():
            fields = mapping(job)
            collect(fields, source)
            if "steps" in fields:
                steps = fields["steps"]
                if not isinstance(steps, yaml.SequenceNode):
                    raise ValueError("expected a list of steps")
                for step in steps.value:
                    collect(mapping(step), source)
    except (OSError, ValueError, yaml.YAMLError, RecursionError) as error:
        # YAML exceptions may include private lines from the workflow.
        sys.exit(f"verify-pins: cannot read workflow {ascii(filename)} ({type(error).__name__})")

for record in pins:
    print(record)
PY
)

printf 'STATUS\tTARGET\tPINNED\tPINNED_DATE\tLATEST\tLATEST_DATE\n'
while IFS=$'\t' read -r target comment; do
  [[ -n $target ]] || continue
  name=${target%@*}
  ref=${target##*@}
  repo=$(cut -d/ -f1-2 <<<"$name")
  if ! valid_repo "$repo"; then
    printf 'INVALID\t%s\t%s\t-\t-\t-\n' "$target" "${comment:--}"
    status=1
    continue
  fi
  # The lockfile keys an action in a subdirectory, such as
  # github/codeql-action/init, by its repository: github/codeql-action@ref.
  lock_key="$repo@$ref"
  latest=$(latest_release "$repo")

  if [[ $ref =~ ^[0-9a-f]{40}$ ]]; then
    if [[ -z $comment ]]; then
      printf 'NO-TAG\t%s\t-\t-\t%s\n' "$target" "$latest"
      status=1
      continue
    fi
    if ! valid_tag "$comment"; then
      printf 'INVALID-TAG\t%s\t%s\t-\t%s\n' "$target" "$comment" "$latest"
      status=1
      continue
    fi
    if ! resolved=$(resolve_tag_commit "$repo" "$comment"); then
      printf 'UNRESOLVED\t%s\t%s\t-\t%s\n' "$target" "$comment" "$latest"
      status=1
      continue
    fi
    if [[ $resolved != "$ref" ]]; then
      printf 'MISMATCH\t%s\t%s (is %s)\t%s\t%s\n' "$target" "$comment" "$resolved" \
        "$(release_date "$repo" "$comment")" "$latest"
      status=1
      continue
    fi
    printf 'OK\t%s\t%s\t%s\t%s\n' "$target" "$comment" "$(release_date "$repo" "$comment")" "$latest"
  elif [[ $name == */.github/workflows/* ]]; then
    printf 'UNPINNED\t%s\t%s\t-\t%s\n' "$target" "$ref" "$latest"
    status=1
  elif lockfile_has_key "$lock_key" && ! [[ $ref =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    # Locked, but to a branch or partial tag that can move. zizmor's ref-pin
    # policy accepts these, so this job is what catches them.
    printf 'FLOATING\t%s\t%s\t-\t%s\n' "$target" "$ref" "$latest"
    status=1
  elif lockfile_has_key "$lock_key"; then
    printf 'LOCKED\t%s\t%s\t%s\t%s\n' "$target" "$ref" "$(release_date "$repo" "$ref")" "$latest"
  else
    printf 'UNPINNED\t%s\t%s\t-\t%s\n' "$target" "$ref" "$latest"
    status=1
  fi
done <<<"$pins"

exit "$status"
