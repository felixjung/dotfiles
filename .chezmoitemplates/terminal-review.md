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

Give the user the gated review command so they can open it when ready. Target a
Rex pane only when its session and pane are verified. Outside Rex, use the
standalone TUI in an interactive terminal and return its decision to the agent
session. Leave completion pending until the user explicitly approves the
current version. Dismissal leaves it pending. After revisions, rerun the
relevant checks and hand off the new version for approval.
