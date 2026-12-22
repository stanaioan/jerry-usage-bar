# JerryUsageBar

A macOS menu bar app that shows Claude Code usage limits. It used to be called Fuel,
and only the outer folder `~/Developer/Fuel` still has that name.

## Hard rule: no git, no gh

Never run `git` or `gh` commands in this project, not even read-only ones such as
`git status`, `git log` or `git diff`. The user does all git and GitHub work.

- This covers every way of running them: full paths, `xcrun git`, scripts, subagents.
- Never use the GitHub connector or its tools either.
- If a task seems to need git, stop and tell the user which command to run.
- `.claude/settings.json` also denies these commands. Do not work around or remove that.

## Hard rule: no AI attribution

Never mention an AI as author or helper anywhere: not in code, comments, documents,
release notes, commit messages or pull requests. No "Generated with" and no
"Co-Authored-By" lines.
