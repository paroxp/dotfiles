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
  with `AGENTS.md` as the canonical entry point (`CLAUDE.md` should only contain `@AGENTS.md`).
- Separate dispatching, architecture, execution, exploration, and adversarial verification across models. Prefer rolling
  family aliases (`fable`, `opus`, `sonnet`, `haiku`) over pinned point-release numbers so upgrades apply automatically:
  - **`orchestrator`** (`claude-agent/opus#medium`, default primary agent): daily coding driver and workflow router.
    Handles direct tasks and single-file changes itself, and automatically routes non-trivial tasks through `architect`
    (when multi-file or architectural) -> implementation -> `skeptic` before reporting work done.
  - **`architect`** (`claude-agent/fable#max` / `fable`): max-effort big brain for system design, concurrency/race
    diagnosis, multi-crate planning, and synthesizing complex reviews. Automatically consulted by `orchestrator` or
    `executor` whenever a task is non-trivial or hits a design wall.
  - **`executor`** (`claude-agent/opus#medium` / `opus`): hands-on subagent builder for parallel or isolated TDD loops
    (`write failing test -> code -> run gates`) and mechanical refactors.
  - **`skeptic`** (`opencode-go/kimi-k3.1-pro#high` or `fable`): mandatory read-only adversarial diff auditor run before
    handover to catch swallowed errors, unasserted coverage, scope reduction, and referee tampering.
  - **`admin`** (`opencode-go/gemini-4-argon#high`): long-context specialist for roadmap triage, ADR cross-referencing,
    Dependabot PRs, and large CI log analysis.
  - **`security`** (`claude-agent/claude-mythos-5-2#max` / `claude-mythos-5-2`): deep read-only security, sandboxing,
    and untrusted-input vulnerability auditor.
  - **`explore`** (`claude-agent/haiku#low` or built-in fast scout): ultra-fast read-only codebase search to locate
    files and symbols without polluting the main context window.
- **Multi-Lab Review Ensemble:** When running multi-dimension reviews in OpenCode, distribute dimensions across model
  families to eliminate monoculture blind spots:
  - Security: `claude-agent/claude-mythos-5-2#max`
  - Reliability & Architecture: `claude-agent/fable#high`
  - Tests (anti-tautology / coverage audit): `opencode-go/kimi-k3.1-pro#high`
  - Performance (hot paths / algorithmic complexity): `opencode-go/grok-4.7#xhigh`
  - Components (DRY) & Experience (UX/a11y): `claude-agent/opus#medium`
  - Docs (ADR / manual / roadmap consistency): `opencode-go/gemini-4-argon#high`
- **Automatic Escalation, Verification & Rate-Limit Fallback Rule:** Never rely on the user to remember to switch
  agents. Before implementing a multi-file, architectural, or subtle concurrency change, consult `architect` (or the
  `Advisor` tool in Claude Code). Before reporting any code change as ready for handover, run `skeptic` over the
  `git diff` and include its verdict. If any `opencode-go/*` subagent fails with a rate-limit or quota error,
  immediately fall back to `claude-agent/fable#high` (or perform the check directly) so the workflow never stalls.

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
