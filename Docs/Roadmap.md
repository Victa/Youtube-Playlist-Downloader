# Phased Roadmap

## Milestone 1 (current)
- Define architecture, boundaries, and project structure.
- Add app shell, domain contracts, yt-dlp/process wrapper foundation.
- Add baseline tests, lint/format config, pre-commit script, CI skeleton.

## Milestone 2
- Harden yt-dlp command for metadata completeness:
  - artist, title, track number, playlist-as-album, artwork embedding.
- Improve parser for structured track lifecycle events.
- Add resilient retries/backoff and clearer failure categorization.
- Expand unit tests for parser and command generation.

## Milestone 3
- Add richer UI console with level filtering, timestamps, auto-scroll, and retry markers.
- Add progress bar + current item details.
- Add cancellation UX guardrails and folder bookmark persistence.
- Add integration tests with fake process runner.

## Milestone 4
- Add signing/notarization-ready release scripts.
- Add archive/export workflow and hardened CI checks.
- Add performance pass (startup + stream rendering).
