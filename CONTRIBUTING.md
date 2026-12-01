# Contributing

## Branches

| Branch | Purpose |
| --- | --- |
| `main` | Stable, releasable code. Updated only by pull request from `develop`. |
| `develop` | Integration branch. Feature work is merged here first. |
| `feature/flutter-app` | Flutter app: `lib/`, `assets/`, `test/` and platform folders |
| `feature/admin-console` | React editorial console: `apps/admin/` |
| `feature/api` | Gateway and database: `services/api/`, `database/` |
| `feature/ai-service` | AI and speech service: `services/ai/`, `evaluation/` |

## Workflow

1. Update your branch before starting work:

   ```bash
   git switch feature/api
   git pull
   git merge origin/develop
   ```

2. Commit your changes and push the branch.
3. Open a pull request into `develop`.
4. When `develop` passes the checks in the [README](README.md#verification), open a pull request from `develop` into `main`.

For a separate task, branch from `develop` using `feature/<name>` or `fix/<name>`.

Never commit `.env`. Add new settings to `.env.example` without their values.
