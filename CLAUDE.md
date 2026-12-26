# xl-fetch

An HTTP client on xl-fiber and xl-http for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- Commits go to `main`.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Layout

- `src/index.xl` is the facade, the only module users import.
- `client.xl` is what a caller holds, `send.xl` decides what goes out again (redirects, retries), `response.xl` reads the body,
  `rules.xl` holds the rules that need no connection.
- `transport/` moves bytes: `stream.xl` TCP or TLS, `h1.xl` and `h2.xl` one connection, `pool.xl` which one a request gets,
  `body.xl` when it is given back.
- Protocol code belongs in xl-http, sockets and TLS in xl-fiber. Do not work around a gap there; report it.
- Import the modules of xl-fiber directly (`.../xl-fiber/runtime`), not its index.

## Code

- Code MUST NOT import `std/http`, `std/tls`, `std/compress` or a name that the `std` index takes from them.
- Helpers of `@test` functions MUST NOT stand under `#if test`: a program that depends on the package compiles them in its tests.
- A claim in `docs/security.md` MUST name a test that shows it.

## Development

```sh
xl test          # inline tests and test/*.test.xl
test/run.sh      # what CI runs; it MUST pass before a push
```
