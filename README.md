# Noodles

[![Build Status](https://travis-ci.com/lachlanjc/noodles.svg?token=Chr6z1MMbYh2FiqwBbXN&branch=master)](https://travis-ci.com/lachlanjc/noodles)

[**getnoodl.es**](https://getnoodl.es)

Made by [@lachlanjc](https://lachlanjc.me), 2014–present.

## Development

Noodles runs on **Rails 8.1**, **Ruby 3.4.13**, **Node.js 22**, **PostgreSQL**, and **Propshaft** with `esbuild` and Dart Sass (`sass`).

### Prerequisites

- **Ruby** `3.4.13`
- **Node.js** `22.x` & **Yarn** `1.x`
- **PostgreSQL** `15+`
- **ImageMagick** (for image attachment handling on `main`)
- Or **Docker** / **Docker Compose** (for running the isolated test suite and production container check)

### Local Setup

1. **Install dependencies:**

   ```bash
   bundle install
   yarn install
   ```

2. **Configure environment variables** in `.env` (loaded via `dotenv-rails`):

   - **PostgreSQL overrides** *(optional if using your local default socket/role)*: `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD` (development database: `noodles_dev`, test database: `noodles_test`)
   - **`SPLATTERED_URL`**: Fallback cover image base URL used when recipes or collections do not have an uploaded photo
   - **`AWS_ACCESS_KEY_ID`**, **`AWS_SECRET_ACCESS_KEY`**, **`AWS_REGION`**: Required for S3 image uploads and AWS SES email delivery

3. **Prepare the database:**

   ```bash
   bin/rails db:create db:schema:load
   bin/rails db:migrate # if there are pending migrations
   ```

4. **Compile CSS and JavaScript bundles:**

   ```bash
   yarn build:css && yarn build
   ```

### Running Locally

Start the development processes with:

```bash
bin/server
```

(`yarn start` and `bundle exec foreman start -f Procfile.dev` run the same Procfile setup: installing/checking dependencies and launching `yarn build --watch` + `bundle exec rails server` on `http://localhost:5100`.)

- `Procfile.dev` watches JavaScript only; re-run `yarn build:css` after editing stylesheets under `app/assets/stylesheets/`.
- Alternatively, run `bin/rails server` directly on `http://localhost:3000` after building assets.
- Format JavaScript files with:

  ```bash
  yarn fmt
  ```

### Running Tests (Docker — Recommended)

The Docker test harness (`docker-compose.test.yml`) provisions PostgreSQL 15 and headless Chromium for both unit/integration tests and React E2E system tests.

1. **Build the test image:**

   ```bash
   docker compose -f docker-compose.test.yml build test
   ```

2. **Run the full test suite (unit, integration, and Chromium E2E system tests):**

   ```bash
   docker compose -f docker-compose.test.yml run --rm test sh -c "
     bin/rails db:create db:schema:load &&
     bin/rails javascript:build css:build &&
     bin/rails test &&
     bin/rails test:system
   "
   ```

3. **Run a single test file:**

   ```bash
   docker compose -f docker-compose.test.yml run --rm test bin/rails test test/models/recipe_test.rb
   ```

4. **Tear down test containers and volumes:**

   ```bash
   docker compose -f docker-compose.test.yml down -v
   ```

### Production Docker Build & Boot Check

`Dockerfile` builds the multi-stage Railway production image (without Node in the final runtime stage) and can be smoke-tested locally:

```bash
docker build -t noodles-prod .
docker run --rm -e RAILS_ENV=production -e SECRET_KEY_BASE=dummy -e AWS_REGION=us-east-1 noodles-prod bin/rails zeitwerk:check
```
