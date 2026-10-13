const std = @import("std");
const Allocator = std.mem.Allocator;

pub const SymbolRegistry = @import("registry.zig").SymbolRegistry;
pub const WellKnownSymbols = @import("well_known.zig").WellKnownSymbols;

/// ECMAScript Symbol: a unique, unforgeable primitive value. Two symbols are
/// never equal even if created with the same description — identity is the
/// pointer itself. Use create() for heap allocation or init() to embed a symbol
/// in caller-owned storage; keep that storage at a stable address for identity.
pub const ZSymbol = struct {
    description: ?[]const u8,
    allocator: Allocator,

    /// Builds a ZSymbol value (no heap allocation for the symbol itself —
    /// only for the duplicated description, if any). For most uses,
    /// create() below is what you want; init() exists for callers that
    /// already have their own place to put the value (e.g. wrapping it in
    /// another allocation, like a refcounting box), where going through
    /// create() would allocate the ZSymbol struct twice.
    pub fn init(allocator: Allocator, description: ?[]const u8) !ZSymbol {
        const owned_description = if (description) |d| try allocator.dupe(u8, d) else null;
        return .{ .description = owned_description, .allocator = allocator };
    }

    /// Creates a new, always-unique symbol. `description` (if given) is
    /// duplicated; the caller retains ownership of the slice it passed in.
    pub fn create(allocator: Allocator, description: ?[]const u8) !*ZSymbol {
        const sym = try allocator.create(ZSymbol);
        errdefer allocator.destroy(sym);
        sym.* = try ZSymbol.init(allocator, description);
        return sym;
    }

    /// Frees only the description (if any) — does NOT free `self`. Use this
    /// when this ZSymbol's own storage isn't owned by this call (e.g. it's
    /// a stack value from init(), or embedded inside another allocation
    /// like a refcounting box). destroy() below is deinit() plus freeing
    /// self, for the common case where create() heap-allocated it.
    pub fn deinit(self: *ZSymbol) void {
        if (self.description) |d| self.allocator.free(d);
        self.description = null;
    }

    pub fn destroy(self: *ZSymbol) void {
        self.deinit();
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

test "init() builds a value without heap-allocating the ZSymbol struct itself" {
    const allocator = std.testing.allocator;
    const sym = try ZSymbol.init(allocator, "x");
    defer if (sym.description) |d| allocator.free(d);

    try std.testing.expectEqualStrings("x", sym.description.?);
}

test "create() and init() produce equivalent field values" {
    const allocator = std.testing.allocator;
    const via_create = try ZSymbol.create(allocator, "y");
    defer via_create.destroy();

    const via_init = try ZSymbol.init(allocator, "y");
    defer if (via_init.description) |d| allocator.free(d);

    try std.testing.expectEqualStrings(via_create.description.?, via_init.description.?);
}

test "deinit() frees the description without freeing self (for embedded/stack values)" {
    const allocator = std.testing.allocator;
    var sym = try ZSymbol.init(allocator, "embedded");
    sym.deinit(); // frees "embedded"; does NOT call allocator.destroy(&sym)
    try std.testing.expect(sym.description == null);
}

test "destroy() is equivalent to deinit() + freeing self" {
    const allocator = std.testing.allocator;
    const sym = try ZSymbol.create(allocator, "heap");
    sym.destroy(); // no leak under std.testing.allocator
}
