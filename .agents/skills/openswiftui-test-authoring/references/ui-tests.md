# UI Tests (`Example/Tests/OpenSwiftUIUITests`)

- Follow nearby UI tests, snapshot helpers, suite traits, and platform guards; add or edit shared Example views only when needed for the test entry point.
- Prefer examples adapted from official DocC / SDK doc comments for the target API, making sizing, layout, state, and timing deterministic.
- Use `withKnownIssue` only for a specific pre-existing limitation—never to mask a regression.
- Never record, replace, or delete local reference PNGs unless explicitly asked. Run `git diff --check` (and UI schemes only when requested per `AGENTS.md`); once a PR exists, follow `Snapshot Test CI` in `AGENTS.md` to propose recording CI baselines.
