# xl-fetch

An HTTP client for [xlang](https://github.com/hasirciogluhq/xlang): HTTP/2 and HTTP/1.1, kept connections, redirects and gzip.
It is built on [xl-fiber](https://github.com/hasirciogluhq/xl-fiber) (sockets and TLS) and
[xl-http](https://github.com/hasirciogluhq/xl-http) (the protocols).

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-fetch
xl pkg install
```

## One request

```xlang
from "std" import println
from "github.com/hasirciogluhq/xl-fetch" import get, describe

@entry fn main() -> i32 {
    local got = get("https://example.com/")
    if got.isErr() {
        println("{}", describe(got.unwrapErr()))
        return 1
    }
    local response = got.unwrap()
    local body = response.text()
    if body.isOk() { println("{} {}", response.status, &body.unwrap()) }
    return 0
}
```

`get`, `post(url, body, contentType)` and `postJson(url, json)` make a client for one request.

## A client

A client keeps its connections for the next request. In plain code it is `Client()`. In a fiber it is `Client(&ctx)`, where `ctx`
is the `FiberContext` of the fiber and must outlive the client and its responses. Then a request suspends only the fiber.

```xlang
from "github.com/hasirciogluhq/xl-fiber/runtime" import FiberContext
from "github.com/hasirciogluhq/xl-fetch" import Client, Request, Method, describe

local client = Client()                                 // or Client(&ctx)
client.config().timeoutMs = 10000

local req = Request(Method.Put, "https://example.com/items/1")
req.query("dry-run", "no")
req.bearerAuth(token.asStr())
req.json("{\"name\":\"one\"}")
local got = client.send(&req)
```

| Call | |
|---|---|
| `get(url)`, `head(url)`, `delete(url)` | |
| `post(url, body, type)`, `put(...)`, `patch(...)` | |
| `postJson(url, json)`, `postForm(url, &form)` | |
| `send(&req)` | everything else |
| `closeIdle()`, `idleCount()`, `dialed()` | the connections |

## Requests

`Request(method, url)` has the fields `headers`, `body` and `timeoutMs`.

| Method | |
|---|---|
| `header(name, value)`, `query(name, value)` | |
| `basicAuth(user, password)`, `bearerAuth(token)` | |
| `content(body, type)`, `json(text)` | |
| `form(&form)` | `Form().add(name, value)` |
| `multipart(&parts)` | `Multipart().add(name, value)`, `.file(name, filename, type, data)` |
| `stream(source, length)` | a `BodySource`, read while it is sent; `Option.None` sends it chunked |

A `BodySource` has one method, `next(into, max) -> Result<usize, i32>`: it appends at most `max` bytes and returns 0 at the end.

## Responses

A response has `status`, `version`, `headers`, `url` (after redirects), `ok()` and `header(name)`. The body is still on the
connection.

| Method | |
|---|---|
| `bytes()`, `bytes(max)` | the whole body |
| `text()` | the same, checked as UTF-8 |
| `json()` | the same, checked as one JSON value; read it with `jsonPointerGet` of `std/encoding/jsonfull` |
| `read(out, max)` | the next piece, 0 at the end |
| `discard()`, `close()` | give the connection back |

A status is not a failure: 404 and 500 are responses. A `FetchError` means that there is no whole response: `Url`, `Request`,
`Dns`, `Connect`, `Tls`, `TimedOut`, `Cancelled`, `Io`, `Truncated`, `Protocol`, `TooLarge`, `Redirect`, `Downgrade`, `Decode`.
`describe(e)` gives its text.

## Settings

`client.config()` gives them.

| Field | Default | |
|---|---|---|
| `connectMs` | 10000 | DNS, TCP and TLS |
| `idleMs` | 30000 | without progress on a read or a write |
| `timeoutMs` | 0, none | a whole exchange with its body; `req.timeoutMs` overrides it |
| `maxRedirects` | 10 | 0 gives 3xx responses back |
| `allowDowngrade` | false | follow https to http |
| `maxBody` | 64 MiB | for `bytes`, `text`, `json`, and for what a coded body decodes to |
| `decompress` | true | ask for gzip and deflate and decode them |
| `http2` | true | offer it by ALPN |
| `retries` | 0 | more tries for methods that may be repeated |
| `maxRetryWaitMs` | 30000 | also the most that `Retry-After` can ask for |
| `maxIdle` | 16 | kept HTTP/1.1 connections per origin |
| `maxPerOrigin` | 64 | connections per origin; a request waits for a free one |
| `keepMs` | 15000 | how long an unused connection is kept |
| `userAgent` | `xl-fetch` | |
| `headers` | empty | sent with every request that does not have them |

## Behaviour

- **https** checks the certificate and the name against the roots of the system. `trustSetBundle(path)` sets other roots for the
  whole process.
- **HTTP/2** is used when the server picks it. Requests to one origin then share one connection.
- **Redirects** are followed as the Fetch standard says: 303, and 301 or 302 after a POST, become a GET without a body. On
  another origin `Authorization`, `Cookie` and `Proxy-Authorization` are dropped. A streamed body cannot be sent twice, so a
  307 or 308 for one is returned as it is.
- **Repeating.** A server can close a kept connection in the moment it is used. The request then goes out again when nothing of a
  response had come and the method is GET, HEAD, OPTIONS, PUT or DELETE without `If-Match` or `If-None-Match`. A request that an
  HTTP/2 server refused unprocessed is sent again whatever its method.
- **Cancellation.** Cancelling the task of a request ends it with `Cancelled`.
- **Threads.** A client belongs to the thread of its `FiberContext`.

What an attack can do and what stops it: [docs/security.md](docs/security.md).

## Not built

- HTTP/3: there is no QUIC transport.
- Proxies: xl-fiber cannot start TLS over an open connection, which `CONNECT` needs.
- A cookie jar: a correct one needs the public suffix list.
- Trust roots or a client certificate for one client only.
- Brotli and zstd.

## Speed

One thread, 32 fibers, small `GET`s against xl-web v0.6.0 on one thread of the same machine (Apple silicon, macOS, `-O3`). The
machine was busy (load average 14 to 23), so read these as rough: requests per second differed by up to 2.5 times between runs,
CPU per request by about 25 %.

| | requests per second | client CPU per request |
|---|---|---|
| HTTP/1.1, 32 connections | 12,500 to 31,800 | 16 to 20 µs |
| HTTP/2 with TLS, 1 connection | 22,200 to 27,400 | 12 to 16 µs |
| raw sockets without a client library, HTTP/1.1 (one run) | 20,600 | 14 µs |

A profile of the HTTP/1.1 run shows the time in the system calls that wait, read and write. `bench/load.xl` is the load
generator; the server is `bench/server.xl` of xl-web.

## Development

```bash
xl test          # inline tests, then scripted servers on the loopback interface
test/run.sh      # what CI runs
```

`test/tls.test.xl` needs `openssl` to make a certificate.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`.

## License

Apache 2.0
