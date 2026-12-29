# Changelog

## [0.2.1](https://github.com/hasirciogluhq/xl-fetch/compare/v0.2.0...v0.2.1) (2026-12-29)


### Bug Fixes

* use xl-fiber v0.8.1 and xl-http v0.6.1 ([#4](https://github.com/hasirciogluhq/xl-fetch/issues/4)) ([658698a](https://github.com/hasirciogluhq/xl-fetch/commit/658698a9834a41345837f1054492a784f088459c))

## [0.2.0](https://github.com/hasirciogluhq/xl-fetch/compare/v0.1.0...v0.2.0) (2026-12-26)


### ⚠ BREAKING CHANGES

* Request and Response are types of this package, settings moved to client.config(), redirects are followed and there is no total timeout by default.

### Features

* rebuild on xl-http and xl-fiber with HTTP/2, redirects, decoding and streamed bodies ([5a76ee3](https://github.com/hasirciogluhq/xl-fetch/commit/5a76ee36826aad9f089b90bec2ed89f0fcafc6f1))


### Bug Fixes

* move to xl-fiber v0.7.0 and test a streamed upload over HTTP/2 ([0c1121f](https://github.com/hasirciogluhq/xl-fetch/commit/0c1121f6bbfaef0daada83a418dde4ccb0212d8d))
* refuse percent escapes in host names, document the security rules and test them ([a7f6992](https://github.com/hasirciogluhq/xl-fetch/commit/a7f6992c9f24f03280a68ed32c000ba1825307cb))

## 0.1.0 (2026-12-26)


### Features

* an HTTP/1.1 client on fibers that keeps its connections open ([#1](https://github.com/hasirciogluhq/xl-fetch/issues/1)) ([65e89b5](https://github.com/hasirciogluhq/xl-fetch/commit/65e89b5e68381756e4ee328cfa0850a11aea2c50))
