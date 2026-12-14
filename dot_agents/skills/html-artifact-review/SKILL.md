---
name: html-artifact-review
description: Open a finished HTML artifact for human review in terminal-browser, including Effective HTML reports, plans, prototypes and diagrams. Use when handing off an HTML deliverable or when the user asks to review an existing HTML artifact.
---

# Review an HTML artifact

1. Pick the entry page on the browser host. Open a self-contained HTML file by
   absolute path. For a page that needs HTTP, reuse its preview URL or serve the
   artifact's output directory on loopback. For example, run
   `python3 -u -m http.server 0 --bind 127.0.0.1 --directory "$artifact_dir"`
   and use the port printed at startup plus the URL-encoded entry path. Keep a
   server you start available while the preview is in use.
2. Read the `terminal-browser` skill for host-specific setup and permissions.
   In Rex, use the `rex` skill to verify the originating session and pane.
   For a background agent, confirm the pane contains the current conversation
   before launching. Set the verified IDs for this command:

   ```sh
   env REX_SESSION="$session_id" REX_BLOCK="$block_id" \
     REX_BIN_DIR="$(dirname "$rex_bin")" \
     terminal-browser open "$preview" --split right --no-merge
   ```

   Here `rex_bin` is the absolute path to the working Rex CLI and `preview`
   is the HTML path or URL. Outside Rex, use the installed terminal-browser
   adapter's right split when you can identify the originating pane. If the
   target is unverified, the launcher is unavailable, or the browser host
   cannot reach the artifact, provide the accessible path or URL in chat and
   say why the preview could not be opened.
3. Use `terminal-browser ls --all --json` to identify the new browser and tab.
   Match the browser's pane to the preview split. When the browser reports a
   parent TTY, check that it belongs to the originating agent pane.
   Check the rendered artifact with a targeted title or selector. Keep the
   browser and tab IDs so a revision can reload the same preview:

   ```sh
   terminal-browser action --browser "$browser_key" --tab "$tab_id" -- reload
   ```

   If a revision changes the entry path, navigate that same tab to the new
   path or URL. Clear the agent-control indicator with `terminal-browser action
   done` after the last browser action. Leave the preview open for the user.
   When cleaning up, close only the preview pane and stop only the server you
   own.
4. Tell the user what is ready to review. In the preview, **Ctrl+G** starts
   terminal-browser's element picker and puts context from the selected element
   into the agent prompt. The user can add their feedback there or reply in
   the conversation. If the element picker cannot target the originating pane,
   ask for feedback in that conversation. When the task requires sign-off,
   wait for explicit approval of the previewed version. Closing the preview
   leaves approval pending.
