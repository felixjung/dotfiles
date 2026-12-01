# Spring Boot Tooling Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Prepare host Neovim and Pi for learning and developing Java 21 Gradle services.

**Architecture:** Mise owns Temurin JDK 21 and a separate JDK 25 for JDTLS. LazyVim owns Java language/debug tooling. The existing pi-nvim bridge shares editor context with host Pi; a prompt supplies the teaching workflow.

**Tech Stack:** chezmoi, mise, Fish/Zsh, LazyVim, JDTLS, carderne/pi-nvim, Pi prompt templates.

**Spec:** Approved Inbox design msg_01M847MJJ660KVZHXFDFMNVF9Z, thread msg_01M846YQ7M9QA49A5SH3FDKF69.

## Global Constraints

- Preserve manual edits and project runtime pins; no commits or service repository changes.
- Host Neovim and host Pi only; no sandbox transport.
- Java 21 for services; separate Java 25 language-server runtime resolved through mise.
- Keep Java automatic formatting disabled pending a team formatter decision.
- Save an exact guided patch review in Inbox and await approval.

## Review Focus

- A repository pinned to Java 21 must still launch JDTLS on Java 25.
- Noninteractive Fish/Zsh must expose the selected JAVA_HOME.
- Different worktrees with the same basename must not share JDTLS state.
- Pi context must go to the explicitly selected project session.
- Missing runtimes or bridge sessions must produce actionable failures.

## Task 1: Java runtime and editor support

- [x] Extend `.chezmoidata/mise.yaml` and `dot_config/mise/config.toml.tmpl` for two pinned Java installations, primary 21.
- [x] Update Fish/Zsh noninteractive environment handling for JAVA_HOME.
- [x] Enable the Java extra in `dot_config/nvim/lua/config/lazy.lua`; add `lua/plugins/java.lua` to separate JDTLS and project runtimes and isolate workspace caches by full root.
- [x] Render templates and validate shell/Lua configuration; verify runtime switching and Java editor behavior in a disposable Gradle project.

## Task 2: Pi bridge and explanation command

- [x] Add the bridge to managed Pi packages and `lua/plugins/pi.lua`; disable upstream mappings and assign available explicit keys.
- [x] Add `dot_pi/private_agent/prompts/spring-explain.md` with source-grounded explanations, Go comparisons and no unsolicited edits.
- [x] Verify real Pi extension loading and editor context transport, including explicit session selection.

## Task 3: Verification and handoff

- [x] Check rendered deployment targets for manual differences before scoped apply.
- [x] Record actual runtime/integration checks and any limitations in the setup notes.
- [ ] Prepare this task's exact patch including new files, submit a guided review in the existing Inbox thread, and mirror its handoff in the session.

## Execution notes

- Implement in the chezmoi source checkout: the approved task modifies its managed source; do not switch the user's branch or stage/commit changes. Use disposable directories for integration probes.
- Configuration changes receive rendering, syntax and runtime checks rather than implementation-mirroring tests.

Verification passed: templates, shell/Lua, eight startup and four cd-transition checks, Gradle21 build, JDTLS25 navigation/completion, and Pi bridge delivery.
Review correction: native mise activation refreshes PATH and JAVA_HOME on cd.
Human patch approval remains pending.
