#!/usr/bin/env bash
set -euo pipefail

# An issue's editable text, author_association and labels carry no authority.
# Bind the original requester to GitHub's immutable user ID, including on reruns.
check_role() {
  local login=$1 expected_id=$2 permission
  permission=$(gh api "repos/hibernate/$PROJECT/collaborators/$login/permission")
  if ! jq -e --arg login "$login" --arg id "$expected_id" '
       (.role_name == "admin" or .role_name == "maintain") and
       .user.type == "User" and (.user.login | ascii_downcase) == ($login | ascii_downcase) and
       (.user.id | type == "number") and (.user.id | tostring) == $id
     ' <<< "$permission" >/dev/null; then
    echo "::error::GitHub must confirm the maintain or admin role for $login on hibernate/$PROJECT."
    exit 1
  fi
}

case "$GITHUB_EVENT_NAME" in
  issues)
    if ! jq -e --arg id "$GITHUB_ACTOR_ID" '
         .action == "opened" and .repository.full_name == "hibernate/.github" and
         .issue.user.type == "User" and .sender.type == "User" and
         (.issue.user.id | type == "number") and .issue.user.id == .sender.id and
         (.issue.user.id | tostring) == $id
       ' "$GITHUB_EVENT_PATH" >/dev/null; then
      echo "::error::Expected a publishing request opened by the original workflow actor."
      exit 1
    fi
    check_role "$GITHUB_ACTOR" "$GITHUB_ACTOR_ID"
    ;;
  schedule)
    # The central cron authorizes the initial run. A human retry needs a current role.
    if [[ "$GITHUB_RUN_ATTEMPT" == 1 ]]; then exit 0; fi
    ;;
  *)
    echo "::error::Unsupported publishing trigger."
    exit 1
    ;;
esac

if [[ "$GITHUB_RUN_ATTEMPT" != 1 ]]; then
  # The run-attempt record supplies the retrying actor's numeric ID.
  retry=$(GH_TOKEN="$RUN_METADATA_TOKEN" gh api "repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/attempts/$GITHUB_RUN_ATTEMPT")
  retry_id=$(jq -er --arg login "$TRIGGERING_ACTOR" '
      .triggering_actor | select(.type == "User" and .login == $login) | .id | numbers
    ' <<< "$retry")
  check_role "$TRIGGERING_ACTOR" "$retry_id"
fi
