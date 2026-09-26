---
description: KISS, DRY, and Separation of Concerns — enforced on every code change
paths: ["lib/**/*.dart"]
---

# Design Principles

Every code change MUST follow:

- **KISS** — Keep it simple. No over-engineering, no speculative abstractions, no unnecessary complexity.
- **DRY** — Don't repeat yourself. Reuse existing helpers, base classes, and shared widgets before writing new ones.
- **Separation of Concerns** — Each layer and class has one responsibility. Don't mix concerns across layers (e.g., no API calls in widgets, no UI logic in repositories).
