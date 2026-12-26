# xl-fetch

An HTTP/1.1 client for [xl-fiber](https://github.com/hasirciogluhq/xl-fiber) that keeps its connections open, for
[xlang](https://github.com/hasirciogluhq/xlang).

The client of the stdlib blocks its thread and makes a new connection for every request. This one suspends only the fiber, and
requests to the same server share connections, which saves the TCP and TLS handshakes.

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-fetch
xl pkg install
```

## Usage

```xlang
from "github.com/hasirciogluhq/xl-fiber/runtime" import FiberContext
from "github.com/hasirciogluhq/xl-fetch" import Client, Request, describe

local ctx = FiberContext()
local client = Client(&ctx)                 // the context must outlive it
ctx.spawn(|| {
    local put = Request("PUT", &String("https://example.com/items/1"))
    put.headers.set("Content-Type", "application/json")
    put.body = String("{\"name\":\"one\"}")
    local r = client.send(&put)
    if r.isErr() { println("{}", describe(r.unwrapErr())) }
    else { println("{}", r.unwrap().status) }
})
ctx.run()
```

[examples/get.xl](examples/get.xl) fetches several URLs at the same time. `Request`, `Response` and `Headers` are the types of
`std/http`.

| Field of `Client` | Default | |
|---|---|---|
| `timeoutMs` | 30000 | for a whole request, from the connection to the end of the body |
| `maxBody` | 64 MiB | a larger response body gives `TooLarge` |
| `maxIdle` | 16 | unused connections kept for one server |
| `idleMs` | 15000 | how long an unused connection is kept |
| `userAgent` | `xl-fetch` | |

- **A status is not a failure.** `send` returns a response with 404 or 500 as it is. `FetchError` is for requests without a whole
  response: `Url`, `Request`, `Dns`, `Connect`, `Tls`, `TimedOut`, `Cancelled`, `Io`, `Protocol`, `TooLarge`.
- **Repeating.** A server can close a kept connection in the moment it is used. The client then sends the request once more on a new
  connection, but only when nothing of a response had come and only for GET, HEAD, OPTIONS, PUT and DELETE. A PUT or DELETE with
  `If-Match` or `If-None-Match` is not repeated: if the first one was done, the second would be refused.
- **https** checks the certificate and the host name against the roots of the system.
- **Threads.** A client belongs to the thread of its `FiberContext`. Any number of its fibers may use it at once.

## Not built

- Redirects are returned, not followed.
- Bodies are held in memory as a whole; there is no streaming.
- Compressed responses are not decoded; the client does not ask for them.
- Proxies and HTTP/2.

## Development

```bash
xl test          # inline tests, then a scripted server and a TLS server on the loopback interface
test/run.sh      # what CI runs
```

`test/tls.test.xl` needs `openssl` to make a certificate.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`.

## License

Apache 2.0
