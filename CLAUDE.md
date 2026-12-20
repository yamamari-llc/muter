<!-- code-folder-rules:start -->
## Claude workspace rules

This repo's home checkout lives directly in the shared **Code folder**, next to a `_claude/` folder where all Claude work happens. Paths here are relative to the Code folder. From the home checkout the Code folder is `..`; from a worktree in `_claude/` it is `../..`.

- **Do all work in `_claude/`.** Treat the home checkout (`Yamamari-muter/`) as read-only. The one exception is landing: if this repo's rules say to merge finished work into `master` and push, do that merge in the home checkout, which stays on `master`.
- **Never create a worktree inside `Yamamari-muter/`.** Put worktrees under `_claude/`. From the Code folder: `git -C Yamamari-muter worktree add -b <branch> ../_claude/Yamamari-muter-<task>` (the path after `-C Yamamari-muter` is relative to `Yamamari-muter/`).
- **Never change the active branch of `Yamamari-muter/`.** The one exception: if it is not on `master`, switch it back to `master`.
- `git pull` and `git fetch` in `Yamamari-muter/` are fine.

### CRITICAL: before you finish

Before calling any task done, pull the latest into the home checkout. From the Code folder:

```bash
git -C Yamamari-muter checkout master   # only if it isn't already on master
git -C Yamamari-muter pull
```

Do not skip this. If the pull fails, tell the user why.
<!-- code-folder-rules:end -->
