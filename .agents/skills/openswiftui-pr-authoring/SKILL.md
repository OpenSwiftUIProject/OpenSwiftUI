---
name: openswiftui-pr-authoring
description: Draft or review public OpenSwiftUI pull request titles and bodies. Use when proposing, creating, updating, or reviewing an OpenSwiftUI PR.
---

# OpenSwiftUI Pull Request Authoring

- Write in English and scope the PR strictly to the committed diff.
- Use a concise Conventional Commits title describing the outcome ([contributor guide](../../../CONTRIBUTING.md#commit-messages-and-pull-request-titles)).
- Use `## Summary` with parallel, outcome-focused bullets starting with a capital letter.
- Omit build/test invocation commands, contributor boilerplate, remaining `TODO`s, unrelated follow-ups, and internal investigation methods (describe compatibility, behavior, validation, or implementation neutrally).
- For stacked PRs, describe only the current layer and add `## Stack` with `Depends on #<number>` on dependent PRs.
- Drafting a PR never authorizes pushing or creating/updating a PR—present the title and body for review first, then proceed once explicitly approved without re-asking.
