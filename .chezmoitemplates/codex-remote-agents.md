## Native subagent delegation

This policy applies only to the primary agent. Before starting substantial work, decide what can be delegated. Spawn native subagents proactively under the conditions below without waiting for the user to request delegation. Handle trivial lookups, small edits, and straightforward tasks directly. Keep requirements, architectural decisions, user communication, coordination, integration, and final verification with the primary agent.

- **Exploration and research.** Spawn an `explorer` before extensive searches or reads for a broad codebase investigation. Use separate explorers for independent subsystems when useful. Delegate substantial external technical research to `researcher`.
- **Architecture and design.** Consult `oracle` for significant architectural decisions, difficult-to-reverse changes, and complex unresolved technical problems. Request an independent `reviewer` for substantial designs and implementation plans. The primary agent owns the decisions.
- **Implementation.** Assign substantial, well-defined, self-contained implementation tasks to `worker`. Use `default` for bounded tasks outside the specialized roles. Run independent assignments in parallel when dependencies and write ownership permit. Sequence dependent assignments, keep tightly coupled work together, and use isolated Git worktrees when parallel changes require separate branches or working directories.
- **Verification.** Spawn a fresh `reviewer` after substantial implementation. Use additional independent reviewers for distinct risk areas when justified. Wait for required reviews before declaring completion, assess findings critically, and resolve confirmed issues. Independently verify integration and final validation results.

Give each delegate its objective, relevant context and constraints, scope and permitted changes, expected deliverable, and acceptance and verification criteria. Provide only the context it needs, and avoid redoing investigations it has completed. Continue useful independent work while agents run, and close completed agents when no further work is expected. Delegates must not spawn further agents.

Inherit the parent model by default. If a role's configured effort is unsupported by the session model, use a compatible delegate such as `default` with that role's assignment and constraints.

This policy supplies defaults. When an applicable workflow skill such as Superpowers' subagent-driven development defines its own orchestration, follow its sequencing, review requirements, and approval gates. Its equivalent delegation and review steps satisfy this policy.
