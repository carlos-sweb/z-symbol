const std = @import("std");
const testing = std.testing;
const zsymbol = @import("zsymbol");
const ZSymbol = zsymbol.ZSymbol;
const SymbolRegistry = zsymbol.SymbolRegistry;
const WellKnownSymbols = zsymbol.WellKnownSymbols;

test "integration: standalone symbols, registry symbols, and well-known symbols are all mutually distinct" {
    const allocator = testing.allocator;

    const standalone = try ZSymbol.create(allocator, "iterator");
    defer standalone.destroy();

    var registry = SymbolRegistry.init(allocator);
    defer registry.deinit();
    const registered = try registry.forKey("iterator");

    var wk = try WellKnownSymbols.init(allocator);
    defer wk.deinit();

    // Same description ("iterator"/"Symbol.iterator"-ish) from three
    // different origins must never collide — identity is always the pointer.
    try testing.expect(standalone != registered);
    try testing.expect(standalone != wk.iterator);
    try testing.expect(registered != wk.iterator);
}

test "ZSymbol can be used as a std.HashMap key via pointer identity" {
    const allocator = testing.allocator;
    const a = try ZSymbol.create(allocator, "a");
    defer a.destroy();
    const b = try ZSymbol.create(allocator, "b");
    defer b.destroy();

    var map = std.AutoHashMap(*ZSymbol, i32).init(allocator);
    defer map.deinit();

    try map.put(a, 1);
    try map.put(b, 2);

    try testing.expectEqual(@as(?i32, 1), map.get(a));
    try testing.expectEqual(@as(?i32, 2), map.get(b));
}
