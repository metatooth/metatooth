# Debian rather than Alpine: Bundler's parallel downloads failed DNS lookups
# under Alpine's resolver.
FROM ruby:3.3.8-slim AS base

WORKDIR /code

# Keep in step with BUNDLED WITH in Gemfile.lock.
RUN gem install bundler -v 2.6.2

# Compilers and headers needed to build the native gems.
FROM base AS toolchain

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential libpq-dev \
  && rm -rf /var/lib/apt/lists/*

FROM toolchain AS build

ENV BUNDLE_WITHOUT=development:test

COPY Gemfile Gemfile.lock ./
RUN bundle install

# All gems and the whole source, for running the specs and RuboCop.
FROM toolchain AS test

ENV RACK_ENV=test

COPY Gemfile Gemfile.lock ./
RUN bundle install

COPY . .

CMD ["bundle", "exec", "rspec"]

# Last stage, so a plain `docker build` produces it.
FROM base AS production

ENV BUNDLE_WITHOUT=development:test \
    RACK_ENV=production \
    PORT=3000

RUN apt-get update \
  && apt-get install -y --no-install-recommends libpq5 \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --create-home app

COPY --from=build /usr/local/bundle /usr/local/bundle

COPY Gemfile Gemfile.lock config.ru init.rb Rakefile ./
COPY app ./app
COPY config ./config
COPY db ./db

USER app

EXPOSE 3000

CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
