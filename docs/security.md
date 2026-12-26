# Security

What a server, or whoever controls a URL or a field value, can try, what stops it here, and the test that shows it. The CVE ids
are flaws of other clients and libraries of the same kind; each was checked against its record at `cveawg.mitre.org`.

Test names are those that `xl test` prints. `exchange`, `tls` and `fetch` are the files in `test/`; `rules` and `form` are the
tests inside `src/`.

## Credentials and redirects

| Attack | Seen in | Defence | Test |
|---|---|---|---|
| A redirect to another host gets `Authorization` or `Cookie` | CVE-2018-1000007, CVE-2023-43804, CVE-2023-45143 | Both are dropped when the origin changes, whether set on the request or in `config.headers` | exchange: keeps credentials with their origin |
| The same with `Proxy-Authorization` | CVE-2024-37891, CVE-2024-24758, CVE-2025-4673, CVE-2023-32681 | The same | the same |
| Another port or scheme of the same host gets them | CVE-2022-27776 | The origin is scheme, host and port | rules: credentialsStayWithTheirOrigin; exchange: keeps credentials with their origin |
| A later redirect back brings the dropped fields again | CVE-2024-45336 | What was dropped stays dropped for the rest of the chain | exchange: does not give credentials back after another origin |
| https redirects to http and fields go out in clear | CVE-2018-18074 | `Downgrade` unless `allowDowngrade`; the origin differs, so credentials are dropped anyway | tls: refuses a redirect from https to http |
| The request body goes on after the method became GET | CVE-2023-45803 | The body and the fields that describe it are dropped | exchange: follows redirects and changes the method as Fetch does |
| A redirect loop | | `maxRedirects` | exchange: bounds redirects |

`Authorization`, `Cookie` and `Proxy-Authorization` are the only fields taken out. A secret in a field of your own, such as
`X-Api-Key`, goes where the redirect leads; set `maxRedirects` to 0 for such a request. A 307 or 308 also sends the body to the
new origin, as the Fetch standard says.

No `.netrc`, proxy variable or other credential is read from the machine (the source of CVE-2024-47081).

## Splitting and smuggling

| Attack | Seen in | Defence | Test |
|---|---|---|---|
| A line break in a URL, a field name or value, a content type or a method adds a field or a request | CVE-2019-9740, CVE-2019-11236, CVE-2022-31150, CVE-2022-35948 | xl-http refuses them when the head is written; URLs with a byte below 33 or above 126 are refused | exchange: sends nothing that could split a request |
| A field name or a file name ends a multipart part early | | Quotes and line breaks are escaped as the HTML standard says | form: aNameCannotStartAPartOfItsOwn |
| Content sends a multipart boundary that it guessed | CVE-2025-22150 | 128 bits of the system's random source for each body | form: everyBodyHasItsOwnBoundary |
| A caller's `Host`, `Content-Length` or `Transfer-Encoding` disagrees with what is sent | | The client writes these itself and drops the caller's | exchange: keeps credentials with their origin (`Host`) |
| Two readings of one response length | CVE-2021-32715, CVE-2022-32213 | Differing or signed `Content-Length` and a blank before the colon are refused. With `Transfer-Encoding: chunked` the chunks count (RFC 9112 section 6.3) and the connection is not used again | exchange: refuses ambiguous and endless heads |
| A chunk size that overflows | CVE-2021-32714 | Refused | the same |
| Bytes after a response are read as the next one | | A connection with bytes left over, or with data while idle, is closed | fetch: connects again after an answer that ends the connection |

## Too much data

| Attack | Seen in | Defence | Test |
|---|---|---|---|
| A small coded body decodes to gigabytes | CVE-2025-66471 | Decoding stops at `maxBody`; `read` decodes no more than it is asked for | exchange: decodes gzip and deflate within a limit |
| Many codings on one body | CVE-2022-32206, CVE-2023-23916, CVE-2025-66418 | At most 3 (xl-http) | exchange: refuses ambiguous and endless heads |
| A redirect body is decoded or read without bound | CVE-2026-21441 | At most 64 KiB of it are read, and it is not decoded | `Response.discard` in `src/response.xl` |
| Headers without end | CVE-2023-38039 | 8 KiB a line, 100 fields, 64 KiB a head (xl-http) | exchange: refuses ambiguous and endless heads |
| A body without end | | `maxBody` for `bytes`, `text` and `json`. `read` has no bound of its own: its caller sees every piece | fetch: tells failures apart |
| A server that sends nothing | | `connectMs`, `idleMs`, `timeoutMs` | tls: cancels a stream and keeps the connection; fetch: tells failures apart |

`idleMs` bounds the time without progress, so a server that sends a byte now and then stays within it. Set `timeoutMs` for an
upper bound on the whole exchange. It is 0 by default.

## Which connection a request gets

| Attack | Seen in | Defence | Test |
|---|---|---|---|
| A request goes out on a connection to another origin | | The pool is keyed by scheme, host and port. HTTP/2 connections are not shared between host names, even when a certificate covers both | exchange: keeps credentials with their origin |
| A connection made with weaker TLS settings is used again | CVE-2022-27782, CVE-2024-35195 | No setting turns the certificate check off. The trust roots belong to the process: after `trustSetBundle`, call `closeIdle` to drop connections made under the old ones | tls: checks the certificate and keeps the connection |
| A request is sent twice after a dropped connection | | Only when nothing of a response came and the method may be repeated | fetch: repeats only what may be repeated |

## One URL, two hosts

| Attack | Seen in | Defence | Test |
|---|---|---|---|
| `http://good@evil/` reads as `good` | | A URL with user info is refused; in a `Location` it is dropped | rules: aUrlWithUserInfoIsNotSent |
| A backslash that a browser reads as a slash | | Refused in an authority | rules: aUrlWithUserInfoIsNotSent, aLocationThatIsNoHttpUrlLeadsNowhere |
| A percent escape in a host name | CVE-2022-27780 | Refused | rules: aUrlWithUserInfoIsNotSent |
| A `Location` with `file:`, `ftp:` or another scheme | | Only http and https | rules: aLocationThatIsNoHttpUrlLeadsNowhere |

## TLS

The certificate chain and the host name are checked, with no switch to turn that off. A body that ends with the connection and
without `close_notify` is `Truncated` (tls: tells a cut off body from a whole one).

## What the caller must know

- **Server-side request forgery.** A URL or a redirect can name an address inside your network. The client does not filter
  addresses. A program that fetches URLs of others must check them, and should set `maxRedirects` to 0 and check each
  `Location`.
- **Plain http.** A response without `Content-Length` or chunks ends with the connection, so a cut off body looks whole. This is
  what HTTP/1.1 allows; use https where it matters.
