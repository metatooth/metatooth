# api.metatooth.com

> A Sinatra.rb project

## Getting Started

### Prerequisites

#### Ubuntu 22.04

```
$ sudo apt-get update
$ sudo apt-get install libpq-dev libxml2-dev postgresql postgresql-server-dev-14 ruby-bundler ruby-dev
```

### get code & install dependencies

```bash
$ git clone https://github.com/metatooth/api.git
$ cd api
$ bundle config set --local path 'vendor/bundle'
$ bundle install
```

### Docker Compose

Runs the API, PostgreSQL and [Mailpit](https://mailpit.axllent.org), with no
local Ruby or PostgreSQL needed. For development only.

```bash
$ docker compose up --build -d
$ docker compose exec api bundle exec rake admin:generate_key   # prints id:key
```

The API is at http://localhost:9393. Send the key as
`Authorization: Metaspace-Token api_key=<id>:<key>`. Outgoing e-mail is not
delivered; read it at http://localhost:8025.

The source is copied into the image, so run `docker compose up --build -d`
again after changing code.

Run the specs and RuboCop against a throwaway database:

```bash
$ docker compose --profile test run --rm --build test
$ docker compose --profile test run --rm test bundle exec rubocop
$ docker compose --profile test down
```

`db/setup.sql` is loaded only when the database volume is empty. To start over
(this deletes the local data), run `docker compose down -v`.

### initialize database & environment variables

#### Option 1: Docker

```bash
$ docker run -d --name metatooth-pg \
    -e POSTGRES_USER=metatooth -e POSTGRES_PASSWORD=metatooth \
    -e POSTGRES_DB=metatooth_development \
    -p 5432:5432 postgres:15
$ echo "DATABASE_URL=postgres://metatooth:metatooth@localhost/metatooth_development" > .env
```

Check that it is ready with `pg_isready -h localhost`. The database starts
empty; load the schema before starting the server:

```bash
$ docker exec -i metatooth-pg psql -U metatooth -d metatooth_development < db/setup.sql
```

#### Option 2: local PostgreSQL

```bash
$ sudo -u postgres psql
postgres=# create database metaspace_development;
CREATE DATABASE
postgres=# create user metaspace with password 'metaspace';
CREATE ROLE
postgres=# grant all privileges on database metaspace_development to metaspace;
GRANT
postgres=# \q
$ echo "DATABASE_URL=postgres://metaspace:metaspace@localhost/metaspace_development" > .env
```

### running the specs

The suite truncates every table, so it refuses to run without an explicit
test database whose name ends in `_test`:

```bash
$ createdb metatooth_test
$ psql -d metatooth_test < db/setup.sql
$ TEST_DATABASE_URL=postgres://metatooth:metatooth@localhost/metatooth_test bundle exec rspec
```

### e-mail settings (optional)

| Variable         | Default                     | Purpose                                                                   |
| ---------------- | --------------------------- | ------------------------------------------------------------------------- |
| `PUBLIC_API_URL` | `https://api.metatooth.com` | Origin used for links in confirmation, password-reset and product e-mails |
| `MAIL_FROM`      | `noreply@metatooth.com`     | Sender address                                                            |
| `SMTP_HOST`      | (empty)                     | SMTP server. Empty leaves Pony's default delivery                         |
| `SMTP_PORT`      | `25`                        | SMTP port, used with `SMTP_HOST`                                          |
| `SMTP_USER`      | (empty)                     | SMTP login. When set, log in over STARTTLS                                |
| `SMTP_PASSWORD`  | (empty)                     | SMTP password, required with `SMTP_USER`                                  |

For local development set `PUBLIC_API_URL=http://localhost:9393` in `.env`.

### password-reset redirects

| Variable                   | Default | Purpose                                                                                                                                                                                                                                                                             |
| -------------------------- | ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `TRUSTED_REDIRECT_ORIGINS` | (empty) | Comma-separated origins (`https://app.metatooth.com,http://localhost:3000`) that `reset_password_redirect_url` may point at. The reset token is appended to this URL, so anything else is rejected with 422. Empty trusts nothing, so password resets are disabled until it is set. |

### serve with hot reload at localhost:9393

```
bundle exec foreman run shotgun
```

### Pull a copy from Heroku

```bash
$ sudo -u postgres psql
postgres=# alter user metaspace createdb;
ALTER ROLE
postgres=# drop database metaspace_development;
DROP DATABASE
postgres=# \q
$ heroku pg:pull SOURCE postgres://metaspace@localhost/metaspace_development
```

## Deployment

`deploy/` puts the API at https://api.metatooth.com: nginx on the balancer, the
container on the app server and PostgreSQL on the database server. Copy
`deploy/ansible/inventory.sample`, fill it in and keep it out of this repo.

```bash
$ cd deploy
$ export ANSIBLE_INVENTORY=/path/to/inventory
$ make database   # role, database, schema and nightly backup
$ make certs      # TLS certificate, needed before the first deploy
$ make deploy     # build the image locally, ship it and configure nginx
```

`make deploy` deploys the working tree; set `METATOOTH_API_BRANCH` to deploy a
branch or tag instead. Create a client API key on the app server:

```bash
$ cd ~/metatooth-api && sudo docker compose exec api bundle exec rake admin:generate_key
```

`make database` loads `db/setup.sql`, which creates what is missing but does not
alter existing tables. Backups stay on the database server, in
`/var/backups/metatooth-api`, for 14 days.

## License

Copyright 2020 Metatooth LLC

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
