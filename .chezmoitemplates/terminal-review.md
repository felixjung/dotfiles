## Terminal reviews

Ask questions and post handoffs in the current agent session. Rex shows when a
session is waiting for a reply. Use the upstream `plannotator-tui` skill for
Markdown and code reviews. When handing off an HTML artifact, use the
`html-artifact-review` skill to open the rendered preview in terminal-browser.
This applies regardless of which skill produced the artifact.

After changing code, tests, scripts or runtime configuration, finish relevant
checks and hand off the exact task diff, including new files. When the live Git
scope includes unrelated changes, put the task-only patch in a Markdown review.
Preserve existing staging and manual edits. Identify the reviewed version and
summarize the checks when handing it off.

Open the gated Plannotator TUI review for the user. In Rex, open the review in a
split beside the verified agent pane in the intended session. Use the host
launcher when it can open the exact review scope and route feedback to the
current agent. When launching a scoped review separately, set an explicit
delivery target if supported and verified. Outside Rex, launch the TUI in an
interactive terminal and return its decision to the agent session. Leave
completion pending until the user explicitly approves the current version.
Dismissal leaves it pending.

After revisions, rerun the relevant checks and identify the new version for
approval. If the Git diff review is still open, keep the same repository and
review scope. For a staged review in a separate checkout, update its index in
place. Tell the user to press `r` in the existing review pane to read the
updated diff. Launch another review when the previous review has closed or the
target or scope changes. A gated Markdown review ends when feedback is sent,
so open the revised document for a new approval round.
