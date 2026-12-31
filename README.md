# I ♥ Quotes

A collection of quotes, fortunes, anecdotes and quips, mostly from the Unix `fortune` files, with tags,
"hearts", and a small public API for random quotes. Rails 8.1, Ruby 3.4, PostgreSQL.

## Setup

You need Ruby (see `.ruby-version`) and a PostgreSQL server. If you don't have one handy:

    podman run -d --name iheartquotes-pg -e POSTGRES_PASSWORD=postgres \
      -p 127.0.0.1:5432:5432 -v iheartquotes-pgdata:/var/lib/postgresql docker.io/library/postgres:18

(`docker` works the same way.) Point Rails at it with the standard libpq variables, then set up:

    export PGHOST=127.0.0.1 PGUSER=postgres PGPASSWORD=postgres
    bin/setup          # installs gems, creates the databases, loads the ~56,000 original quotes
    bin/dev            # http://localhost:3000
    bin/rails test

## Data model

- `quotes`: `slug` (URL name), `body`, `source` (e.g. `calvin`), `genre`, `author`, `submitter`,
  `line_count`, `character_count`, and `score` (a cache of its hearts).
- `tags` and `taggings`: quotes have many tags. Every quote is tagged with its source.
- `hearts`: one per visitor per quote.

## URLs

| | |
|---|---|
| `/` | categories and a random short quote |
| `/quotes` | top quotes, by hearts |
| `/quotes/:slug` | a quote (numeric ids from the old site also work) |
| `/quotes/random(/:tag)` | redirects to a random quote, optionally within a tag |
| `/tags`, `/tags/:name` | tag directory and quotes by tag |
| `/api`, `/api/1.0/random` | API docs and the random-quote API (text, json, js, html) |
| `/fortune/...` | redirects from the site's old URLs, when quotes were "fortunes" |

## Adding quotes

Load a Unix fortune file (quotes separated by lines containing only `%`). The file name becomes the source tag:

    bin/rails "quotes:import_fortune_file[path/to/startrek]"

`bin/rails quotes:import_legacy` re-imports the 2006 MySQL dump in `db/legacy/` into an empty database.
That is what `db:seed` does.
