# Contributing to VisionAssist

Thanks for contributing! This guide keeps collaboration consistent across the Flutter app and the FastAPI backend.

## Workflow

1. Pick an issue and make sure it is assigned to you.
2. Branch from the latest `main`. **Never push directly to `main`.**
3. Make focused changes: one issue per branch and one pull request per issue.
4. Run the checks below, then open a pull request into `main`.

## Branch Naming

| Type | Pattern | Example |
| --- | --- | --- |
| Feature | `feat/<scope>-<short-description>` | `feat/ui-action-buttons` |
| Bug fix | `fix/<scope>-<short-description>` | `fix/api-timeout-handling` |
| Documentation | `docs/<short-description>` | `docs/contributing-guide` |

Use lowercase and hyphens. Keep the scope short (for example `ui`, `models`, `api`, `router`).

## Commit Messages

We follow [Conventional Commits](https://www.conventionalcommits.org/), matching the existing history:

```text
<type>(<optional scope>): <short imperative summary>
```

Types in use:

- `feat(...)`: new functionality
- `fix(...)`: bug fix
- `chore(...)`: tooling, dependencies, housekeeping
- `docs:` / `docs(...)`: documentation only
- `test(...)`, `refactor(...)`: as needed

Examples:

```text
feat(frontend): add accessible screen scaffold and section card
fix(api): sanitize VLM error messages
chore(frontend): remove Gradle wrapper backup file
docs: update README and API contract
```

## Testing Before You Open a PR

Run the checks for the part of the repo you changed.

**Frontend** (from `frontend/vision_assist_app`):

```bash
flutter analyze
flutter test
```

**Backend** (from `backend`, with the virtual environment activated):

```bash
python -m pytest -v
```

Do not open a PR with failing analysis or tests. If a check does not apply, mark it N/A in the PR template.

## Pull Requests

- Fill in every section of the PR template.
- Link the issue with a closing keyword, for example `Closes #10`.
- Explain what changed and why. Add screenshots for UI changes.
- If your PR depends on another open PR or issue, say so in the description.
- Do not commit secrets, `.env` files, model weights (`*.pt`), or generated outputs.
- Request a review from a teammate and address feedback with follow-up commits.
