# Z-Symbol

[![Zig Version](https://img.shields.io/badge/zig-0.17-orange.svg)](https://ziglang.org/)
[![API docs](https://img.shields.io/badge/docs-API-blue.svg)](https://carlos-sweb.github.io/z-symbol/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

ECMAScript-compatible **Symbol** implementation for **Zig 0.17.0 or newer**, part of the [z-*](https://github.com/carlos-sweb) micro-library ecosystem.

## API documentation

Browse the [automatically generated API reference](https://carlos-sweb.github.io/z-symbol/) for `ZSymbol`, `SymbolRegistry`, and `WellKnownSymbols`.

Generate the documentation locally with Zig's documentation generator:

```bash
zig build docs
python3 -m http.server 8000 --directory zig-out/docs
```

Open <http://localhost:8000/> to browse the API. GitHub Actions tests the library with Zig 0.17.0, generates the docs, and publishes them to GitHub Pages on each push to `master`. Pull requests also run the tests and build the docs.

## Design

- **`ZSymbol`** — a unique, unforgeable identity token. `description` is duplicated on creation, not borrowed. Two construction paths: `create()` heap-allocates the `ZSymbol` itself and returns `*ZSymbol` (identity = that pointer) — pair with `destroy()`. `init()` returns a `ZSymbol` *value* with no allocation of its own, for callers that already have somewhere to put it (e.g. embedding it inside another allocation, like [z-value](https://github.com/carlos-sweb/z-value)'s refcounting box — going through `create()` there would allocate the struct twice) — pair with `deinit()`, which frees just the description, not `self`. `destroy()` is `deinit()` plus freeing `self`.
- **`SymbolRegistry`** — `Symbol.for()`/`Symbol.keyFor()`. Deliberately explicit and caller-owned, not a hidden process-global: the embedder creates one registry per realm and passes it around, consistent with the rest of the ecosystem (no hidden mutable state anywhere).
- **`WellKnownSymbols`** — `Symbol.iterator`, `Symbol.toPrimitive`, `Symbol.hasInstance`, etc. (12 total). Same explicit-ownership pattern: `init()` once per realm, share the instance.

## Usage

```zig
const zsymbol = @import("zsymbol");
const ZSymbol = zsymbol.ZSymbol;

const a = try ZSymbol.create(allocator, "id");
defer a.destroy();
const b = try ZSymbol.create(allocator, "id");
defer b.destroy();
// a != b, even with the identical description — that's the whole point of Symbol.

var registry = zsymbol.SymbolRegistry.init(allocator);
defer registry.deinit();
const shared1 = try registry.forKey("app.id");
const shared2 = try registry.forKey("app.id");
// shared1 == shared2 (same registry key)
```

## Testing

```bash
zig build test
```

## License

MIT
