# Noodles Gradual Rails Upgrade Plan (`5.1.4` → `8.1.x`)

This document is the shared source of truth across conversations, subagents, and contributors for upgrading `lachlanjc/noodles` gradually while protecting live production data, logged-in user sessions, S3 attachments, and React functionality on Railway.

---

## 1. Current vs. Target Stack

| Component | Baseline (`main`) | Target | Notes |
| --- | --- | --- | --- |
| **Rails** | `5.1.4` | `8.1.x` | Incremental checkpoint per minor/major release |
| **Ruby** | `2.7.2` | `3.4.x` | `2.7` → `3.1` (Phase 4) → `3.2` (Phase 5) → `3.3` (Phase 6) → `3.4` (Phase 7) |
| **Node.js** | `14.x` | `22 LTS` | Upgraded in Phase 2 alongside `jsbundling-rails` |
| **JS Bundler** | `webpacker 4.0.0.rc.2` (`@rails/webpacker ^3.5.5`) + `webpacker-react` | `jsbundling-rails` (`esbuild`) + custom mount helper | Switched in Phase 2 |
| **React & Editor** | `react 16.14.0`, `react-dom 16.14.0`, `draft-js ^0.11.7` | **Pinned at `16.14.0`** | Deferred until after Rails 8.1 upgrade |
| **Asset Pipeline** | Sprockets + `sass-rails`, `coffee-rails`, `uglifier`, `autoprefixer-rails`, `rails-assets.org` | Propshaft + `cssbundling-rails` / `dartsass-rails` + `esbuild` | Migrated in Phase 5 |
| **File Uploads** | `paperclip 5.2.1` + `aws-sdk ~> 2` (bucket `noodles-assets`) | Active Storage + `aws-sdk-s3` | Two-stage: `kt-paperclip` in Phase 3, zero-downtime Active Storage in Phase 8 |
| **Background Jobs** | `EmailMeJob` on `:delayed_job` (`delayed_job_active_record`) | Simplified `EmailMeJob` (no dedicated worker) | Simplified in Phase 7 |
| **PDF Generation** | `prawnto_2` | Direct `prawn` rendering | Replaced in Phase 4 |
| **Serializers** | `active_model_serializers` | Audited/plain Ruby serializers (preserving exact JSON shapes) | Handled in Phase 4 |
| **Deployment** | Railway Nixpacks | Multi-stage Railway `Dockerfile` | Added in Phase 0 (PR `#177`) |

---

## 2. Locked-In Architectural Decisions & Guardrails

1. **Gradual, production-deployable checkpoints**: Never jump multiple Rails major versions in one PR. Every phase ships cleanly to a Railway staging/preview environment first, then to production.
2. **React pinned at `16.14.0`**: Do not upgrade `react`, `react-dom`, `draft-js`, `draft-js-plugins-editor`, `draft-js-markdown-plugin`, `draftjs-md-converter`, `fuse.js`, or `@hackclub/icons` during the Rails upgrade. Replace `webpacker` + `webpacker-react` with `jsbundling-rails` (`esbuild`) on Node `22 LTS` plus a small `react_component` view helper and Turbolinks-aware `ReactDOM.render` / `unmountComponentAtNode` mounter so ERB templates and React props remain unchanged.
3. **Two-stage attachments migration (`kt-paperclip` → Active Storage)**:
   - Keep existing S3 keys (`recipes/:id/img/:style.:extension`, `collections/:id/photo.:extension`) in bucket `noodles-assets` and DB columns (`img_*`, `photo_*`) working across Rails 6–8.1 via `kt-paperclip` + AWS SDK v3 (`aws-sdk-s3`).
   - In Phase 8, migrate in-place to Active Storage with a three-release protocol (add tables & backfill existing S3 keys → switch reads/writes → drop legacy columns only after production soak).
4. **Simplify `EmailMeJob` (no dedicated worker)**:
   - `EmailMeJob` (`app/jobs/email_me_job.rb`, enqueued only in `app/controllers/save_controller.rb:20`) does not have an intentional background worker running on Railway.
   - Do **not** invest in running a Delayed Job worker process; simplify delivery in Phase 7 to the simplest self-contained implementation (e.g., `:async` Active Job adapter or direct AWS SES call guarded by `safely_block`) and remove `delayed_job_active_record` (dropping `delayed_jobs` only in a follow-up cleanup release).
5. **Zero-downtime session & cookie compatibility**:
   - `config/initializers/cookies_serializer.rb` already specifies `:json`.
   - When upgrading Rails `5.1` → `5.2` (AES-256-GCM authenticated encrypted cookies) and `6.1` → `7.0` (`SHA1` → `SHA256` key generator digest), configure Rails cipher/digest rotators so existing logged-in user cookies and Devise sessions keep working across deploys.
6. **Zero-downtime schema changes**:
   - Never drop columns or tables (`delayed_jobs`, `img_*`, `photo_*`, etc.) in the same deployment that stops reading them.

---

## 3. Phase Status Tracker

| Phase | Scope | Status | PR / Branch | Notes |
| --- | --- | --- | --- | --- |
| **0** | Multi-stage `Dockerfile`, Railway config, offline & React E2E tests | **Merged** | `#177` (`upgrade/phase-0-docker-and-tests`) | Zero `app/` changes; Docker test harness + Railway `Dockerfile` live on `main` |
| **1** | Rails `5.1.4` → `5.2.8.1` + pre-existing `app/` bug fixes | **Merged** | `#179` (`upgrade/phase-1-rails-5-2`) | `134` unit/integration + `6` Chromium E2E tests; AES-256-GCM cookie rotation verified |
| **2** | Replace Webpacker `4.0.0.rc.2` with `esbuild` (`jsbundling-rails` layout), Node `22 LTS` | **Merged** | `#181` (`upgrade/phase-2-esbuild-node-22`) | React pinned at `16.14.0`; `137` unit/integration + `6` Chromium E2E tests verified |
| **3** | Rails `5.2.8.1` → `6.0.6.1`, Zeitwerk readiness, `kt-paperclip`, `gem 'jsbundling-rails'` | **Merged** | `#183` (`upgrade/phase-3-rails-6-0`) | `zeitwerk:check` + `140` unit/integration + `6` Chromium E2E tests verified |
| **4** | Rails `6.0.6.1` → `6.1.7.x`, Ruby `2.7` → `3.1`, `URI.encode`, `prawnto_2` → `prawn`, AMS audit | **Merged** | `#184` (`upgrade/phase-4-rails-6-1-ruby-3-1`) | Rebased on `ruby:3.1.7-slim-bookworm`; direct `prawn` PDF + plain Ruby serializers; `142` + `6` Chromium E2E tests |
| **5** | Rails `6.1.7.x` → `7.0.8.x`, Ruby `3.2`, Propshaft + `dartsass`/`esbuild` (drop Sprockets/Coffee/`rails-assets`) | **Merged** | `#185` (`upgrade/phase-5-rails-7-0-ruby-3-2-propshaft`) | `142` unit/integration + `7` Chromium E2E tests; no `node` in production |
| **6** | Rails `7.0.8.x` → `7.1.x` → `7.2.x`, Ruby `3.3` | **Merged** | `#188` (`upgrade/phase-6-7-rails-8-1-ruby-3-4`) | Combined with Phase 7 directly to Rails `8.1.4.1` & Ruby `3.4.13` |
| **7** | Rails `7.2.x` → `8.0.x` → `8.1.x`, Ruby `3.4`, simplify `EmailMeJob` | **Merged** | `#188` (`upgrade/phase-6-7-rails-8-1-ruby-3-4`) | Rails `8.1.4.1`, Ruby `3.4.13`, `:async` `EmailMeJob` + `safely`; `delayed_jobs` table retained |
| **8** | Zero-downtime `kt-paperclip` → Active Storage migration & legacy cleanup | **In progress (Release A+B)** | `upgrade/phase-8-active-storage` | Active Storage S3 + legacy fallback + in-place backfill; Release C column drops follow soak |

---

## 4. Detailed Phase Roadmap

### Phase 0 — Build/Deploy Foundation & Test Safety Net (`PR #177`)
- **Status**: Complete locally (`#177`, branch `upgrade/phase-0-docker-and-tests`), pending Railway staging verification and merge to `main`.
- **What was built**:
  - Multi-stage `Dockerfile` (`node:14-buster-slim` + `ruby:2.7.2-slim-buster`, Debian Buster archive apt sources, Bundler `2.4.22`, Sprockets + Webpacker precompile, headless Chromium `test` stage, slim `production` stage including `/usr/local/bin/node` for `ExecJS` required at boot by `autoprefixer-rails`).
  - `railway.json` configured for `"builder": "DOCKERFILE"` (`Dockerfile`) and explicit Puma start command.
  - `docker-compose.test.yml` (Postgres `15-alpine` + `test` container with `shm_size: '1gb'`) and ERB-guarded `config/database.yml`.
  - `:test` gems (`capybara`, `selenium-webdriver`, `webmock`) added conservatively without altering any production gem versions.
  - Offline `WebMock` scraper fixtures (`test/fixtures/files/scrapers/`), expanded model/serializer/controller/helper/integration tests (`132 runs, 555 assertions`), and headless Chromium React E2E tests (`test/system/react_rendering_test.rb`, `6 runs, 67 assertions`).
- **Exit gate**: Verify on Railway staging, confirm all features smoke-test cleanly, merge `#177` to `main`, and deploy to production before starting Phase 1.

### Phase 1 — Rails `5.1.4` → `5.2.8.1` + Pre-Existing `app/` Bug Fixes (Ruby `2.7.2`)
- **Scope**:
  - Bump `rails` from `5.1.4` to `~> 5.2.8.1`.
  - Run `bin/rails app:update` carefully (preserve `config/database.yml`, `config/secrets.yml`, and existing routes/initializers), review `config/initializers/new_framework_defaults_5_2.rb`, and configure cookie cipher rotation so existing Rails `5.1` sessions remain readable alongside AES-256-GCM.
  - Remove unused `actionpack-page_caching` and `actionpack-action_caching` (`caches_page` is already commented out in `app/controllers/pages_controller.rb:5`).
  - Fix the pre-existing `app/` bugs surfaced in Phase 0 (see Section 5) and add regression tests for each.
- **Exit gate**: All Docker unit/integration + headless Chromium React E2E tests pass; production image boots cleanly; Railway staging & production verified (specifically existing logged-in sessions staying valid).

### Phase 2 — Replace Webpacker `4.0.0.rc.2` with `jsbundling-rails` (`esbuild`) on Node `22 LTS`
- **Scope**:
  - Upgrade `Dockerfile` `node_base` from `node:14-buster-slim` to `node:22-slim`.
  - Add `jsbundling-rails` + `esbuild` (configured to output compiled packs to `app/assets/builds/` via `package.json` `"build"` script).
  - Remove `webpacker`, `webpacker-react`, `@rails/webpacker`, `webpack-dev-server`, `webpack-merge`, `babel-loader`, `rails-erb-loader`, and `@babel/*` packages; delete `config/webpack/` and `config/webpacker.yml`.
  - **Keep pinned**: `react` (`16.14.0`), `react-dom` (`16.14.0`), `prop-types`, `draft-js`, `draft-js-markdown-plugin`, `draft-js-plugins-editor`, `draftjs-md-converter`, `fuse.js`, `lodash`, `@hackclub/icons`.
  - Replace `webpacker-react` with a small custom `react_component` Rails helper + Turbolinks-aware `ReactDOM.render` / `unmountComponentAtNode` mounter in `app/javascript/` (`turbolinks:load` mount + `turbolinks:before-cache` cleanup) so all existing `<%= react_component ... %>` views work unchanged.
- **Exit gate**: All 6 Chromium React E2E tests (`RecipesHome` search & `/` shortcut, blank slate, Draft.js `Composer`, `Icon` + cook mode + Turbolinks exit, `CollectionPage` modal + share, `Groceries` list/autocomplete/create/complete/delete/past) pass with zero `SEVERE` console errors; verify compiled bundle in production Docker image, Railway staging, and production.
- **Discovered notes**:
  - `jsbundling-rails` `1.x` requires `railties >= 6.0.0`, so `lib/tasks/javascript_build.rake` shims `javascript:build` (`assets:precompile` + `test:prepare`) until Phase 3 replaces it with `gem 'jsbundling-rails'`.
  - Rails `5.2`'s `yarn:install` task runs `NODE_ENV=production` during `assets:precompile`, so `esbuild` is kept in `dependencies` in `package.json` (while `/rails/node_modules` is still deleted in the `production` Docker stage).
  - `config/environments/production.rb` uses `esbuild_aware_compressor` to skip `Uglifier 4.2.0` on `/* esbuild-bundle */` bundles while still uglifying legacy Sprockets JS.
  - `esbuild.config.js` defines `process.env.NODE_ENV="production"` in both `test` and `production` (matching Webpacker 4's test behavior) while keeping `minify: false` in `test` and `development`.

### Phase 3 — Rails `5.2.8.1` → `6.0.6.1`, Zeitwerk Readiness & `kt-paperclip` (Ruby `2.7.x`)
- **Scope**:
  - Upgrade `rails` to `~> 6.0.6.1`.
  - Replace `paperclip 5.2.1` + `aws-sdk ~> 2` with `kt-paperclip` + `aws-sdk-s3` (`~> 1`) + `aws-sdk-ses` (`~> 1`), preserving exact S3 path templates (`recipes/:id/img/:style.:extension`, `collections/:id/photo.:extension`) and bucket `noodles-assets`.
  - Upgrade `pg` (`~> 1.2+`), `devise`, and `puma` to Rails 6-compatible versions.
  - Fix autoload naming/paths before enabling Zeitwerk (`app/helpers/explore/{allrecipes,epicurious,nyt}.rb`, `app/concerns/shareable.rb`, etc.) and verify `RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails zeitwerk:check`.
  - Review and selectively enable `new_framework_defaults_6_0.rb`.
- **Exit gate**: `zeitwerk:check`, full Docker tests, production image boot, and Railway staging S3 image upload + existing image display all pass.
- **Discovered notes**:
  - `require 'logger'` added to `config/boot.rb` for `concurrent-ruby >= 1.3.5` (pulled in by `aws-sdk-rails ~> 3.13`).
  - `aws-sdk-rails ~> 3.13` registers ActionMailer delivery method `:ses` (replacing v1's `:aws_sdk`), updated in `production.rb` and `development.rb`.
  - `kt-paperclip ~> 8.0` + `aws-sdk-s3 ~> 1` replaces `paperclip 5.2.1` + `aws-sdk ~> 2`, dropping `mimemagic`/`cocaine` in favor of `marcel`/`terrapin` while keeping identical `//s3.amazonaws.com/noodles-assets/...` URLs.
  - `sprockets` pinned to `~> 3.7` until Phase 5 Propshaft migration; `SKIP_YARN_INSTALL=true` set in `Dockerfile` build/test stages for `jsbundling-rails`.
  - Enabled `config.load_defaults 6.0` directly in `config/application.rb` (no `new_framework_defaults_6_0.rb` file) with a temporary `config.action_dispatch.use_cookies_with_metadata = false` override so rollback to Rails `5.2` remains session-compatible until Phase 4.
  - `Explore` scrapers moved to `app/services/explore/*_search_scraper.rb` (`Explore::*SearchScraper`), `Shareable` moved to `app/models/concerns/shareable.rb`, and `application_controller_renderer.rb` wrapped in `ActiveSupport::Reloader.to_prepare` for Zeitwerk.
  - `delayed_job` pinned to `~> 4.1.13` because `4.2.0` introduces `ActiveJob::QueueAdapters::AbstractAdapter` (Rails `7.2+`).

### Phase 4 — Rails `6.0.6.1` → `6.1.7.x` & Ruby `2.7` → `3.1` + Legacy Gem Modernization
- **Scope**:
  - Upgrade Ruby in `Gemfile` / `Dockerfile` (`2.7.2` → `3.0` → `3.1`, rebasing from Debian Buster to Debian Bookworm) and upgrade `rails` to `~> 6.1.7.x`.
  - Replace Ruby 3-removed `URI.encode` / `URI.escape` calls (`app/helpers/explore/nyt.rb:7`, `app/helpers/explore/epicurious.rb:7`, plus any others) and fix Ruby 3 keyword-argument separation warnings.
  - Replace unmaintained `prawnto_2` with direct `prawn` rendering for `app/views/recipes/show.pdf.prawn` (`RecipesController#show` `.pdf` format verified by `test/integration/recipes_and_pdf_test.rb`).
  - Audit/replace `active_model_serializers` if it blocks Rails 7+ (using plain Ruby serializer classes keeping the exact attribute contract verified by `test/serializers/serializers_test.rb`), and verify `hangry`, `ingreedy`, `mechanize`, `html_to_plain_text`, `redcarpet` on Ruby `3.1`.
- **Exit gate**: Full Docker test suite (including PDF + scraper + serializer + React E2E tests), staging, and production verified.
- **Discovered notes**:
  - Rebased `Dockerfile` from `ruby:2.7.2-slim-buster` (removing Buster `archive.debian.org` workaround) to `ruby:3.1.7-slim-bookworm`.
  - Upgraded `coffee-rails` to `~> 5.0` (single-arity template handlers removed in Rails `6.1`).
  - Replaced `prawnto_2` + `show.pdf.prawn` with `prawn` (`~> 2.5`, declaring `matrix` for Ruby `3.1+`) + `RecipePdf` (`app/services/recipe_pdf.rb`).
  - Updated `net-http-persistent` (`4.0.x`) for Ruby `3.1` compatibility (`3.1.0` required `ruby ~> 2.1`).
  - Updated `autoprefixer-rails` (`~> 10.4`, locked at `10.6.1.0`) because `9.4.3` invoked `ExecJS.runtime.eval('process.version')`, which raises `TypeError` under `execjs >= 2.8` (`2.10.2`).
  - Replaced `active_model_serializers` with plain Ruby `BaseSerializer` (preserving exact JSON key/type contracts and caching).
  - Upgraded `capybara` (`~> 3.40`) and `selenium-webdriver` (`~> 4.24`) for Bookworm Chromium + Ruby `3.1` (`test/application_system_test_case.rb`).
  - Switched `config/application.rb` to `config.load_defaults 6.1` (enabling `use_cookies_with_metadata` now that Rails `6.0` is soaked in production).
  - Pinned `json` (`~> 2.6`, locked at `2.21.2`) because `execjs 2.10.2` resolved `json 3.2.0`, which removed the `quirks_mode:` keyword argument still passed by `activesupport 6.1.7.10`.
  - Added minimal `config/storage.yml` (`test`/`local` Disk services) required by Rails `6.1` `ActiveStorage::Blob` eager-loading during `zeitwerk:check`/production boot (Active Storage remains unused until Phase 8).
  - Replaced deprecated `config.action_view.raise_on_missing_translations` with `config.i18n.raise_on_missing_translations` in `config/environments/{development,test}.rb`.

### Phase 5 — Rails `6.1.7.x` → `7.0.8.x`, Ruby `3.2` & Asset Pipeline Modernization (Propshaft)
- **Scope**:
  - Upgrade Ruby → `3.2` and `rails` → `~> 7.0.8.x`.
  - Configure `SHA1` → `SHA256` `key_generator_hash_digest_class` rotator in an initializer so existing encrypted/signed cookies and Devise sessions stay valid.
  - Retire Sprockets, `coffee-rails`, `jquery-rails`, `uglifier`, `sass-rails`, `autoprefixer-rails`, and the four `rails-assets.org` gems (`rails-assets-clipboard`, `rails-assets-imagesloaded`, `rails-assets-lodash`, `rails-assets-masonry`):
    - Migrate `app/assets/javascripts/*.coffee` to JS modules built via `esbuild` alongside npm packages (`jquery`, `clipboard`, `imagesloaded`, `masonry-layout`, `lodash`, plus `jquery-ujs` or native Rails UJS).
    - Compile SCSS via `cssbundling-rails` / `dartsass-rails`.
    - Serve digested assets via `propshaft` (eliminating `rails-assets.org` dependency and removing `/usr/local/bin/node` from the `production` stage of `Dockerfile` once `ExecJS` is removed).
- **Exit gate**: Full Docker test suite + headless Chromium tests (confirming jQuery/Turbolinks/Masonry/Clipboard/Modals + React still work), staging, and production verified.
- **Discovered notes**:
  - Upgraded Ruby to `3.2.11` (`ruby:3.2.11-slim-bookworm`) and Rails to `~> 7.0.10` with `config.load_defaults 7.0` in `config/application.rb`, removing `/usr/local/bin/node` from the `production` stage of `Dockerfile`.
  - Upgraded `redcarpet` to `~> 3.6` (`3.6.1`, for Ruby `3.2` taint removal) and removed the Phase 4 `json ~> 2.6` pin (`activesupport 7.0.10` no longer requires `quirks_mode:`).
  - Intentionally omitted `cookie_rotator.rb` per owner decision (`SHA1` pre-7.0 session cookies fail closed to signed-out so users sign back in cleanly).
  - Replaced Sprockets, `coffee-rails`, `jquery-rails`, `sass-rails`, `autoprefixer-rails`, `uglifier`, and all four `rails-assets.org` gems with `propshaft (~> 1.3)`, `cssbundling-rails (~> 1.4)`, `sass.config.js` (`sass` Dart Sass compiling `application`, `home`, and `embed` into `app/assets/builds/`), and multi-entrypoint `esbuild.config.js` (`application`, `components`, `home`, `explore`).
  - Ported `app/assets/javascripts/*.coffee` to ES modules under `app/javascript/`, replacing `jquery_ujs` with `@rails/ujs` (`Rails.start()`, `Rails.fire(form, 'submit')` for remote collection checkboxes, and a `$.ajaxPrefilter` `X-CSRF-Token` bridge for `$.ajax`/`$.post` calls) while keeping `turbolinks` `5.2` server redirection + npm `turbolinks`.
  - Removed unused `fonts.scss` (and `elena-web-*` fonts) and `email.scss`; converted remaining `.scss.erb` stylesheets to plain `.scss` with relative `url(...)` paths for Propshaft digest rewriting, replaced deprecated Dart Sass `/` division with `* 0.5` / `calc(...)`, updated deprecated `.to_s(:short/:rfc822)` to `.to_fs(...)`, and excluded raw `app/assets/stylesheets` and `Turbolinks::Source.asset_path` in `config/initializers/assets.rb`.
  - Pinned `minitest` to `~> 5.1` (`5.27.0`) in `:test` because Rails `7.0.10`'s `LineFiltering#run` is incompatible with `minitest 6.x`.

### Phase 6 — Rails `7.0.8.x` → `7.1.x` → `7.2.x` & Ruby `3.3`
- **Scope**:
  - Step cleanly through `7.1.x` and `7.2.x` on Ruby `3.3` (`new_framework_defaults_7_1.rb` / `7_2.rb` applied incrementally).
  - Verify Devise, `kt-paperclip`, Postgres compatibility, and Puma health on staging before each production deploy.
- **Discovered notes**:
  - Executed together with Phase 7 directly to Ruby `3.4.13` (`ruby:3.4.13-slim-bookworm`) and Rails `~> 8.1.4.1` (`config.load_defaults 8.1` in `config/application.rb`, enabling YJIT in production).
  - Upgraded `devise` (`~> 5.0` / `5.0.4`) and `puma` (`~> 7.2` / `7.2.1`); replaced `aws-sdk-rails` with `aws-actionmailer-ses` (`~> 1.2` / `1.2.0`) so ActionMailer continues using `:ses` (`Aws::ActionMailer::SES::Mailer`) without pulling DynamoDB/SQS gems.
  - Updated environment configs for Rails `7.1`–`8.1`: `config.enable_reloading` replacing `config.cache_classes`, `config.action_dispatch.show_exceptions = :none` in `test.rb`, `config.active_support.report_deprecations = false` in `production.rb`, removed deprecated `config/secrets.yml`, replaced `OpenStruct` with `Data.define(:type)` in `AnalyticsController`, and removed the `minitest ~> 5.1` pin (`Rails::LineFiltering::MT6` natively supports Minitest `6.x`).

### Phase 7 — Rails `7.2.x` → `8.0.x` → `8.1.x`, Ruby `3.4` & Simplify `EmailMeJob`
- **Scope**:
  - Upgrade Ruby → `3.4` and step Rails `7.2` → `8.0` → `8.1.x`.
  - Simplify `EmailMeJob` (`app/jobs/email_me_job.rb`, called at `app/controllers/save_controller.rb:20`) to a simple self-contained path (e.g., `:async` Active Job adapter or synchronous SES delivery wrapped in `safely_block`) and remove `delayed_job_active_record` + `config/initializers/delayed_job_config.rb`.
  - Keep the `delayed_jobs` table intact during this release; drop it in Phase 8 cleanup after confirming production stability.
- **Discovered notes**:
  - Simplified `EmailMeJob` (`app/jobs/email_me_job.rb`) to run on Rails' default `:async` Active Job adapter with `safely { ... }` around `Aws::SES::Client#send_email`, added unit coverage in `test/jobs/email_me_job_test.rb`, and removed `delayed_job`, `delayed_job_active_record`, `config/initializers/delayed_job_config.rb`, and `bin/delayed_job`.
  - Retained the `delayed_jobs` table in `db/schema.rb` until Phase 8 cleanup.

### Phase 8 — Zero-Downtime `kt-paperclip` → Active Storage Migration
- **Release A (Schema + Backfill)**:
  - Add Active Storage migrations (`active_storage_blobs`, `active_storage_attachments`, `active_storage_variant_records`) and configure `config/storage.yml` S3 service targeting bucket `noodles-assets`.
  - Run an idempotent backfill rake task creating `ActiveStorage::Blob` and `ActiveStorage::Attachment` rows referencing existing Paperclip S3 keys (`recipes/:id/img/original.:ext`, `collections/:id/photo.:ext`) without re-uploading or deleting files.
- **Release B (Dual-read / Switch writes)**:
  - Attach `has_one_attached :img` on `Recipe` and `has_one_attached :photo` on `Collection` (preserving 5 MB / 25 MB subscriber validations and fallback S3 URLs while cutting over).
  - Verify existing production photos, new uploads, deletes, and public share pages on Railway staging and production.
- **Release C (Post-soak cleanup)**:
  - Remove `AttachableImage` legacy Paperclip URL fallback and `ActiveStoragePaperclipBackfill` / `active_storage:backfill_from_paperclip`; add a cleanup migration dropping legacy `img_*` / `photo_*` columns and the `delayed_jobs` table.
- **Discovered notes**:
  - Combined Releases A & B behind `AttachableImage` (`app/models/concerns/attachable_image.rb`): new uploads write to Active Storage (`has_one_attached`), reads prefer persisted Active Storage blobs (`rails_blob_path` / `rails_blob_url`), and un-backfilled records transparently fall back to legacy S3 URLs (`https://s3.amazonaws.com/<bucket>/<key>`) without touching existing Paperclip columns.
  - Added `20261207120000_create_active_storage_tables.rb` (`active_storage_blobs`, `active_storage_attachments`, `active_storage_variant_records`) without dropping any columns or tables, and configured `config/storage.yml` `:amazon` / `:amazon_dev` S3 services with `AWS_S3_BUCKET` override support (`public: false` so uploads work with ACL-disabled buckets).
  - Set `config.active_storage.variant_processor = :disabled` in `config/application.rb`, silencing the Rails 8.1 `image_processing` warning, and removed `kt-paperclip` from `Gemfile` and `imagemagick` / `file` from `Dockerfile` base stage.
  - Added idempotent in-place backfill `ActiveStoragePaperclipBackfill` (`bin/rails active_storage:backfill_from_paperclip`, supporting `DRY_RUN=1`) using S3 `HeadObject` metadata and pre-marking `identified`/`analyzed` so existing S3 keys are registered with zero re-uploads.
  - Fixed `Shareable#generate_shared_id` to assign `shared_id` in memory `before_validation` rather than calling `update_attribute` (which previously persisted unvalidated records and cleared Active Storage `attachment_changes` on create).

---

## 5. Known Pre-Existing `app/` Bugs Surfaced in Phase 0 (Fix in Phase 1)

1. **`app/views/collections/share.html.erb:18-21`**: Sets `@description` when `@collection.description.blank?`, then falls back to `@description || @recipe.description`, raising `NoMethodError` whenever `@collection.description` is present.
2. **`app/concerns/shareable.rb:33-35`**: `publisher_is_subscriber?` calls `user.subscriber?` without guarding `nil` `user` (triggered by Paperclip `AttachmentSizeValidator` when `user` is unset).
3. **`app/models/collection.rb:14-17`**: Both `AttachmentSizeValidator` rules use `if: :publisher_is_subscriber?`, skipping the 5 MB limit for non-subscribers (`Recipe` uses `unless:` / `if:`).
4. **`app/models/grocery.rb:9-15`**: `completed?` returns `completed_at.blank?`, which is inverted relative to `Grocery.active` (`completed_at IS NULL`) and `Grocery.past` (`completed_at IS NOT NULL`).
5. **`app/assets/javascripts/application.coffee:9-182`**: Registers delegated `$(document).on` handlers inside `$(document).on 'turbolinks:load'`, stacking duplicate handlers on Turbolinks navigation.
6. **`app/javascript/components/GroceriesForm.js:63`**: Passes `onSubmit={N.track('add-grocery', { name })}` (executes during render instead of on submit).
7. **`app/javascript/components/GroceriesCheckbox.js:32-46` & `app/controllers/groceries_controller.rb:30-37`**: `handleClick` reads `this.state.completedAt` right after `this.setState(...)` (only works in React 16 because `this.checkbox.onclick` is a native DOM listener bypassing synthetic event batching — will break under React 18 automatic batching), and `GroceriesController#update` calls `redirect_to groceries_url` on XHR `PATCH`, causing Turbolinks to reload `/groceries`.
8. **`app/helpers/explore/nyt.rb:7` & `app/helpers/explore/epicurious.rb:7`**: Uses `URI.encode` (removed in Ruby 3.0) and non-Zeitwerk file/constant organization under `app/helpers/explore/`.

---

## 6. Verification & Railway Staging Checklists

*(Available on any branch containing Phase 0 changes once PR `#177` is merged.)*

### Docker Test Suite (Unit, Integration & Headless Chromium React E2E)
```bash
docker compose -f docker-compose.test.yml run --rm test sh -c "
  rm -rf tmp/screenshots app/assets/builds/*.js app/assets/builds/*.js.map app/assets/builds/*.css app/assets/builds/*.css.map &&
  bin/rails db:create db:schema:load &&
  bin/rails javascript:build css:build &&
  bin/rails test &&
  bin/rails test:system
"
```

### Production Docker Image Smoke Test
```bash
docker build -t noodles-prod-check . &&
docker run --rm -e RAILS_ENV=production -e SECRET_KEY_BASE=dummy -e AWS_REGION=us-east-1 noodles-prod-check sh -c '
  bin/bundle exec puma --version &&
  bin/rails runner "puts \"Rails #{Rails.version} on Ruby #{RUBY_VERSION} booted OK\""
'
```

### Railway Staging Checklist (Required Before Merging/Deploying to Production)
- [ ] Deploy the phase branch to a **Railway staging/PR service** wired to a **cloned/staging Postgres DB** and staging S3 bucket/env vars (`SECRET_KEY_BASE`, `AWS_*`, `SPLATTERED_URL`).
- [ ] Confirm Dockerfile build succeeds cleanly and Puma boots with zero runtime/asset errors in Railway logs.
- [ ] Smoke-test in browser: `/` landing page, user sign-in (and existing session persistence across upgrade steps), `/recipes` React list + live search + `/` shortcut, recipe edit (Draft.js + S3 photo upload/display), PDF export (`/recipes/:id.pdf`), `/collections` modal + public `/c/:shared_id` share link, and `/groceries` + `/groceries/past`.

---

## 7. Multi-Conversation Handoff Protocol

1. On starting any new conversation or spawning subagents, read `AGENTS.md` and `docs/rails-upgrade-plan.md`, and run `gh pr list --state open` to see active upgrade PRs.
2. Keep each phase isolated in its own branch (`upgrade/phase-<N>-<slug>`) and PR targeting `main`.
3. Update Section 3 (**Phase Status Tracker**) and Section 5/notes in `docs/rails-upgrade-plan.md` inside each phase's PR before merging.
