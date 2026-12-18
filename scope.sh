set -u
tree=$(git rev-parse 'HEAD^{tree}')
echo "event=$EVENT sha=$GITHUB_SHA tree=$tree" >&2
echo "tree=$tree"
echo "scope=full"
passed=""
if [ "$EVENT" = push ] && head=$(git rev-parse -q --verify 'HEAD^2'); then
  runs=$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/ci.yml/runs?head_sha=$head&event=pull_request&status=completed") || runs='{"workflow_runs":[]}'
  echo "$runs" | jq -r '.workflow_runs[] | "pr run \(.id) #\(.run_number) \(.conclusion)"' >&2
  run=$(echo "$runs" | jq -r '[.workflow_runs[] | select(.conclusion != "skipped")] | max_by(.run_number) | select(.conclusion == "success") | .id')
  if [ -n "$run" ]; then
    jobs=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run/jobs") || jobs='{"jobs":[]}'
    echo "$jobs" | jq -r '.jobs[] | .name as $j | .steps[] | "  \($j) / \(.name): \(.conclusion)"' >&2
    want="Run bin/ci on $tree (full)"
    echo "$jobs" | jq -e --arg want "$want" '[.jobs[] | select(.name == "ci") | .steps[] | select(.name == $want and .conclusion == "success")] | length > 0' >/dev/null \
      && passed="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$run"
  fi
fi
echo "already passed in: ${passed:-none}" >&2
echo "passed=$passed"
