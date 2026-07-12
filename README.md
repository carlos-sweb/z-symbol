# Z-Symbol

[![Zig Version](https://img.shields.io/badge/zig-0.16-orange.svg)](https://ziglang.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

ECMAScript-compatible **Symbol** implementation in Zig 0.16, part of the [z-*](https://github.com/carlos-sweb) micro-library ecosystem.

## Design

- **`ZSymbol`** — a unique, unforgeable identity token. Always heap-allocated via `create()`; identity is the pointer itself, so two symbols are never equal even with the same description. `description` is duplicated on creation, not borrowed.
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
