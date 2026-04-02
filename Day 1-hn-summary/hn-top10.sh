#!/bin/bash
set -euo pipefail

# Fetch top N Hacker News articles and output as a JSON array
# Usage: hn-top10.sh [COUNT]
# Environment: API_BASE override for testing (e.g. API_BASE=https://invalid.example.com)

BASE_URL="${API_BASE:-https://hacker-news.firebaseio.com/v0}"
TOP_N="${1:-10}"
MAX_RETRIES=3

fetch_with_retry() {
    local url="$1"
    local attempt=1
    local response
    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        if response=$(curl -sf --max-time 10 "$url" 2>/dev/null); then
            echo "$response"
            return 0
        fi
        echo "警告: 取得失敗 (試行 ${attempt}/${MAX_RETRIES}): $url" >&2
        attempt=$((attempt + 1))
        [ "$attempt" -le "$MAX_RETRIES" ] && sleep 2
    done
    echo "Error: Hacker News API に接続できません。ネットワーク接続を確認してください。" >&2
    return 1
}

# Step 1: Fetch top story IDs
mapfile -t IDS < <(fetch_with_retry "${BASE_URL}/topstories.json" | jq -r ".[0:${TOP_N}][]")

# bash does not propagate process-substitution exit codes; guard explicitly
if [ "${#IDS[@]}" -eq 0 ]; then
    echo "Error: 記事IDの取得に失敗しました。ネットワーク接続を確認してください。" >&2
    exit 1
fi

total="${#IDS[@]}"
results=()

for id in "${IDS[@]}"; do
    i=$(( ${#results[@]} + 1 ))
    echo "記事 ${i}/${total} を取得中..." >&2

    article=$(fetch_with_retry "${BASE_URL}/item/${id}.json")
    result=$(echo "$article" | jq '{
        id: .id,
        title: .title,
        url: (.url // ("https://news.ycombinator.com/item?id=" + (.id | tostring))),
        score: (.score // 0),
        comments: (.descendants // 0),
        by: .by
    }')
    results+=("$result")
    sleep 0.5
done

printf '%s\n' "${results[@]}" | jq -s '.'
