# Agent & Contributor Guide

This repository (`lachlanjc/noodles`) is undergoing a gradual, production-safe upgrade from **Rails 5.1.4 / Ruby 2.7.2 / Webpacker 4 RC / Paperclip** to **Rails 8.1.x / Ruby 3.4.x / jsbundling-rails (`esbuild`) / Propshaft / Active Storage**.

Before making any changes, read **[docs/rails-upgrade-plan.md](docs/rails-upgrade-plan.md)** in full and check open pull requests (`gh pr list --state open`).

## Non-Negotiable Guardrails

1. **Protect production data, users, and media**
   - Production runs on Railway with live Postgres data (`users`, `recipes`, `collections`, `groceries`) and existing S3 attachments in bucket `noodles-assets` (`recipes/:id/img/:style.:extension`, `collections/:id/photo.:extension`).
   - Preserve existing user sessions and Devise logins across upgrades (keep `cookies_serializer = :json` and configure cipher/key-generator rotators across Rails 5.2 and 7.0).
   - Never run destructive column or table drops (`img_*`, `photo_*`, `delayed_jobs`) in the same release that stops reading them; always verify in production first and drop in a follow-up cleanup release.
2. **Staging first, never push directly to `main`**
   - Always work on one phase per branch/PR (`upgrade/phase-<N>-<slug>`).
   - Deploy and verify each phase on a **Railway staging/preview environment** backed by a staging/cloned Postgres DB and staging S3 bucket before promoting/merging to production.
3. **Keep React pinned at `16.14.0`**
   - Do **not** upgrade `react`, `react-dom`, `draft-js`, `draft-js-plugins-editor`, `draft-js-markdown-plugin`, or `draftjs-md-converter` during the Rails upgrade. Preserve React component mounting (`webpacker-react` → lightweight `react_component` + Turbolinks mount helper in Phase 2) and all serializer prop shapes.
4. **Verify every phase with Docker tests & container boot checks**
   - Once Phase 0 (PR `#177`) is merged, run the full `bin/rails test`, `bin/rails test:system` (headless Chromium React E2E), and `production` Docker image smoke test before opening or updating any upgrade PR.
5. **Keep the shared plan up to date**
   - Every upgrade PR must update the **Phase Status Tracker** table and **Notes / Discovered Issues** in [docs/rails-upgrade-plan.md](docs/rails-upgrade-plan.md).
