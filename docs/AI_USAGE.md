# AI usage

Claude Code wrote the first version of the C# services, the React admin, the Terraform, the scripts and these docs from `CLAUDE.md` and `SPECS.md`.

How the output was reviewed and tested:

- Every feature has a happy-path test: xUnit handler tests, `WebApplicationFactory` API tests, an integration test against the Service Bus emulator, a Playwright check of the admin. `scripts/test-all.sh` runs all of them and CI runs the same layers.
- Generated infrastructure was checked with `terraform validate` and `terraform fmt`, then applied to a real Azure subscription, smoke tested, and destroyed with a scripted check (`scripts/verify-destroyed.sh`).
- Logs and screenshots in `proof/` come from scripts, not from hand edits, and secrets are redacted by `scripts/redact.sh`.
- Decisions that departed from the spec are written down in `docs/DECISIONS.md`.
