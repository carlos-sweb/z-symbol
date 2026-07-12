const std = @import("std");
const Allocator = std.mem.Allocator;

pub const SymbolRegistry = @import("registry.zig").SymbolRegistry;
pub const WellKnownSymbols = @import("well_known.zig").WellKnownSymbols;

/// ECMAScript Symbol: a unique, unforgeable primitive value. Two symbols are
/// never equal even if created with the same description — identity is the
/// pointer itself (ZSymbol is always heap-allocated via create()).
pub const ZSymbol = struct {
    description: ?[]const u8,
    allocator: Allocator,

    /// Creates a new, always-unique symbol. `description` (if given) is
    /// duplicated; the caller retains ownership of the slice it passed in.
    pub fn create(allocator: Allocator, description: ?[]const u8) !*ZSymbol {
        const sym = try allocator.create(ZSymbol);
        errdefer allocator.destroy(sym);
        const owned_description = if (description) |d| try allocator.dupe(u8, d) else null;
        sym.* = .{ .description = owned_description, .allocator = allocator };
        return sym;
    }

    pub fn destroy(self: *ZSymbol) void {
        if (self.description) |d| self.allocator.free(d);
        self.allocator.destroy(self);
    }

    /// Symbol identity is pointer identity — two distinct symbols are never
    /// equal, even with the same description.
    pub fn eql(a: *const ZSymbol, b: *const ZSymbol) bool {
        return a == b;
    }

    /// symbol.toString() - "Symbol(description)" or "Symbol()" if none.
    pub fn toString(self: *const ZSymbol, allocator: Allocator) ![]u8 {
        if (self.description) |d| {
            return std.fmt.allocPrint(allocator, "Symbol({s})", .{d});
        }
        return allocator.dupe(u8, "Symbol()");
    }
};

test "create produces unique symbols, even with identical description" {
    const allocator = std.testing.allocator;
    const a = try ZSymbol.create(allocator, "x");
    defer a.destroy();
    const b = try ZSymbol.create(allocator, "x");
    defer b.destroy();

    try std.testing.expect(a != b);
    try std.testing.expect(!ZSymbol.eql(a, b));
    try std.testing.expect(ZSymbol.eql(a, a));
}

test "description is duplicated, not borrowed" {
    const allocator = std.testing.allocator;
    var buf: [1]u8 = .{'x'};
    const sym = try ZSymbol.create(allocator, buf[0..]);
    defer sym.destroy();

    buf[0] = 'y'; // mutate the caller's buffer after creation
    try std.testing.expectEqualStrings("x", sym.description.?);
}

test "toString formats with and without a description" {
    const allocator = std.testing.allocator;

    const with_desc = try ZSymbol.create(allocator, "foo");
    defer with_desc.destroy();
    const s1 = try with_desc.toString(allocator);
    defer allocator.free(s1);
    try std.testing.expectEqualStrings("Symbol(foo)", s1);

    const without_desc = try ZSymbol.create(allocator, null);
    defer without_desc.destroy();
    const s2 = try without_desc.toString(allocator);
    defer allocator.free(s2);
    try std.testing.expectEqualStrings("Symbol()", s2);
}
