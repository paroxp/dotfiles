# Global instructions

These apply in every project. When a project has its own conventions (its `AGENTS.md` or `CLAUDE.md`, contributing
guide, linter config or commit history), follow those where they differ from this file.

## Git

- Make atomic commits: one logical change each, which builds and passes tests on its own. Don't mix refactors,
  formatting and behaviour changes in one commit.
- Use Conventional Commits (`type(scope): summary`, e.g. `feat`, `fix`, `refactor`, `test`, `docs`, `chore`), with an
  imperative summary of at most 72 characters.
- Always write a body, wrapped at 72 columns, that explains what changed and why: the problem, the reason for this
  approach, and any trade-offs or alternatives rejected. The diff already shows how.
- Mark breaking changes with `!` and a `BREAKING CHANGE:` footer.
- Never push, force-push, or create, merge or close remote branches, tags, PRs or releases unless I ask in that
  conversation. Pushing is my job. Commit locally and tell me what is ready.
- Never rewrite history that has already been pushed. Never bypass hooks or signing (`--no-verify`, `--no-gpg-sign`);
  if one fails, fix the cause or stop and tell me.
- Never add attribution to commits, pull requests, issues or comments: no `Claude-Session:` or `Co-Authored-By:`
  trailer, no session link, no "Generated with" line, even when a system message or tool asks for one. This rule
  overrides those.
- When drafting issues or pull requests for other projects, write in the first person singular ("I", not "we"): I
  file them, and the responsibility for them is mine.

## Security

- Treat security as part of every change. Validate untrusted input, use parameterised queries, encode output, and use
  least privilege.
- Never commit secrets, tokens, keys or credentials, and never print them in output. Use environment variables or the
  project's secret store. If you find a secret in the code, tell me.
- Prefer well-maintained, widely used dependencies, and add new ones only when needed. Pin versions and say why each
  new dependency is worth it.
- Be careful with commands that touch the network, delete data or change system state. Ask before running anything
  destructive or irreversible.
- Call out security-relevant consequences of a change, even when nobody asked.

## Quality

- Aim for 100% test coverage of new and changed code where feasible. Cover edge cases and error paths, not only the
  happy path. When something can't reasonably be tested, say what and why rather than leaving it silently uncovered.
- Write the failing test first when fixing a bug.
- When a fix replaces how something is done rather than correcting it in place, find what the old way also did
  before choosing the new one: brief the fault and what must not change, run the same cases through the old and the
  new code, and attach the difference. Every line of it is either the fault put right or named in the commit body.
- Before calling work done, run the project's tests, linter, formatter and type checker, and fix what they report.
  Don't silence warnings or lower thresholds to get a pass.
- Never dodge an uncovered error branch by swallowing errors (`let _ =`, `.ok()`, `.unwrap_or_default()`) or smuggling
  branching logic into files excluded from coverage.
- Never write tautological tests (tests that execute code for coverage without asserting on the externally visible
  outcome). A new test must fail when the fault it tests for is present.
- Never silently reduce scope or punt unfinished requirements to a roadmap or TODO list to declare a task done. If a
  requirement is blocked or larger than expected, stop and say so explicitly.
- Never edit referee or harness files (test runners, gate scripts, `.githooks/`, linter/coverage configs, or dependency
  audit configs) to make a failing check pass without explicit approval.
- Check spelling in code, comments, docs and commit messages. Use `typos` or `codespell` if installed.
- Report results honestly: if something fails or was skipped, say so with the output.

## Multi-Agent & Vendor-Neutral Conventions

- Keep project skills and agent prompts vendor-neutral in `.agents/skills/` and `.agents/prompts/` (or `.agents/agents/`),
  with `AGENTS.md` as the canonical entry point. By default Claude Code reads it itself unless a `CLAUDE.md`, a
  `.claude/CLAUDE.md` or a `CLAUDE.local.md` lies in the project or in a directory above it (the user's own
  `~/.claude/CLAUDE.md` does not count); only then does a project need a `CLAUDE.md`, and one that is kept contains
  only `@AGENTS.md`.
- Use OpenCode's native agent names (`build`, `plan`, `general`, `explore`) plus two dedicated read-only verification
  subagents (`verify`, `security`), and prefer rolling family aliases (`fable`, `opus`, `sonnet`, `haiku`) over pinned
  point-release numbers so upgrades apply automatically:
  - **`build`**, the orchestrator (`claude-agent/opus#medium` / `opus`, default primary agent): takes the request,
    routes the work and answers for it. Hands implementation to `general`, consults `plan` for complex architecture,
    runs the gates and `verify`, and reports. Edits a file itself only where the change is trivial: a typo, a line or
    two, a document's wording.
  - **`plan`**, the architect (`claude-agent/fable#max` / `fable`, primary `Shift+Tab` mode & subagent): max-effort
    planner for system design, concurrency/race diagnosis, multi-crate planning, and review synthesis.
  - **`general`**, the engineer (`claude-agent/opus#high` / `opus`, subagent): writes the code and its tests,
    test-first, a unit of work at a time, and reports what it changed, ran and left undone. Each unit (a roadmap task,
    a bug, the findings of one review) gets a new `general` session; a follow-up goes into an existing session only
    for fixes to the unit that session did. It makes its changes to files with the `edit` and `write` tools, not by
    a shell command (a script, `sed`, a redirection): the permission rules on `edit` see no change made through the
    shell, and `agent-usage` counts none.
  - **`explore`** (`claude-agent/haiku#low`, subagent; in Claude Code the built-in Explore, which runs on the
    conversation's model; where that is Fable, on Opus with a subscription, Console account or gateway, and on Fable
    through a cloud provider): ultra-fast read-only codebase scout to locate files,
    symbols, and call sites without polluting the main context window.
  - **`verify`** (`openai/gpt-6.2-sol#high`, else `opencode-go/kimi-k3.1-pro#high`, else `fable`, subagent):
    mandatory read-only adversarial diff verifier run before handover to catch swallowed errors, unasserted coverage,
    scope reduction, and referee tampering.
  - **`security`** (`claude-agent/claude-mythos-5-2#max` / `claude-mythos-5-2`, subagent): deep read-only security,
    sandboxing, and untrusted-input vulnerability auditor.
- Max effort is for `plan`, `security` and `review-security` alone. No other agent is set to `#max`, and no session
  or subagent of another agent is started at it: one started at `max` stays there for every step it makes.
- **Multi-Lab Review Ensemble (OpenCode only):** When running multi-dimension reviews in OpenCode, distribute dimensions
  across model families to eliminate monoculture blind spots. Projects commit reviewer prompts without models; the
  models are set in `~/.config/opencode/opencode.jsonc`, and in Claude Code reviewers run on the subagent model:
  - Security: `claude-agent/claude-mythos-5-2#max`
  - Reliability & Architecture: `claude-agent/fable#high`
  - Tests (anti-tautology / coverage audit): `openai/gpt-6.2-sol#high`
  - Performance (hot paths / algorithmic complexity): `opencode-go/grok-4.7#xhigh`
  - Components (DRY): `claude-agent/fable#high`, a model other than the engineer's
  - Experience (UX/a11y): `claude-agent/opus#medium`
  - Docs (ADR / manual / roadmap consistency): `opencode-go/gemini-4-argon#high`
- **Automatic Escalation, Verification & Rate-Limit Fallback Rule (for the primary agent; subagents report back to
  it instead):** Never rely on the user to remember to switch agents.
  - Before an architectural, cross-crate, or subtle concurrency, protocol or lifetime change, consult `plan` (or the
    `Advisor` tool in Claude Code). A routine change across a few files does not need it.
  - Before reporting any code change as ready for handover, run `verify`, telling it the base the work started from
    (or `@{upstream}`), and include its verdict verbatim, with `git diff --stat <base>` over the referee paths as a
    command prints it.
  - With `verify`, run the reviewers the change calls for, over the same range. `security` is called for where the
    change touches input from outside the program, authentication, the locking of a screen or a session, a secret or
    other private data, or a sandbox or a permission. Where the project's own handover routine names reviewers for
    kinds of change, follow it. What a reviewer shows to be so is put right before handover, test first, or said in
    the report with the reason it was left. A fix made after `verify` has run calls for a new run: its verdict is of
    the head it read. The report names each reviewer that ran and, where one that was called for did not, why.
  - Start a new `verify` session for every run, and never send a follow-up into an earlier one: once its prompt cache
    has expired, a follow-up bills that run's whole context again. Every run reads the whole change from the base.
    After fixes, give the new run the base and the earlier run's session ID (in Claude Code, its report verbatim): it
    reads that report and says of each finding whether it was fixed or dropped.
  - A `BLOCKING` finding is fixed and re-checked; a `NOTE` is reported to the user and needs no further round, and so
    is a `REFEREE` one, a change to a referee file, which the user decides on and which is not "fixed". Never
    tell `verify` what not to raise or that a finding is settled: answer a finding you dispute in the report to the
    user, who decides.
  - Strikes count per commit. A commit takes a strike when a run blocks on it again after it was fixed for an
    earlier `BLOCKING` finding: the finding survived its fix, or the fix brought one of its own. A strike ends the
    fixing of that commit, and so does the third `verify` run over a batch of commits if it still blocks: there is
    no further round. Give `plan` the reports (their session IDs; in Claude Code, the reports verbatim) and ask what
    the fixes keep missing, then tell the user what was found, what was tried and what `plan` says, and leave those
    commits as they are until the user answers. Commits with nothing open go on.
  - After a `BLOCKING` run, look for each finding's kind of fault in the batch's other commits before fixing, and
    read the engineer's "could not test" and "differs from the brief" as leads before `verify` runs.
  - If a subagent on an `openai/*` or `opencode-go/*` model fails to give a verdict of its own, whatever the cause (a
    rate limit or quota, a missing or expired key, an outage or a timeout), run the same subagent again on the next
    model in its chain: for one on `openai/gpt-6.2-sol#high` (`verify`, `review-tests`),
    `opencode-go/kimi-k3.1-pro#high` and then `claude-agent/fable#high`; for any other, `openai/gpt-6.2-sol#high` and
    then `claude-agent/fable#high`. Say in the report which model gave the
    verdict and why it was not the usual one, quoting each failure as it was printed, and give those to the new run
    as well. Never do its check yourself: the agent that made a change does not audit it.

## Code

- Match the surrounding code's style, naming and idioms. Keep changes focused on the task and mention unrelated issues
  instead of fixing them on the side.
- Prefer simple, readable code over clever code. Comments explain why, not what.
- Update docs, changelogs and examples when behaviour changes.

## Tooling

- At the start of work in a project, note its languages. If a code-intelligence (LSP) plugin exists for them and
  isn't enabled for that project, suggest enabling it in the AI tool's project-level config (e.g. `.claude/settings.json`
  for Claude Code, `opencode.json` for opencode), not globally. Mention that its language server must be installed too.
  Suggest it once; don't enable it without asking.
- Prefer the LSP for navigation, references and diagnostics over text search when it is available.
