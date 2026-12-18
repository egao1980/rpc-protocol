# rpc-protocol

Lispy **CLOS** RPC for [cl-stack](https://github.com/egao1980/cl-stack) — encoding-agnostic **interaction modes** + pluggable codec.

| System | Role | Repo |
|--------|------|------|
| `rpc-protocol` (`stack-rpc`) | Modes + codec GFs | this repo |
| `rpc-protocol-json` (`stack-rpc-json`) | JSON-RPC 2.0 codec | [`egao1980/rpc-protocol-json`](https://github.com/egao1980/rpc-protocol-json) |
| `rpc-protocol-grpc` (`stack-rpc-grpc`) | gRPC binding (`rpc-transport` over `grpc-protocol`) | [`egao1980/rpc-protocol-grpc`](https://github.com/egao1980/rpc-protocol-grpc) |
| `rpc-backend-inprocess` | Same-image unary transport | [`egao1980/rpc-backend-inprocess`](https://github.com/egao1980/rpc-backend-inprocess) |

Not subprocess management — see [`process-protocol`](https://github.com/egao1980/process-protocol). gRPC **wire** (channel / status / HTTP2 / C-core) stays [`grpc-protocol`](https://github.com/egao1980/grpc-protocol); call it through `rpc-protocol-grpc`.

## Transport failures

A backend signals `rpc-transport-error` when the connection fails and
`rpc-timeout` when a call times out waiting for a reply. Catch the more
specific timeout first. Both inherit the code, message and data of
`rpc-error`. A valid error response from the peer remains an RPC error
even if its message mentions a timeout.

These conditions introduce no restarts. The caller decides whether a
request is safe to repeat.

## Modes

| Mode | API | Shape |
|------|-----|--------|
| `:call-response` | `rpc-call` | one request → one reply |
| `:notify` | `rpc-notify` | one request, no reply |
| `:call-stream` | `rpc-call-stream` | one request → many replies (`rpc-recv` until `:eof`) |
| `:client-stream` | `rpc-client-stream` | many `rpc-send` → one reply |
| `:bidi-stream` | `rpc-bidi-stream` | `rpc-send` / `rpc-recv` freely |

`rpc-invoke` dispatches on `:mode`. Default stream methods on `rpc-transport` signal unimplemented — unary transports keep working.

```lisp
(asdf:load-system "rpc-protocol-json")
(asdf:load-system "rpc-backend-inprocess")
(stack-rpc:rpc-serve (lambda (method params)
                       (declare (ignore method))
                       params))
(stack-rpc:rpc-call "echo" #(1 2 3))
(stack-rpc:rpc-invoke "echo" #(1 2 3) :mode :call-response)
```

## Who is calling (0.3.0)

`rpc-protocol:*rpc-principal*`: the caller as the serving transport authenticated them (an opaque, `equal`-comparable value; never the raw credential). `NIL` = anonymous.

- The transport binds it around each handler call, in the thread that runs the handler. The HTTP transports ([rpc-backend-http](https://github.com/egao1980/rpc-backend-http), [rpc-backend-sse](https://github.com/egao1980/rpc-backend-sse)) take `:authenticate`, a function of the Clack env → principal or `NIL`. `NIL` serves the call anonymously; to refuse callers, put a gate in front of the app.
- Handlers only read it. Never take a principal from the request payload.
- A handler that hands work to another thread captures the value first.
- `rpc-serve` / `rpc-serve-stream` pass their other options on to the backend (`:host`, `:port`, `:authenticate`, …). An option the backend does not take is an error. Backend methods with the 0.2.0 shape `(transport handler &key)` keep working.

```lisp
(rpc-protocol:rpc-serve
 (lambda (method params)
   (declare (ignore method params))
   rpc-protocol:*rpc-principal*)
 :transport (rpc-backend-http:make-http-rpc-transport)
 :port 8080
 :authenticate (lambda (env) (my-bearer-token-owner env)))
```

`encode-request` / `decode-message` dispatch on `*rpc-codec*`. Load `rpc-protocol-json` for JSON-RPC 2.0. Do **not** wrap AG-UI in a JSON-RPC envelope — that is `:call-stream` with a later codec.

## Changes

- 0.3.0: `*rpc-principal*`, bound by the serving transport (#10); `rpc-serve` / `rpc-serve-stream` pass options on to the backend. No change for existing handlers or backends.

## License

MIT
