## Terminal reviews

Use the upstream `plannotator-tui` skill for launch and feedback mechanics.
When a plan is ready or the checks for code, test, script or runtime configuration
changes are complete, run the launcher yourself before posting the handoff.
Open the gated review without waiting for a separate request. If the launch
fails, diagnose the failure and report any remaining blocker in the current
session. Pasting a command for the user does not count as opening a review.

- Plans and Markdown documents use the document viewer (`plannotator-tui rex open <file> --gate` in Rex).
- Code changes use the native Git diff viewer (`plannotator-tui rex review --gate` in Rex).
  Check that its scope contains the exact task diff, including new files.
  If the live Git scope contains unrelated changes or omits new files, stage
  only the task patch in a separate checkout and launch
  `plannotator-tui review --staged --gate <checkout>` in an interactive pane.
  Preserve the user's Git index and manual edits. Keep patches out of the
  Markdown viewer.
- HTML artifacts use the `html-artifact-review` skill to open the rendered
  preview in terminal-browser, regardless of which skill produced the artifact.

In Rex, open the review in a split beside the verified agent pane in the
intended session. Pass the verified `--session` and `--block` with
`--placement split` to the Rex launcher. When launching a scoped review
separately, set an explicit delivery target if supported and verified. Outside
Rex, launch the TUI in an interactive terminal and return its decision to the
agent session.

Identify the reviewed version and summarize the checks in the current agent
session. Leave completion pending until the user explicitly approves the
current version. Dismissal leaves it pending.

After revisions, rerun the relevant checks and identify the new version for
approval. If the Git diff review is still open, keep the same repository and
review scope. For a staged review in a separate checkout, update its index in
place. Tell the user to press `r` in the existing review pane to read the
updated diff. Launch another review when the previous review has closed or the
target or scope changes. A gated Markdown review ends when feedback is sent,
so open the revised document for a new approval round.
