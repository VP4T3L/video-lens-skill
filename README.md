# video-lens

A [Claude Code](https://claude.ai/code) skill that turns any YouTube URL into a polished HTML report — executive summary, timestamped outline, key points with analysis, inline flashcards, and an embedded player.

Paste a YouTube link and say "summarize this video." The report opens in your browser within seconds.

> Based on [kar2phi/video-lens](https://github.com/kar2phi/video-lens) (MIT).

---

## Install

```bash
git clone https://github.com/VinayakHyde/video-lens-skill.git
cd video-lens-skill
./install.sh
```

Restart Claude Code. Done.

### Prerequisites

- [Claude Code](https://docs.claude.com/claude-code)
- Python 3
- **yt-dlp** (optional — enables chapters, description, comments):
  ```
  brew install yt-dlp   # macOS
  pip3 install yt-dlp    # any platform
  ```

### Options

```bash
./install.sh --target ~/.agents   # install to a different agent dir
./install.sh --no-deps            # skip pip install
./install.sh --uninstall          # remove installed copy
```

---

## Usage

In Claude Code, send any of:

```
https://youtu.be/dQw4w9WgXcQ
https://www.youtube.com/watch?v=VIDEO_ID summarize this
VIDEO_ID in Spanish
```

The report saves to `~/Downloads/` and opens at `http://localhost:9000/`.

---

## What's in the report

- 2-4 sentence TL;DR in the video's own language
- Key points with analytical paragraphs and inline flashcards
- Timestamped outline (uses the creator's chapters when available)
- Top YouTube comments integrated into analysis
- Flashcard deck (Basic + Cloze) ready to copy into Anki
- Embedded YouTube player synced with outline

---

## How it works

```
SKILL.md              # instructions Claude reads
template.html         # the HTML report shell
scripts/
  fetch_transcript.py # YouTube transcript + HTML metadata
  fetch_metadata.py   # yt-dlp: chapters, description
  fetch_comments.py   # top YouTube comments
  render_report.py    # fills {{KEY}} placeholders in the template
  serve_report.sh     # starts localhost:9000 and opens browser
install.sh            # copies the above into ~/.claude/skills/video-lens
```

---

## Uninstall

```bash
./install.sh --uninstall
```

---

## Credits

Original skill by [kar2phi](https://github.com/kar2phi/video-lens) — MIT licensed.
