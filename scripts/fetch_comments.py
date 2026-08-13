#!/usr/bin/env python3
"""Fetch top YouTube comments via yt-dlp.

Usage: python3 fetch_comments.py VIDEO_ID [MAX_COMMENTS]

Extracts the top-voted comments (default 20). Outputs prefixed lines:
    YTDLP_COMMENTS: [{"author": "...", "text": "...", "likes": N}, ...]
    YTDLP_COMMENTS_ERROR: <msg>   (on failure — non-fatal)
"""
import json
import shutil
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def _ytdlp_cmd():
    if shutil.which("yt-dlp"):
        return ["yt-dlp"]
    return [sys.executable, "-m", "yt_dlp"]


def main():
    video_id = sys.argv[1] if len(sys.argv) > 1 else ""
    max_comments = int(sys.argv[2]) if len(sys.argv) > 2 else 20

    if not video_id:
        print("YTDLP_COMMENTS_ERROR: no video ID provided")
        return

    url = f"https://www.youtube.com/watch?v={video_id}"

    try:
        result = subprocess.run(
            [
                *_ytdlp_cmd(), "--skip-download", "--quiet", "--no-warnings",
                "--no-check-formats", "--write-comments",
                "--extractor-args",
                f"youtube:comment_sort=top;max_comments={max_comments},all,all,0",
                "--dump-json", url,
            ],
            capture_output=True, text=True, timeout=90,
        )
    except FileNotFoundError:
        print("YTDLP_COMMENTS_ERROR: yt-dlp not installed")
        return
    except subprocess.TimeoutExpired:
        print("YTDLP_COMMENTS_ERROR: yt-dlp timed out after 90s")
        return

    raw = result.stdout.strip()
    if not raw:
        stderr_hint = result.stderr.strip()[:200]
        print(f"YTDLP_COMMENTS_ERROR: no output — {stderr_hint}")
        return

    try:
        data = json.loads(raw)
    except json.JSONDecodeError as e:
        print(f"YTDLP_COMMENTS_ERROR: JSON parse error — {e}")
        return

    raw_comments = data.get("comments") or []
    if not raw_comments:
        print("YTDLP_COMMENTS: []")
        return

    # Sort by like count descending, take top N
    raw_comments.sort(key=lambda c: c.get("like_count", 0), reverse=True)
    comments = []
    for c in raw_comments[:max_comments]:
        text = (c.get("text") or "").strip()
        if not text:
            continue
        comments.append({
            "author": c.get("author", ""),
            "text": text[:500],
            "likes": c.get("like_count", 0),
        })

    print(f"YTDLP_COMMENTS: {json.dumps(comments)}")


if __name__ == "__main__":
    main()
