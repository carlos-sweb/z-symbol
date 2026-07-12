const std = @import("std");
const Allocator = std.mem.Allocator;
const ZSymbol = @import("zsymbol.zig").ZSymbol;

/// ECMAScript's global symbol registry (Symbol.for()/Symbol.keyFor()).
/// Deliberately explicit and caller-owned, not a hidden process-global —
/// consistent with the rest of the z-* ecosystem (no hidden mutable state;
/// the embedder creates one registry per realm and passes it around).
pub const SymbolRegistry = struct {
    map: std.StringHashMap(*ZSymbol),
    allocator: Allocator,

    pub fn init(allocator: Allocator) SymbolRegistry {
        return .{ .map = std.StringHashMap(*ZSymbol).init(allocator), .allocator = allocator };
    }

    pub fn deinit(self: *SymbolRegistry) void {
        var it = self.map.iterator();
        while (it.next()) |entry| {
            self.allocator.free(entry.key_ptr.*);
            entry.value_ptr.*.destroy();
        }
        self.map.deinit();
    }

    /// Symbol.for(key) - returns the existing symbol registered under `key`,
    /// or creates and registers a new one. Repeated calls with the same key
    /// always return the same pointer.
    pub fn forKey(self: *SymbolRegistry, key: []const u8) !*ZSymbol {
        if (self.map.get(key)) |existing| return existing;

        const key_copy = try self.allocator.dupe(u8, key);
        errdefer self.allocator.free(key_copy);

        // A registry symbol's description is defined by the spec to be the
        // registry key itself.
        const sym = try ZSymbol.create(self.allocator, key);
        errdefer sym.destroy();

        try self.map.put(key_copy, sym);
        return sym;
    }

    /// Symbol.keyFor(sym) - the registry key `sym` was registered under, or
    /// null if `sym` didn't come from this registry (e.g. a plain
    /// ZSymbol.create() symbol, or a symbol from a different registry).
    pub fn keyFor(self: *const SymbolRegistry, sym: *const ZSymbol) ?[]const u8 {
        const description = sym.description orelse return null;
        const registered = self.map.get(description) orelse return null;
        if (registered != sym) return null;
        return description;
    }
};

test "forKey dedupes by key: same key returns the same pointer" {
    const allocator = std.testing.allocator;
    var registry = SymbolRegistry.init(allocator);
    defer registry.deinit();

    const a = try registry.forKey("app.id");
    const b = try registry.forKey("app.id");
    try std.testing.expect(a == b);
}

test "forKey with different keys returns different symbols" {
    const allocator = std.testing.allocator;
    var registry = SymbolRegistry.init(allocator);
    defer registry.deinit();

    const a = try registry.forKey("a");
    const b = try registry.forKey("b");
    try std.testing.expect(a != b);
}

test "keyFor round-trips for a registered symbol" {
    const allocator = std.testing.allocator;
    var registry = SymbolRegistry.init(allocator);
    defer registry.deinit();

    const sym = try registry.forKey("app.id");
    try std.testing.expectEqualStrings("app.id", registry.keyFor(sym).?);
}

test "keyFor returns null for a symbol not from this registry" {
    const allocator = std.testing.allocator;
    var registry = SymbolRegistry.init(allocator);
    defer registry.deinit();

    const standalone = try ZSymbol.create(allocator, "app.id");
    defer standalone.destroy();

    // Same description as a registry symbol, but a different pointer/origin.
    _ = try registry.forKey("app.id");
    try std.testing.expect(registry.keyFor(standalone) == null);
}
