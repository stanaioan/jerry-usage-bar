# Fuel

## Hard rule: no git, no gh

Never run `git` or `gh` commands in this project, not even read-only ones such as
`git status`, `git log` or `git diff`. The user does all git and GitHub work.

- This covers every way of running them: full paths, `xcrun git`, scripts, subagents.
- Never use the GitHub connector or its tools either.
- If a task seems to need git, stop and tell the user which command to run.
- `.claude/settings.json` also denies these commands. Do not work around or remove that.
