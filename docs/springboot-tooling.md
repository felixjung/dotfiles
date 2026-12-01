# Java and Spring Boot tooling

Temurin JDK 21 is the host default. Mise also installs JDK 25 for the Java
language server. Run `mise install` from home after applying the mise config.
Project `.tool-versions` or `mise.toml` files retain their normal precedence.
Use the service's `./gradlew`; no global Gradle installation is required.

Check `java -version`, `javac -version`, and `echo $JAVA_HOME` in a fresh shell.
Gradle must support the JVM selected by the project. Java 21 requires Gradle
8.5 or later to run Gradle itself.

## Neovim

Restart Neovim after applying. LazyVim's Java extra installs JDTLS and the
Java debug/test adapters through Mason. JDTLS launches with its own resolved
JDK 25; Java 21 is registered for project analysis. Worktree roots get separate
JDTLS caches, including worktrees that share a directory name.

The Java extra includes completion, navigation, import organization,
refactorings and debugger/test integration. Java formatting is disabled until
the team agrees on a formatter. Spring bean/profile analysis is not equivalent
to IntelliJ's Spring tooling.

## Pi

Run host Pi and Neovim in separate Rex panes in the same project. Restart Pi
or use `/reload` after installing its `pi-nvim` package and the prompt template.

- `<leader>aI` (`,aI` with this config's comma leader)
  opens the Pi session picker. Select the intended session before sending code,
  especially when multiple projects or Pi processes are open. The upstream
  plugin can fall back to a session outside the current project.
- `<leader>ai` (`,ai`) opens the send dialog. In visual mode it includes the selection.
- `:PiPing` checks connectivity. `:PiSendBuffer` can send unsaved buffer content;
  sending a file path alone does not include unsaved edits.
- In Pi, `/spring-explain <file or question>` explains code for a Go developer,
  using source locations and version-matched documentation. It explains without
  editing unless explicitly asked.

The bridge uses a local Unix socket. This setup is for host Pi and host Neovim;
host Neovim cannot use it directly with `pisbx` across the VM boundary.

## Introducing code quality tools

For service repositories, propose Spotless with google-java-format and a
gradual Error Prone rollout. Pin their versions and rules in Gradle, enforce
checks in CI, and keep the initial mechanical reformat separate from behavior
changes. Neovim should match the agreed formatter. These project changes are
not part of the dotfile setup.

## Verification on 2026-11-23

- Rendered mise and Pi templates parsed as TOML/JSON; changed Fish, Zsh and Lua
  files passed syntax/format checks.
- Eight home/project shell checks verified Java 21 and JAVA_HOME in interactive
  and noninteractive Fish/Zsh. Four additional checks switched from home to a
  Java 25 project and then a Java 21 project, verifying runtime and JAVA_HOME
  changes after `cd`.
- A disposable Gradle 8.14.3 Java 21 project built successfully. JDTLS launched
  on Java 25, imported that project, and returned cross-file definitions and
  method completion. Java formatting was disabled and cache names differed for
  roots with identical basenames.
- Two disposable Pi sessions verified bridge ping, explicit session selection,
  file and visual-selection delivery, and the visual dialog range. Only the
  selected session received context. Test inputs were intercepted before a
  model call; explanation quality was not evaluated.

The actual services, Spring runtime behavior and live debugging/test execution
remain unverified until a service repository is available. Java debug/test
adapters were installed through Mason. Linux deployment was not tested.
