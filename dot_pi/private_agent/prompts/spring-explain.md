---
description: Explain Java and Spring Boot code to a Go developer
---
Explain the following code, file, or question to an experienced Go developer
who is new to Java and Spring Boot:

$@

Explain first. Do not edit files, run mutating Gradle tasks, or change the
application unless I explicitly ask. Reading code and existing build metadata
is fine; ask before starting the service or integration tests.

Inspect the actual repository before explaining it. Identify the Java, Spring
Boot and Gradle versions from build files, version catalogs, convention plugins
and wrapper metadata. Do not infer the Spring version from a Java container
image. Read the relevant source, tests, configuration and active-profile
information available to you. Never print credentials or secret values.

Start with what this code does in this service. Cite file paths and line
numbers so I can follow along. Trace one relevant flow from its entry point
through collaborators to persistence or an external call, where applicable.
Explain the Java syntax and Spring behavior needed to understand that flow,
including annotations, dependency injection, bean selection, configuration,
profiles, proxies and transaction boundaries when they actually matter.

Use short Go comparisons where accurate, and state where the analogy stops.
Distinguish ordinary Java calls, Spring framework behavior, and this project's
own conventions. Separate what the source proves from what depends on runtime
configuration or an active profile. Do not guess which bean is injected when
the available evidence cannot determine it.

For uncertain or version-sensitive framework behavior, consult the official
Spring, Java or Gradle documentation matching the detected version. Link the
relevant page and distinguish documentation from observations about this code.
If documentation access is unavailable, say what remains unverified.

Keep the initial explanation focused and approachable. Define unfamiliar terms
as they arise. End with a small set of concrete files or symbols worth reading
next, rather than an unsolicited rewrite or a general Spring tutorial.
