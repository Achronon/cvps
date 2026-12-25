# CVPS CLI

<!-- project-facts:begin -->
## Project facts
- **Check before a pull request:** `make check`. It covers everything the required CI checks run. `make lint` is extra and not part of CI.
- **Code and pull requests:** GitHub `Achronon/cvps`, branch `main`, using `gh`. This repo is public: never add internal names, hosts or notes.
- **Source of record:** `cli/` in the private repo `Achronon/claudevps`. Make code changes there first, then bring them here.
- **Tracker:** Linear team `CVP`.
- **Memory:** Noema project `claudevps-cli`. Review memory uses the `claudevps` namespace, see `.review-memory.yaml`.
- **Release and rollback:** `docs/distribution.md`. Nothing is released from this repo.
- **Standards:** `docs/standards/STANDARDS.md` on main of `Achronon/agentic-standards`. Name the `STD-*` id in the pull request when a change follows or breaks a rule.
<!-- project-facts:end -->

<!-- noema-review-context:begin -->
## Review Memory (Noema)
- Before reviewing changes, read `.noema/review-context.md` if it exists. It carries cross-PR memory for this diff (recurring finding patterns, reviewer learnings, project notes) emitted by `noema review-context`.
- Treat each item as a hint from prior reviews, not a finding; verify against the actual diff.
- When an item informs a finding, cite its trailing `NOEMA-MEM:<id>` marker in the finding text.
<!-- noema-review-context:end -->
