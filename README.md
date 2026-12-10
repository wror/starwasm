# starwasm

A self-hosting [Starlark](https://starlark-lang.org/) → WebAssembly (WasmGC) compiler, written in Starlark.

Also: an attempt to make programming better overall! There is relatively little human-written documentation, more to come:
* [INTRODUCTION](INTRODUCTION.md)
* [Operator PRECEDENCE](PRECEDENCE.md)

**[▶ Try the REPL in your browser](https://wror.github.io/starwasm/)**: the
compiler, compiled to Wasm by itself, runs in the page and compiles each
input you type. (Needs a browser with WebAssembly GC: Chrome/Edge 119+,
Firefox 120+, Safari 18.2+.)

From a checkout, with Go ≥ 1.25 and Node ≥ 22 (and curl, for the tests),
at the top of the checkout:

    (cd host && go build -o ../bin/starhost .)       # first: build the compiler

    node host/repl.mjs                                # the REPL in a terminal (.help, .quit)
    node host/run.mjs examples/hello.star             # run a program
    node host/typecheck.mjs examples/hello.star       # check its types (writes examples/hello.starit)
    printf 'qty : 3\n' | node host/run.mjs examples/total.star   # a reactive program
    (cd host && go build -o ../bin/starserve ./serve)
    bin/starserve examples/order/order.star           # a reactive program as a web site: http://localhost:8080/
    bin/starserve --addr=none --descriptor_set=examples/grpc/shop.binpb \
        --grpc=localhost:50061 examples/grpc/prices.star  # ... or a gRPC server (and client: EXTENSIONS.md, "gRPC")

    ./test.sh                                         # build and test everything

A program's first run takes a while (it is compiled); the Wasm is cached
in `__wasmcache__/` next to it.

For a lot of text, see Claude's [NOTES as it goes along](NOTES.md) and its
[attempt to document EXTENSIONS to starlark](EXTENSIONS.md). You might be interested in its [comparison to Sodium FRP and other reactive platforms](https://github.com/wror/starwasm/blob/main/tests/frp/ANALYSIS.md).

Here's the summary of language features on top of starlark:
* first class reactivity
* full type inference with row polymorphism
* type safe contagious None with provenance
* unambiguous operator precedence
* basic templating and a simple web framework

The web repl has amenities:
* local storage for replay-based persistence, with `.snapshot` to keep the state instead of the updates
* tab completion
* editing any line
