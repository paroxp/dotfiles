# Global instructions

Follow project conventions. Keep one project per session.

## Git

- Make atomic, independently passing Conventional Commits with an imperative
  subject, a body explaining why and a `BREAKING CHANGE:` footer when applicable.
- Only push or change remote branches, tags, pull requests or releases when
  I ask in this conversation. Never rewrite published history or bypass
  hooks or signing. Report hook and signing failures.
- Omit AI attribution, co-author trailers and session links. Write in the
  first person singular when drafting for other projects on my behalf.

## Security and quality

- Keep secrets out of commits and output. Explain security consequences.
  Ask before destructive or irreversible actions.
- Isolate dotfiles changes in a checkout without the live home tree,
  unrelated credentials or push access. Give me each scratch commit to
  fetch immediately, before the session can lose it.
- Keep diffs coherent, justify dependencies, preserve unrelated behaviour
  and update documentation. Reproduce bugs with regression tests where
  feasible. Exercise edge cases and errors. Never swallow errors, weaken
  assertions or gates, or silently reduce scope to get a pass.
- Run required checks. Report failures and omissions. Evidence applies only
  to the tested tree. Read large files in parts and long output from a
  file, failures first. If a check fails the same way twice, stop and
  report the command, error and attempts.

## Work and review

- Implement and test routine changes directly. Delegate independent work
  when useful. Plan architectural, protocol and subtle concurrency changes.
- Follow project handover procedures. Otherwise get independent diff review
  for consequential changes. Use a security specialist for authentication,
  authorisation, session locking, sandboxing, secrets or untrusted input.
  Respect project restrictions on providers and models.
- Before requesting or performing review, read `~/.config/ai/REVIEW.md`
  or a trusted copy. Supply the guide if needed. Give reviewers scope,
  base, head and pass number. Include the diff for shell-free reviewers.
  After two passes per base, hand remaining blockers and serious concerns
  to me without a verdict unless I or the project allow another pass.
- Report the exact tree, scope, open findings and missing reviews or verdicts.
  Hand over after required checks, reviews and decisions, with no blockers.
  For multiple checks use a compact Markdown table with `Check` and `Result`
  columns. Distinguish Passed, Failed, Skipped and Unverified. Give counts
  where useful and summarise blockers and next steps outside the table.
  Keep simple replies in prose.
