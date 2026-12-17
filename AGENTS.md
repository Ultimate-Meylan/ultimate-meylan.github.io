# AGENTS.md

Website of the Meylan ultimate frisbee club: a public home page, plus a private area for members (calendar and documents).

- **Plan, scope and progress:** [issue #2](https://github.com/Ultimate-Meylan/ultimate-meylan.github.io/issues/2). Read it first; tick its boxes as work is completed.
- **Server tasks:** [OPERATIONS.md](OPERATIONS.md).

## Current state

The Django site is being built on the `django` branch. No Django code exists yet: start with phase 1.

The live site is still the static page in `docs/`, published by GitHub Pages from `main`. Don't edit or remove `docs/` on this branch, and don't put documentation there: it would become public web content.

## Stack

Python 3.13, Django 5.2 LTS, `uv`, SQLite, `django-allauth`, Bootstrap 5 templates, plain JS without a build step. Docker Compose with Gunicorn and Caddy in production.

## Rules

- The interface is in French; code, comments and developer docs are in English.
- This repository is public: never commit secrets, member data, the database, uploads or the server's address.
- Every member page and file download requires sign-in, with a test proving that anonymous visitors are refused.
- Accounts are created by invitation only, whatever the sign-in method.
- Create the custom `User` model before the first migration.
- Only Caddy publishes ports in Compose, because Docker's published ports bypass the server firewall.
- Stay within the v1 scope in the issue; ask before adding a feature or a dependency.

## Commands

None yet. Phase 1 adds the commands to run, test and lint here.

Keep this file and `OPERATIONS.md` short, and update them in the same change as the code they describe.
