# CLAUDE.md — Day 1: Hacker News Summary

## Project overview
Shell scripts to fetch Hacker News top articles and generate a Japanese Markdown summary via Claude Code.

## Commands

```bash
# Run scripts
./hn-top10.sh              # Fetch top 10 articles as JSON
./hn-top10.sh 5            # Fetch top 5 articles
./hn-summary.sh            # Full Japanese Markdown summary
./hn-summary.sh --help     # Show all options
./hn-summary.sh > summary.md

# Run tests
./test.sh

# Lint scripts
shellcheck hn-top10.sh hn-summary.sh test.sh
```

## hn-summary.sh options

| Option | Default | Description |
|---|---|---|
| `--count N` | 10 | Number of articles to fetch |
| `--format md\|html\|json` | md | Output format |
| `--min-comments N` | 0 | Filter by minimum comment count |
| `--categorize` | off | Group articles by category (AI/Web/Security/OSS/Other) |

## Rules & constraints
- **HN API rate limit**: Use `sleep 0.5` between article fetches — no official limit but be polite.
- **Output format**: Markdown by default, Japanese-language summaries.
- **Error handling**: `fetch_with_retry` retries 3 times with 2s delay; explicit empty-array check after `mapfile` because bash does not propagate process-substitution exit codes.
- **stderr for progress**: All progress/warning messages use `>&2` to avoid corrupting piped JSON output.
- **Testing**: `API_BASE=https://invalid.example.com ./hn-top10.sh` triggers error path for testing.

## API reference
- Base URL: `https://hacker-news.firebaseio.com/v0/`
- Top IDs: `GET /topstories.json`
- Article detail: `GET /item/<id>.json`
- No authentication required.

## Key article fields
| Field | Description |
|---|---|
| `title` | Article title |
| `url` | Link (null for Ask HN — script falls back to HN item URL) |
| `score` | Upvote points |
| `descendants` | Total comment count |
| `by` | Submitter username |

## Dependencies
- `curl` — HTTP requests
- `jq` — JSON processing (`sudo apt install jq`)
- `shellcheck` — Static analysis (`sudo apt install shellcheck`)
- `claude` — Claude Code CLI (must be authenticated)
