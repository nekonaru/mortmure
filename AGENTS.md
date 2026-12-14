# Project

| Variable | Value |
|----------|-------|
| `PROJECT_NAME` | Mortmure |
| `REPO` | nekonaru/mortmure |
| `AUTHOR_NAME` | Nicolas Dwi Dharma |
| `AUTHOR_GITHUB` | nekonaru |
| `PROJECT_KIND` | app |
| `STACK` | Flutter (Dart) |
| `PLATFORMS` | Android, iOS |
| `MIN_OS` | Android 7.0 (API 24) |
| `DEFAULT_BRANCH` | main |
| `LICENSE` | None |
| `UI_LANGUAGES` | English |
| `VERIFICATION` | local-and-ci |
| `PIPELINE` | direct |

`PIPELINE` is `direct` because the owner asked for incremental direct pushes in this session. Every push is gated by `flutter analyze` and `flutter test` locally, and CI re-checks it on GitHub.
