FROM node:14-buster-slim AS node_base

FROM ruby:2.7.2-slim-buster AS base

RUN sed -i 's|deb\.debian\.org|archive.debian.org|g; s|security\.debian\.org|archive.debian.org|g; /buster-updates/d' /etc/apt/sources.list \
 && apt-get -o Acquire::Check-Valid-Until=false update -qq \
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

RUN gem install bundler -v 2.4.22 --no-document

FROM base AS build

COPY --from=node_base /usr/local/bin/node /usr/local/bin/node
COPY --from=node_base /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=node_base /opt /opt
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -sf /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && ln -sf /opt/yarn-*/bin/yarn /usr/local/bin/yarn \
 && ln -sf /opt/yarn-*/bin/yarnpkg /usr/local/bin/yarnpkg \
 && node -v && npm -v && yarn -v && yarnpkg -v

RUN apt-get -o Acquire::Check-Valid-Until=false update -qq \
 && apt-get install --no-install-recommends -y \
    build-essential \
    libpq-dev \
    git \
    python \
    zlib1g-dev \
 && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
ENV BUNDLE_WITHOUT="development:test"
RUN bundle install --jobs 4 --retry 3

COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile

COPY . .

RUN RAILS_ENV=production SECRET_KEY_BASE=dummy AWS_REGION=us-east-1 bin/rails assets:precompile \
 && RAILS_ENV=production SECRET_KEY_BASE=dummy AWS_REGION=us-east-1 bin/rails webpacker:compile

FROM build AS test

RUN apt-get -o Acquire::Check-Valid-Until=false update -qq \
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

# ExecJS runtime required at boot by autoprefixer-rails in the default Gemfile group
COPY --from=node_base /usr/local/bin/node /usr/local/bin/node
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /rails /rails

RUN rm -rf /rails/node_modules /rails/tmp/cache \
 && useradd --create-home --shell /bin/bash rails \
 && mkdir -p db log tmp public \
 && chown -R rails:rails db log tmp public

USER rails

ENV RAILS_ENV=production \
    BUNDLE_WITHOUT="development:test" \
    RAILS_SERVE_STATIC_FILES=true \
    RAILS_LOG_TO_STDOUT=true

CMD ["sh", "-c", "bin/bundle exec puma --port ${PORT:-3000} --threads ${PUMA_MIN_THREADS:-0}:${PUMA_MAX_THREADS:-5} --workers ${PUMA_WORKERS:-1} --quiet"]
