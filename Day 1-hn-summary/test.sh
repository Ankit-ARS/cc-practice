#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PASS=0
FAIL=0

pass() { echo "PASS: $1"; PASS=$((PASS + 1)); }
fail() { echo "FAIL: $1"; FAIL=$((FAIL + 1)); }

# ---------------------------------------------------------------------------
echo "=== hn-top10.sh テスト ==="

# Test 1: Output is not empty
output=$("${SCRIPT_DIR}/hn-top10.sh" 2>/dev/null)
if [ -z "$output" ]; then
    fail "出力が空です"
else
    pass "出力が空でない"
fi

# Test 2: Valid JSON
if echo "$output" | jq . > /dev/null 2>&1; then
    pass "有効な JSON"
else
    fail "有効な JSON ではありません"
fi

# Test 3: Returns 10 items
count=$(echo "$output" | jq 'length')
if [ "$count" -eq 10 ]; then
    pass "10件のデータ"
else
    fail "${count}件（期待: 10件）"
fi

# Test 4: All items have required fields
missing=$(echo "$output" | jq '[.[] | select(.title == null or .url == null or .score == null)] | length')
if [ "$missing" -eq 0 ]; then
    pass "全記事に必須フィールド (title, url, score) が存在する"
else
    fail "${missing}件の記事に必須フィールドが欠損"
fi

# Test 5: --count argument returns correct number
output5=$("${SCRIPT_DIR}/hn-top10.sh" 5 2>/dev/null)
count5=$(echo "$output5" | jq 'length')
if [ "$count5" -eq 5 ]; then
    pass "引数 5 で5件返る"
else
    fail "引数 5 で${count5}件返った（期待: 5件）"
fi

# ---------------------------------------------------------------------------
echo ""
echo "=== エラーケーステスト ==="

# Test 6: Invalid API base exits with non-zero code
set +e
error_output=$(API_BASE="https://invalid.example.com" "${SCRIPT_DIR}/hn-top10.sh" 2>&1)
exit_code=$?
set -e
if [ "$exit_code" -ne 0 ]; then
    pass "無効な URL でエラー終了する (exit code: ${exit_code})"
else
    fail "無効な URL でもエラーにならなかった"
fi

# Test 7: Error message is shown
if echo "$error_output" | grep -qiE "error|接続できません|警告"; then
    pass "エラーメッセージが表示される"
else
    fail "エラーメッセージが表示されない"
fi

# ---------------------------------------------------------------------------
echo ""
echo "=== hn-summary.sh テスト ==="

# Test 8: --help shows Usage
set +e
help_output=$("${SCRIPT_DIR}/hn-summary.sh" --help 2>&1)
set -e
if echo "$help_output" | grep -q "Usage"; then
    pass "--help が Usage を表示する"
else
    fail "--help が Usage を表示しない"
fi

# Test 9: --format json outputs valid JSON
json_output=$("${SCRIPT_DIR}/hn-summary.sh" --format json 2>/dev/null)
if echo "$json_output" | jq . > /dev/null 2>&1; then
    pass "--format json が有効な JSON を出力する"
else
    fail "--format json が有効な JSON を出力しない"
fi

# Test 10: --min-comments filter removes articles below threshold
filtered=$("${SCRIPT_DIR}/hn-summary.sh" --format json --min-comments 999999 2>/dev/null)
filtered_count=$(echo "$filtered" | jq 'length')
if [ "$filtered_count" -eq 0 ]; then
    pass "--min-comments 999999 でフィルタが機能する (0件)"
else
    fail "--min-comments 999999 で${filtered_count}件返った（期待: 0件）"
fi

# Test 11: --count limits articles returned in JSON mode
count_output=$("${SCRIPT_DIR}/hn-summary.sh" --count 3 --format json 2>/dev/null)
count_result=$(echo "$count_output" | jq 'length')
if [ "$count_result" -eq 3 ]; then
    pass "--count 3 で3件返る"
else
    fail "--count 3 で${count_result}件返った（期待: 3件）"
fi

# ---------------------------------------------------------------------------
echo ""
echo "================================"
echo "結果: ${PASS} PASS, ${FAIL} FAIL"
echo "================================"

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "=== 全テスト通過 ==="
