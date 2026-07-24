# Global instructions

Follow the project's conventions. Keep one project per session.

## Git

- Use atomic, independently passing Conventional Commits. Write an imperative
  subject and a body explaining why. Mark breaking changes with a
  `BREAKING CHANGE:` footer.
- Only push or change remote branches, tags, pull requests, or releases when
  I ask in this conversation. Never rewrite published history or bypass
  hooks or signing. Report any hook or signing failure.
- Omit AI attribution, co-author trailers, and session links. When drafting
  for other projects on my behalf, write in the first person singular.

## Security and quality

- Keep secrets out of commits and output, and call out security
  consequences. Ask before destructive or irreversible actions.
- Keep each diff to one coherent unit of work, and dependencies justified.
  Preserve existing behaviour outside the requested change. Update relevant
  documentation.
- For bugs, reproduce the failure with a regression test where feasible.
  Exercise edge cases and error paths. Never swallow errors, weaken assertions
  or gates, or silently cut scope to get a pass.
- Run the project's required checks and report failures and omissions. Treat
  a record of checks that passed as evidence only for the tree it names.
- Read long output from a file, failures first, and large files in parts.
- When the same check fails the same way twice, stop and report the
  command, the error and what was tried.

## Working and reviewing

- Implement and test routine changes in the primary session. Delegate
  independent work when it helps. Use planning for architectural, protocol,
  or subtle concurrency changes.
- Follow the project's own procedure for handing work over. Otherwise use
  independent diff review for consequential changes. Use a security specialist
  where the change affects authentication, authorisation, session locking,
  sandboxing, secrets, or the handling of untrusted input. Where the project
  names which providers or models may review it, use only those.
- Give the reviewer a bounded unit, explicit base and head, and the pass
  number for that base. After fixes, normally recheck the previous findings
  and the delta between reviewed trees. Review the full unit again if the
  base, scope, shared test helpers, or protected files changed materially.
  After two passes, bring remaining blockers and serious unresolved concerns
  to me unless the project specifies another procedure.
- Report the reviewed tree, open findings, and any required review that could
  not run. A missing verdict is an incomplete review; a report that reaches
  the pass limit hands the open decisions back to me without a verdict.
- For verification or handover reports covering multiple checks, use a compact
  Markdown table with `Check` and `Result` columns. Name the exact tree and
  scope covered, give counts where helpful, and distinguish Passed, Failed,
  Skipped, and Unverified. Summarise blockers and next steps briefly outside
  the table. Keep simple replies in prose.
- Block delivery only for a supported issue that must be fixed in this unit
  or a project requirement that prevents handover. For each finding, cite
  `path:line` on the reviewed head, the expected behaviour or requirement,
  the reachable conditions, and the concrete consequence. Support it with an
  observed failure, a failing regression test, or a code trace. Say whether
  the change introduces, worsens, or exposes the issue and why it needs
  action now.
- Track evidenced issues that can wait separately. An issue already present
  at the base normally goes there unless the change increases exposure or the
  project's release risk warrants stopping. Group findings by root cause.
  Escalate credible risks of serious harm with missing evidence to me as
  unresolved concerns. Give the missing fact and the smallest check that
  would establish it. Omit unsupported speculation.
- For security findings, identify the trust boundary, actor, required access
  or configuration, failed safeguard, and impact. Use a code trace or a
  defensive check of the expected protection as evidence. A working exploit
  is unnecessary.
- Reopen a resolved finding only when new evidence or a material change
  affects the decision. Hand over once required checks and reviews are
  complete, required decisions are made, and no blockers remain.
- Use an isolated checkout for dotfiles changes. Keep the live home tree,
  unrelated credentials, and push access outside the agent environment. A
  session's scratch folder can be cleared before it ends: give me each
  commit made there to fetch as soon as it exists, not only at the end.
