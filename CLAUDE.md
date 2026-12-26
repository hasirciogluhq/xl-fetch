# xl-fetch

An HTTP/1.1 client on xl-fiber for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Layout

- `src/connection.xl` moves bytes over TCP or TLS, `src/message.xl` knows HTTP, `src/client.xl` decides which connection is used, how
  long a request may take and what is sent twice.
- Import the modules of xl-fiber directly (`.../xl-fiber/runtime`), not its index: a generic closure through the index does not compile.

## Development

```sh
xl test          # inline tests and test/*.test.xl
test/run.sh      # what CI runs
```
