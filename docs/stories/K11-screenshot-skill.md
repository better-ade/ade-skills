# K11: a screenshot skill, on by default

Status: Approved (owner, 2026-11-29: "and the screenshot skill on by default"). Risk: medium (it can send a picture
to the owner and capture the whole screen). Depends on P1 and ade-cli A20 (`ade shot`).
Verification command: `bash tests/run.sh`.

## Today
`ade shot` (ade-cli A20) takes a page, the screen or an agent's tab as a PNG with a `.txt` beside it, but no skill
tells an agent when to use it, so agents rarely attach proof. A skill in the `ade` plugin is on in every hub already
(`ade claude` enables `ade@ade-skills`), so no ade-cli change is needed for "on by default".

## Acceptance criteria (`tests/ade.sh`, no model calls)
| AC | Criterion |
|---|---|
| 1 | `plugins/ade/skills/shot/SKILL.md` exists with front matter `name: shot` and a description that says screenshot; it names `ade shot url`, `ade shot screen` and `ade shot agent` |
| 2 | Its `## Ask first` names the whole screen (`screen`) and sending on Telegram (`--tg`); it passes `--yes-screen` only after the user's yes (A20: the permission prompt is that approval) |
| 3 | The `ade` README's permission block asks for `Bash(ade shot*)` and allows no `ade shot` rule |
| 4 | The `ade` plugin's version and `VERSION`/`CHANGELOG.md` record the release |
