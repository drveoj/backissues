# Back Issues

A WoW: Forever addon. Content is made in the sibling repo
`../BackIssues-Press`. Plans and contracts are in `docs/`.

## Independent review (Codex)

Before presenting a substantial deliverable to Joe (code, a design proposal,
technical documentation, research, written content), get an independent
review from OpenAI's Codex CLI:

- Run `codex exec -s read-only -C <repo> --ephemeral -o <file> -` with a
  prompt giving Joe's requirements, the deliverable (paths or a diff), the
  constraints and any assumptions. Ask it to judge correctness,
  completeness, clarity, consistency, security where it applies, and
  needless complexity. Do not give it your own opinion of the work.
- For writing, use the press's procedure, `../BackIssues-Press/docs/REVIEW.md`.
  It keeps the humour and catches machine-written prose.
- Treat the review as expert feedback, not orders. Address valid findings,
  and say why where you disagree.
- Review again only if material changes followed. Three rounds at most
  unless Joe asks for more.
- Tell Joe about any disagreement left open.
- If Codex is unavailable or out of allowance, tell Joe. Never skip a
  review silently.
