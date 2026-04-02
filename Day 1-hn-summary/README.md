# Day 1 — Hacker News Daily Summary

A pair of shell scripts that fetch the top articles from Hacker News and generate a Japanese-language summary using Claude Code.

## What it does

```
./hn-summary.sh
# → Outputs a Japanese Markdown summary of today's top 10 Hacker News articles
```

## Scripts

| Script | Description |
|---|---|
| `hn-top10.sh` | Fetches the top 10 HN article IDs and retrieves title, URL, score, and comment count for each. Outputs a JSON array. |
| `hn-summary.sh` | Runs `hn-top10.sh`, pipes the JSON to Claude, and produces a Japanese Markdown summary. |

## Prerequisites

- `curl` — for HTTP requests
- `jq` — for JSON processing (`brew install jq` / `sudo apt install jq`)
- `claude` — Claude Code CLI, authenticated and available in `$PATH`

## Usage

```bash
# Fetch raw article data (JSON)
./hn-top10.sh

# Generate full Japanese Markdown summary
./hn-summary.sh

# Save summary to a file
./hn-summary.sh > summary.md
```

## How it works

### Data flow

```
HN API /topstories.json  →  list of IDs
        ↓
HN API /item/<id>.json   →  article details (×10)
        ↓
hn-top10.sh              →  JSON array
        ↓
claude -p "..."           →  Japanese Markdown summary
```

### API used

Base URL: `https://hacker-news.firebaseio.com/v0/`

| Endpoint | Returns |
|---|---|
| `GET /topstories.json` | Array of top story IDs (up to 500) |
| `GET /item/<id>.json` | Article object: `title`, `url`, `score`, `descendants`, `by`, `time` |

No authentication required. A `sleep 0.5` is added between article requests to avoid hammering the API.

## Example output

```markdown
# Hacker News サマリー (2025-04-02)

## 今日のトレンド
今日はAI・LLM関連の話題が多く、特にオープンソースモデルの進化が目立つ。
セキュリティ分野では新たな脆弱性が複数報告されており、注目が集まっている。
WebAssemblyやRustを活用したパフォーマンス改善の事例も多数見られる。

## 記事一覧
1. **[Some AI Paper](https://example.com)** (320 points, 142 comments)
   大規模言語モデルの推論効率を大幅に改善する新手法を提案した論文。
...
```

## Prompt comparison (Exercise 3-2b)

| Prompt | Style | Best for |
|---|---|---|
| `"要約して"` | Simple | Quick glance |
| `"技術トレンドの観点で..."` | Structured | Daily digest |
| `"あなたはCTOです..."` | Persona | Executive briefing |

Specifying structure and perspective consistently produces higher-quality output.

## Notes

- API rate limit: no official limit, but avoid rapid consecutive requests.
- `set -euo pipefail` is used in both scripts to fail fast on errors.
- Progress messages are printed to `stderr` so they don't pollute piped output.
