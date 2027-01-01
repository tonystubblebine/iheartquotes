# I ♥ Quotes

A collection of quotes, fortunes, anecdotes and quips, mostly from the Unix `fortune` files, with tags,
"hearts", and a small public API for random quotes. Rails 8.1, Ruby 3.4, PostgreSQL.

## Setup

You need Ruby (see `.ruby-version`) and a PostgreSQL server with the [pgvector](https://github.com/pgvector/pgvector) extension. If you don't have one handy:

    podman run -d --name iheartquotes-pg -e POSTGRES_PASSWORD=postgres \
      -p 127.0.0.1:5432:5432 -v iheartquotes-pgdata:/var/lib/postgresql docker.io/pgvector/pgvector:pg18

(`docker` works the same way.) Development and test connect to `127.0.0.1` as `postgres`/`postgres` by
default; set `PGHOST`, `PGUSER` and `PGPASSWORD` to point somewhere else. Then:

    bin/setup          # installs gems, creates the databases, loads the ~56,000 original quotes
    bin/dev            # http://localhost:3000
    bin/rails test

## Data model

- `quotes`: `slug` (URL name), `body`, `source` (e.g. `calvin`), `genre`, `author`, `submitter`,
  `line_count`, `character_count`, and `score` (a cache of its hearts).
- `tags` and `taggings`: quotes have many tags. Every quote is tagged with its source.
- `hearts`: one per visitor per quote.
- `quotes.embedding`: a 256-dimension half-precision pgvector column, queried through the `neighbor` gem (`quote.similar`).

## Embeddings ("More like this")

Each quote can have a [Voyage AI](https://www.voyageai.com) embedding (`voyage-4-lite`, 256 dimensions, stored at half
precision as a pgvector `halfvec`: about 0.5 KB per quote). Quote pages show the five nearest quotes (copies of the same
quote are collapsed) once embeddings exist.

    export VOYAGE_API_KEY=...
    bin/rails quotes:embed                # embeds quotes that don't have one yet; safe to re-run
    bin/rails quotes:index_embeddings     # builds the HNSW index, needed for fast searches on a big collection

The vector index makes every write to a quote slower, so for a big embedding run: `quotes:drop_embedding_index`, then
`quotes:embed`, then `quotes:index_embeddings`. Without the index, searches scan every vector, so set `SIMILAR_QUOTES=off`
to hide "More like this" until it is rebuilt. `VoyageClient::DIMENSIONS` and the column size must match. Changing models or
dimensions means re-embedding everything; the model is recorded per quote (`embedding_model`).

## Importing quotes from a Google Sheet

Quotes can carry a citation (`citation_title` and `citation_url`), shown on their pages as "From <title>".
`bin/import-quotes` loads them from a Google Sheet shared as "Anyone with the link", with columns `Passage`,
`Story` (the citation title) and `URL`. The sheet's address is kept out of the repo:

    QUOTES_SHEET=<sheet url or id> bin/import-quotes      # local database
    bin/import-quotes --file quotes.csv                   # or from a CSV file
    fly secrets set QUOTES_SHEET=<sheet url> -a iheartquotes   # once, for production
    bin/import-quotes --production                        # runs the import on Fly

It is safe to re-run as the sheet grows: new quotes are added, existing ones get their citation updated, and
duplicates are skipped. New quotes are tagged `coachtony` (`--source NAME` to change that), and are embedded
automatically when `VOYAGE_API_KEY` is set.

## Importing from Wikiquote

`bin/import-wikiquote` imports quotes from [Wikiquote's database dump](https://dumps.wikimedia.org/enwikiquote/latest/)
(about 757,000 quotes). Each quote's category is its author where that can be worked out (from the person's own page, or
from a link or name in the quote's source line), otherwise the page it came from. A source line becomes the citation
(`citation_title`, and `citation_url` when it contains a link), and `attribution_name`/`attribution_url` credit the Wikiquote
page. Permalink pages show that credit and a CC BY-SA 4.0 licence note, as the licence requires. Quotes already on the site
are skipped, so it is safe to re-run.

    bin/import-wikiquote --dry-run               # count first
    bin/import-wikiquote                         # local database
    bin/import-wikiquote --production            # on Fly, in the background; --production --status for progress

## URLs

| | |
|---|---|
| `/` | categories and a random short quote |
| `/quotes/:slug` | a quote (numeric ids from the old site also work) |
| `/quotes/random(/:tag)` | redirects to a random quote, optionally within a tag |
| `/tags/:name` | a category (an author or topic) and its quotes |
| `/search?q=` | search: exact category matches first, then up to 100 quotes containing the words |
| `/api`, `/api/1.0/random` | API docs and the random-quote API (text, json, js, html) |
| `/fortune/...` | redirects from the site's old URLs, when quotes were "fortunes" |

## Adding quotes

Load a Unix fortune file (quotes separated by lines containing only `%`). The file name becomes the source tag:

    bin/rails "quotes:import_fortune_file[path/to/startrek]"

`bin/rails quotes:import_legacy` re-imports the 2006 MySQL dump in `db/legacy/` into an empty database.
That is what `db:seed` does.
