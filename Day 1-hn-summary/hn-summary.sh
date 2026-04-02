#!/bin/bash
set -euo pipefail

# Generate a Japanese summary of top Hacker News articles
# Usage: hn-summary.sh [OPTIONS]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATE=$(date '+%Y-%m-%d')

COUNT=10
FORMAT="md"
MIN_COMMENTS=0
CATEGORIZE=false

usage() {
    cat <<EOF
Usage: hn-summary.sh [OPTIONS]

  --help              使い方を表示
  --count N           取得件数（デフォルト: 10）
  --format FORMAT     出力形式 (md|html|json)
  --min-comments N    最小コメント数でフィルタ
  --categorize        カテゴリ別に記事を分類 (AI/Web/セキュリティ/OSS/その他)
EOF
    exit 0
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --help)         usage ;;
        --count)        COUNT="$2"; shift 2 ;;
        --format)       FORMAT="$2"; shift 2 ;;
        --min-comments) MIN_COMMENTS="$2"; shift 2 ;;
        --categorize)   CATEGORIZE=true; shift ;;
        *) echo "Unknown option: $1" >&2; usage ;;
    esac
done

echo "記事を取得中..." >&2
ARTICLES=$("${SCRIPT_DIR}/hn-top10.sh" "$COUNT")

# Apply --min-comments filter
if [ "$MIN_COMMENTS" -gt 0 ]; then
    ARTICLES=$(echo "$ARTICLES" | jq "[.[] | select(.comments >= ${MIN_COMMENTS})]")
fi

# JSON format: output filtered data directly without AI
if [ "$FORMAT" = "json" ]; then
    echo "$ARTICLES"
    exit 0
fi

# Build Claude prompt
if [ "$FORMAT" = "html" ] && [ "$CATEGORIZE" = true ]; then
    PROMPT="以下のHacker Newsトップ記事のJSONを分析し、HTML形式で日本語サマリーを作成してください。\
<h1>Hacker News サマリー (${DATE})</h1>から始め、\
<h2>今日のトレンド</h2>（3行）と<h2>カテゴリ別記事</h2>を含めてください。\
カテゴリは<h3>AI/機械学習</h3><h3>Web開発</h3><h3>セキュリティ</h3><h3>ツール/OSS</h3><h3>その他</h3>に分類してください。\
各記事は<li><a href='URL'>タイトル</a> (スコア points) — 1行日本語説明</li>の形式で出力してください。\
記事データ:"

elif [ "$FORMAT" = "html" ]; then
    PROMPT="以下のHacker Newsトップ記事のJSONを分析し、HTML形式で日本語サマリーを作成してください。\
<h1>Hacker News サマリー (${DATE})</h1>から始め、\
<h2>今日のトレンド</h2>（3行）と<h2>記事一覧</h2>を含めてください。\
各記事は<li><a href='URL'>タイトル</a> (スコア points, コメント数 comments) — 1行日本語説明</li>の形式で出力してください。\
記事データ:"

elif [ "$CATEGORIZE" = true ]; then
    PROMPT="あなたはテックニュースのキュレーターです。以下のHacker Newsトップ記事のJSONを分析し、Markdown形式で日本語サマリーを作成してください。

出力フォーマット：
# Hacker News サマリー (${DATE})

## 今日のトレンド
（技術トレンドを3行で要約）

## カテゴリ別記事

### AI / 機械学習
- **[タイトル](URL)** (スコア points) — 1行日本語サマリー

### Web 開発
（同様）

### セキュリティ
（同様）

### ツール / OSS
（同様）

### その他
（上記に分類できない記事）

記事データ:"

else
    PROMPT="あなたはテックニュースのキュレーターです。以下のHacker Newsトップ記事のJSONを分析し、Markdown形式で日本語サマリーを作成してください。

出力フォーマット：
# Hacker News サマリー (${DATE})

## 今日のトレンド
（技術トレンドを3行で要約）

## 記事一覧
各記事を以下の形式で出力：
1. **[タイトル](URL)** (スコア points, コメント数 comments)
   1行の日本語サマリー

記事データ:"
fi

echo "$ARTICLES" | claude -p "$PROMPT"
