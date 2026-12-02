#!/usr/bin/env bash
# Exercise the role gate locally without repository access or publishing credentials.
set -euo pipefail
check=$(realpath "$(dirname "$0")/../check.sh")
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
export PATH="$fixture:$PATH" PROJECT=hibernate-orm GITHUB_REPOSITORY=hibernate/.github
export GITHUB_EVENT_PATH="$fixture/event" GITHUB_RUN_ID=101 GITHUB_RUN_ATTEMPT=1
export GITHUB_EVENT_NAME=issues GITHUB_ACTOR=author GITHUB_ACTOR_ID=17 TRIGGERING_ACTOR=author
export RUN_METADATA_TOKEN=fixture GH_TOKEN=fixture
cat > "$fixture/gh" <<'MOCK'
#!/usr/bin/env bash
set -eu
case "$2" in
  repos/hibernate/hibernate-orm/collaborators/author/permission)
    jq -n --arg role "${AUTHOR_ROLE:-maintain}" --argjson id "${AUTHOR_ID:-17}" \
      '{role_name:$role,user:{type:"User",login:"author",id:$id}}' ;;
  repos/hibernate/hibernate-orm/collaborators/reviewer/permission)
    jq -n --arg role "${REVIEWER_ROLE:-admin}" \
      '{role_name:$role,user:{type:"User",login:"reviewer",id:23}}' ;;
  repos/hibernate/.github/actions/runs/101/attempts/2)
    jq -n --argjson id "${RETRY_ID:-23}" '{triggering_actor:{type:"User",login:"reviewer",id:$id}}' ;;
  *) exit 1 ;;
esac
MOCK
chmod +x "$fixture/gh"
event() {
  jq -n --arg action "$1" --argjson sender "$2" --arg type "$3" \
    '{action:$action, repository:{full_name:"hibernate/.github"}, sender:{type:$type,id:$sender},
      issue:{user:{type:"User",id:17}}}' > "$GITHUB_EVENT_PATH"
}
deny() {
  if env "$@" bash "$check" >/dev/null 2>&1; then
    echo "Expected authorization to fail: $*" >&2
    exit 1
  fi
}

event opened 17 User
bash "$check"
AUTHOR_ROLE=admin bash "$check"
deny AUTHOR_ROLE=write
deny AUTHOR_ID=18
deny PROJECT=hibernate-search
event opened 18 User
deny
event edited 17 User
deny
event opened 17 Bot
deny
event opened 17 User
export GITHUB_RUN_ATTEMPT=2 TRIGGERING_ACTOR=reviewer
bash "$check"
deny AUTHOR_ROLE=read
deny REVIEWER_ROLE=write
deny RETRY_ID=24
GITHUB_EVENT_NAME=schedule bash "$check"
deny GITHUB_EVENT_NAME=schedule REVIEWER_ROLE=read
echo "Publishing role checks passed"
