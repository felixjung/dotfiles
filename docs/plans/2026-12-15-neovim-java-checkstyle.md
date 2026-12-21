# Neovim Java Checkstyle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show Checkstyle findings for saved Java files in Neovim without building the project or maintaining a custom Gradle adapter.

**Architecture:** Add one Java save hook to the existing LazyVim `nvim-lint` configuration. When a checkout provides `config/checkstyle/checkstyle.xml`, give that file to the built-in Checkstyle linter. Keep Spotless formatting and compiler checks in Gradle; leave JDTLS alone.

**Tech Stack:** chezmoi, LazyVim, nvim-lint's built-in Checkstyle/SARIF support, Checkstyle CLI, Gradle for manual formatting and CI.

**Spec:** In-chat direction: prefer the installed plugins' built-in behavior, do not name a team or repo in dotfiles, and do not break ordinary editing in projects that haven't adopted the setup. This plan proposes treating the conventional config file as the signal instead of executing Gradle to detect tasks.

## Global Constraints

- No Gradle calls from Neovim, trust prompts, project IDs, custom diagnostic parser, new runtime module, or separate formatter. Leave other languages, JDTLS, and saved files alone.
- The CLI should match the project version (currently **14.4.0**, from Profile Regulation's `gradle/libs.versions.toml`). Provision it explicitly, not from an unpinned install on editor startup. If teams pin different versions later, version selection is outside this pass.
- Editor diagnostics are per-file feedback, not a replacement for `./gradlew checkstyleMain`: Gradle still controls source sets and build-side exclusions. Initially lint only files under `src/main/java` relative to the discovered config root; do not copy this project's package exclusions into dotfiles.
- Manual workflows remain `./gradlew spotlessApply` for exact formatting and `./gradlew compileJava` / `compileTestJava` for compiler checks. Neither is invoked by this integration.
- Do not edit the live config directly. Apply only the reviewed chezmoi targets. Preserve unrelated source and target edits, existing staging, and the untouched Java project.

## Review Focus

- A saved Java file with no matching config, or with no CLI on `PATH`, saves normally and gets no Checkstyle diagnostics. Never fall back to Google style.
- The same Neovim session can edit two checkouts with different rules without one checkout's config carrying over to the other.
- A test or generated source outside `src/main/java` is not linted. Gradle may still exclude individual files within that directory that the editor checks.
- Saving a real violation produces a Checkstyle diagnostic at its reported line; fixing and saving clears it. No task execution or parsing of Gradle output is involved.
- Saved files in directories with spaces resolve correctly; a Java file outside a checkout cannot pick up a sibling or enclosing checkout's config.

---

### Task 1: Remove the unapplied prototype

**Files (in the chezmoi source):** `dot_config/nvim/lua/plugins/java.lua`, `dot_config/nvim/lua/config/java_gradle.lua`, `dot_config/nvim/gradle/neovim-java.init.gradle`.

- [ ] Compare the current source and target paths. The prototype was written only to source; confirm that is still true and that no manual changes overlap it. If they do, stop and ask how to preserve them.
- [ ] Remove the prototype's two new files and revert only its setup hook and comment in `java.lua`. Keep the prior JDTLS formatting setting and Java 21/25 runtime configuration. Verify that there is no remaining prototype diff relative to its baseline and no unrelated edit is removed.

### Task 2: Use the built-in linter on Java saves

**File:** `dot_config/nvim/lua/plugins/lsp.lua`, existing `mfussenegger/nvim-lint` spec. No project repo changes.

**Interfaces:** `checkstyle` on the Neovim process's `PATH`; `require('lint').try_lint('checkstyle', opts)`; Neovim's `Checkstyle` diagnostics. The installed plugin's built-in linter invokes `checkstyle -f sarif -c <config> <file>` and supplies the parser. Its default config is `/google_checks.xml`, so the hook must supply the actual config or skip the run.

- [ ] In a temporary fixture, verify `checkstyle --version` reports `14.4.0` and `checkstyle -f sarif -c <fixture-config> <fixture.java>` produces SARIF with a known violation. If the matching CLI cannot be provisioned without additional tooling or a version mismatch, stop and report the gap rather than writing a launcher.
- [ ] Write a temporary headless test exercising a Java save with a known violation and a second save after correcting it. Before editing the config, verify that the first save gets no Checkstyle diagnostic. Add scratch cases for a missing CLI/config, a test source, and two checkouts with different rules (one path containing spaces).
- [ ] Register a Java-only `BufWritePost` handler without changing the existing global nvim-lint triggers. Search the saved buffer's ancestor directories inside its nearest Git checkout (support `.git` files used by worktrees) for the conventional config. Do nothing if there is no executable or eligible config/source path. Call `try_lint` in the saved buffer's context, with the config's project root as `cwd`. Use its per-run `wrap_linter` option to set the `-c` argument on the linter copy; retain the built-in command, SARIF parser, and filename handling. Do not mutate the built-in definition or add Java to the global `InsertLeave` lint path.
- [ ] Run the headless test. Expect a diagnostic only when the saved file violates its own checkout's rules, and no diagnostic after a fix. Compare one finding with `./gradlew checkstyleMain` in a temporary project copy; explain any build-side exclusions rather than modifying them. Run StyLua and a Neovim load check on the touched config. Record the existing Selene config issue if it still prevents linting.
- [ ] Confirm the diff contains only the intended integration and prototype cleanup. Open a gated exact-diff review in Rex. After approval, apply only the touched managed target(s) with chezmoi, restart Neovim, and confirm the workflow on a Java save. Do not commit or push unless requested.
