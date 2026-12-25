FROM oven/bun:1-slim AS bun_base

FROM ruby:3.4.13-slim-bookworm AS base

RUN apt-get update -qq \
 && apt-get install --no-install-recommends -y \
    libpq5 \
    imagemagick \
    file \
    tzdata \
    curl \
    ca-certificates \
    shared-mime-info \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /rails

ENV BUNDLE_PATH=/usr/local/bundle

FROM base AS build

COPY --from=bun_base /usr/local/bin/bun /usr/local/bin/bun

RUN apt-get update -qq \
 && apt-get install --no-install-recommends -y \
    build-essential \
    libpq-dev \
    libyaml-dev \
    pkg-config \
    git \
    zlib1g-dev \
 && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
ENV BUNDLE_WITHOUT="development:test"
RUN bundle install --jobs 4 --retry 3

COPY package.json bun.lock ./
RUN bun install --frozen-lockfile
ENV SKIP_BUN_INSTALL=true

COPY . .

RUN RAILS_ENV=production SECRET_KEY_BASE=dummy AWS_REGION=us-east-1 bin/rails assets:precompile

FROM build AS test

RUN apt-get update -qq \
 && apt-get install --no-install-recommends -y \
    chromium \
    chromium-driver \
    fonts-liberation \
    libnss3 \
 && rm -rf /var/lib/apt/lists/*

ENV BUNDLE_WITHOUT="development"
RUN bundle install --jobs 4 --retry 3

ENV RAILS_ENV=test \
    CHROME_BIN=/usr/bin/chromium \
    CHROMEDRIVER_PATH=/usr/bin/chromedriver

FROM base AS production

COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /rails /rails

RUN rm -rf /rails/node_modules /rails/tmp/cache \
 && useradd --create-home --shell /bin/bash rails \
 && mkdir -p db log tmp public \
 && chown -R rails:rails db log tmp public

USER rails

ENV RAILS_ENV=production \
    RACK_ENV=production \
    BUNDLE_WITHOUT="development:test" \
    RAILS_SERVE_STATIC_FILES=true \
    RAILS_LOG_TO_STDOUT=true

CMD ["bin/start"]
