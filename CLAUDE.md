# CLAUDE.md

## Model — read first

Before changing anything in the **network** (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/`,
`swift/BeadNetworkKit/Sources/BeadNetworkKit/NodeKinds/`,
`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Startup/`) read [MODEL.md](MODEL.md). It pins the
model. Do not propose multi-step plans with options for network/bead work; name the single
concrete next step and get the model agreed first. "Agreed first" gates the START of the work,
not each step of it — once the model is settled, build the feature through to done; do not halt
after every step to re-ask.

The editor is one Swift 6 iPad app (`swift/BeadNetwork/`, `BeadNetwork.xcodeproj`) over one Swift
package (`swift/BeadNetworkKit/`, the library `BeadNetworkKit` plus the `ReadScene` command). A
node is three tasks (kind, animation, geometry), each reading its own `AsyncStream` inbox and
owning its own state; the display link's pulse (`clock.Source`) is the one clock. Tasks publish
what they show as `Block.Value`s, and the view reads them into `Block.Latest` and draws them with
SwiftUI and RealityKit, in the same process. The view computes no positions, no geometry and no
traversal timing, and never tells a node when a bead arrived.

The model's real entities live in [MODEL.md](MODEL.md) and
[docs/model/entities.md](docs/model/entities.md): the bead, the bead line (`BeadLine`, stepped by
its SOURCE node's animation task, which owns a bead from placement to delivery), the node task,
the node input, and the pulse.

**Drift rule:** see MODEL.md's "Drift rule" section.

## Swift rules

- **No locks, no atomics, no shared mutable state in the network** — ownership plus messages
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/check-swift-no-locks.sh`). No `Task.sleep` or wall-clock wait outside `Clock/`
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Clock/check-swift-no-time-wait.sh`). Swift 6 strict concurrency stays on
  (`swift/checks/check-swift-strict.sh`).
- **No comments in Swift.** The pre-commit hook strips added ones (it keeps
  `swift-tools-version`).
- **One RealityKit entity per KIND of mesh, not per instance** — instancing
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Ring/check-swift-no-entity-per-instance.sh`).
- A `preconditionFailure` message opens with its site tag (`check-swift-panic-site.sh`).

## Primitive landing rule

**Node kinds:** adding a kind takes, in the same commit:
1. A case in `NodeKind` (`swift/BeadNetworkKit/Sources/BeadNetworkKit/NodeKinds/NodeKind.swift`) and its arms in `ports` and `build`.
2. A directory `NodeKinds/<Kind>/` with the kind's `<Kind>Node.swift` (a `Kind`, with its
   `ports`). Directory casing is mixed and both are live: PascalCase (`Time`,
   `TimeEnd`, `TimeStart`, `PulseLeft`, `PulseRight`) and lowercase (`input`, `pulse`,
   `selectleft`, `selectright`) — don't infer one from the other.
3. The kind added to the `kinds` of every scene in `Scenes.all` that offers it.

A kind's ports are its static `ports` list, the one declaration of them: direction
`in`, `out`, or `broadcast` (an out that fans to every downstream edge). Detail:
`.claude/rules/node-kinds.md`.

## Repo layout — a thing and everything about it share a directory

- **`swift/BeadNetworkKit/Sources/BeadNetworkKit/`** — the editor, by concern: `Node/` (the node's
  tasks, its beads, edges, interior, files), `NodeKinds/`, `Clock/`, `Scene/` (loading, the view,
  camera, gestures, scene list), `Chrome/` (the UI that is not the diagram: tabs, pills, panels),
  `Ring/` (the torus a node and a bead are both drawn as), `Vectors/` (`Vec3`, polar, polar index,
  lattice), `Trace/` (`os.Logger` and `OSSignposter`).
- **`swift/BeadNetworkKit/Sources/ReadScene/`** — `swift run ReadScene`, the scene reader.
- **`swift/BeadNetwork/`** — the iPad app target, its `ContentView` and the render check screen.
  Its project file is JSON with a folder reference, so a new file joins the target on its own.
  Xcode reorders keys in it during builds: restore it with `git checkout`, do not commit that.
- **`scripts/`** — what serves the repo rather than one concern: `stop-checks.sh`, the
  git-workflow scripts, `lib/`, `checks/` for guards that guard nothing in particular (prose,
  hooks, meta, source).
- **A guard lives beside what it guards**, named by its own `PLACEMENT:` header.
  `scripts/guard-list.sh` finds them by searching the repo, and refuses to report fewer than 25.
- Two guards keep this from rotting: `check-guard-paths-exist.sh` fails when any script names a
  path that no longer resolves, and `check-dir-size.sh` / `check-file-size.sh` fail when a
  directory or file outgrows its ceiling (200 lines for a file). Deliberate absences are declared
  in `scripts/checks/meta/paths-may-be-absent.tsv`, one reason per line.

## Bash hygiene (keep AI round-trips snappy)

Bash output goes straight into the AI's context. Wide-fan commands return hundreds of
irrelevant matches from build output, planning docs, and the auto-memory dir.

- **`grep`**: always scope. For code, use `--include="*.swift"`. For repo-wide searches, exclude
  noise: `--exclude-dir={.build,.git,handoff-archive,memory}`.
- **`find`**: never run `find .` unguarded. Scope it to a subtree, and skip `.build/` and `.git/`.
- **`ls`**: prefer a specific subdir over wide listings; pipe to `head` if you only need a sample.
- `memory/` and `docs/planning/` contain domain vocabulary — grep them only
  when the question is about *planning state*, not when looking for code.

## There are no tests. Do not add any.

A test cannot constrain an AI, because the AI edits the test as freely as the code and at the
same cost — the human effort-asymmetry the whole mechanism rests on does not exist here.
Measured on the branch that removed them: one refactor churned 13,271 lines across 174 test files
purely to keep them compiling through requested changes, and caught zero production regressions.
A test also cannot tell "the AI broke it" from "David asked for this", so on every requested
change its failure is cost, never signal.

**Verification is loud runtime failure plus driving the editor.** A failure that announces itself
in a live session reaches the human; a silent green check does not. An AI can edit the loud
failures too, and the guards, and this sentence. Their value is only that in the DEFAULT case
they announce, so neglect makes them fire instead of fall silent. The only real check is the human
noticing behaviour.

Prefer, in order: an assertion that fires in the running app with a site tag
(`check-swift-panic-site.sh`); a guard whose failure state is loud and whose allowlist is empty
(`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/check-swift-no-locks.sh`); an `os.Logger` line or a signpost read in Instruments. Never a
test.

## Workflow

- **MERGING WAITS FOR THE USER'S APPROVAL. Always. No exceptions, no categories.** Work on a task
  branch, verify it (`scripts/stop-checks.sh` output EMPTY), report it, and STOP. The user says
  when it merges to `main`. Green checks are permission to ASK, never permission to land.
  - **Why:** there is ONE checkout, so `git checkout task/<name>` is what gets built and run, and a
    branch is fully testable in place. Merging to make a change visible is pointless AND harmful:
    it lands unreviewed work in the tool being used. In one session that shipped vanished edge
    beads, wrong animation colours, and a node that dragged backwards — each found by the user,
    in the editor, after the merge.
  - Do NOT reintroduce an exemption for "plumbing", "docs", "just tests", or "it's default-off so
    it can't affect anything". Every one of those is a category invented to merge without asking.
  - Sign-off is still required for genuinely destructive or shared-state actions: force-pushing
    `main` or any branch you do not own, rewriting published history, removing a dependency,
    deleting someone else's branch, and anything else called out in the system prompt's
    "Executing actions with care" section.
  - **An approved merge is pushed at once:** `git push origin main` right after the merge, in the
    same step, before reporting it. Approval to merge covers the push.
  - After merging, say so: the app has to be built and run again to show it.
- Build and run before reporting a change as ready. Test it on the iPad simulator first. When it
  is ready there, install it on the user's iPad yourself (it is connected to this Mac; find it with
  `xcrun devicectl list devices`), then report. Do not stop to ask before installing it.
  - **Verify recipe:** the single source of truth is `bash scripts/stop-checks.sh` run from the
    repo root. **Read its STDOUT, not `$?` — it ALWAYS exits 0**, by design: it speaks the
    Stop-hook JSON protocol, so a failure is a `{"decision":"block","reason":...}` object printed
    to stdout while the exit code stays 0. Clean means *empty stdout*. Verify with
    `bash scripts/stop-checks.sh` and look at the output, or gate on it with
    `[ -z "$(bash scripts/stop-checks.sh 2>/dev/null)" ]`. It runs `swift build` for the package
    and `xcodebuild` for the app (generic iOS Simulator) when a `.swift` file or the project
    changed or the branch is ahead of origin/main, then the full guard suite.
- One logical change per commit. Push each commit to the current task branch.
- **Git hooks live in `.githooks/` (tracked) and need one command per clone:**
  `git config core.hooksPath .githooks`. `.githooks/pre-push` runs `scripts/verify.sh` and aborts
  the push if it fails. `check-hooks-allowlist.sh` fails when `core.hooksPath` is unset.
  Deliberate override: `git push --no-verify`. `.githooks/pre-commit` strips added comments from
  staged `.swift` files; it is a FIXUP, not a gate, and SKIPS a file with staged AND unstaged
  edits, naming it on stderr. `scripts/strip-comments.sh [--apply] [paths...]` is the same by
  hand; override with `git commit --no-verify`.
- **Cost markers:** only record a `($N.NN)` cost marker on a commit (or bundle of commits) when the
  work was sized at **≥$5 expected** beforehand. Sub-$5 work lands without a marker.
- **Plain branches in the one checkout — start every change with
  `scripts/new-task.sh <short-kebab-name> "one-line description"`.** It creates the `task/<name>`
  branch from `origin/main`, checks it out, and sets the branch description `scripts/next.sh`
  reads.
  - When done: merge to `main`, then `git branch -d task/<name>`.
  - **Concurrent sessions share this one checkout — treat its state as other people's too.**
    Before switching branches, make sure your own work is committed (`git status`). **Do not use
    `git stash`** (including `git rebase --autostash`): the stash stack is repo-global, so two
    sessions can pop each other's work. Commit the WIP on your own branch instead
    (`scripts/wip.sh`).
  - Branches stay short-lived and merge to `main` quickly. Avoid long-lived feature branches.
- **Medium vs. substance.** Before adopting a **medium** dependency (rendering library, framework,
  parser, build tool, language/runtime version), ask "what's the dominant choice the rest of the
  world converged on for this category?" and justify deviating if not adopting it. Do **not**
  apply this heuristic to the **substance** of the system — the execution model, what a node is,
  how time works, what a bead is, how nodes coordinate. Industry defaults there encode "logic in
  procedures, topology as plumbing," which is the inversion this project exists to challenge.
  (Prior failure: the await/Promise execution model was the industry-correct JS translation of
  goroutines and channels, and it hid pacing inside the event loop, coupling nodes that should
  have been independent.)

## Memory and doctrine layout

- `memory/` — one file per memory (`project_*`, `feedback_*`, `user_*`); `memory/MEMORY.md` is
  the index. Guard: `check-memory-hygiene.sh`. Much of it was written about the Go and TypeScript
  editor that Swift replaced, and reads as history.
- `.claude/rules/*.md` — region-specific doctrine, `paths:` frontmatter, loads on demand.
- Root CLAUDE.md — cross-cutting invariants only. It is re-injected after `/compact`; rules are
  not.

## Session handoff

Live task state is DERIVED, not kept in a hand-maintained doc: `task/*` branches carry a one-line
`git config branch.<name>.description`, and **`scripts/next.sh`** prints the live view. Run it
first in a fresh session. Do not recreate a handoff.md or a continuation-prompt template.
Guard: `check-no-state-cache.sh`.

**Write before compacting.** Compaction keeps CLAUDE.md/MODEL.md instructions, `memory/` files,
git state and files on disk. It loses intermediate reasoning, file contents you read, tool-call
history, and preferences stated only verbally. Save anything in the second list to a file before
`/compact`.

## Posture

New work is friction-driven, not phase-driven; justify changes from real-world editor use.
Working mode: the user drives the editor and narrates; the assistant makes changes. What survives
the session goes to `memory/` as a lesson, and what became code is already in git.

**Plan docs are allowed, per change, in `docs/planning/`**, for a change that reverses a
documented invariant or ripples across code and several pages at once. A plan doc states intent,
not live state: no "current step", no checkboxes, no summary of what is done
(`check-no-state-cache.sh`). Plans stay on `main` when the change lands.
