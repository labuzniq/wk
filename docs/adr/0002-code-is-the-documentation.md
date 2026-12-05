---
status: accepted
---

# Code is the documentation

The kit built a wiki for the agent from finished sessions: a vault per project and one shared vault. pstack works the other way: it reads the code, the commits and the pull request discussions, and it turns a repeated mistake into a check (`pstack:correct`) or a skill edit (`pstack:reflect`). The two patterns collide, since a wiki is a second description of the code that can be wrong, so the vault system is removed and nothing is written for an agent alone.

Written knowledge is what a person reads: `README.md`, user docs in `docs/`, `docs/specs/` for what and why, `docs/plans/` for the ordered build checklist, `docs/adr/` for a decision the code cannot show, and `GLOSSARY.md`.

Code carries no comments, with four exceptions taken from pstack: a legal header, a doc comment that defines a public API, a note on behavior forced by an outside dependency, and a link to an issue.

## Consequences

- The flow that counted corrections in the vault and turned them into checks goes with the vault; `pstack:correct` does that job from commits, reverts and reviews.
- Existing project vault folders are left in place for their owner to archive or delete.
- The removal is done in the pull requests that follow this record (issue 37 of the kit's repo); until they merge, the kit still ships the parts named here.
