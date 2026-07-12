const std = @import("std");
const Allocator = std.mem.Allocator;
const ZSymbol = @import("zsymbol.zig").ZSymbol;

/// ECMAScript's well-known symbols (Symbol.iterator, Symbol.toPrimitive,
/// etc.) — each is a single value shared by an entire realm. Explicit and
/// caller-owned like SymbolRegistry: the embedder creates one instance per
/// realm and shares it, rather than this library holding hidden global state.
pub const WellKnownSymbols = struct {
    iterator: *ZSymbol,
    async_iterator: *ZSymbol,
    has_instance: *ZSymbol,
    is_concat_spreadable: *ZSymbol,
    species: *ZSymbol,
    to_primitive: *ZSymbol,
    to_string_tag: *ZSymbol,
    unscopables: *ZSymbol,
    match: *ZSymbol,
    replace: *ZSymbol,
    search: *ZSymbol,
    split: *ZSymbol,

    pub fn init(allocator: Allocator) !WellKnownSymbols {
        var created: [12]*ZSymbol = undefined;
        var count: usize = 0;
        errdefer for (created[0..count]) |sym| sym.destroy();

        const descriptions = [_][]const u8{
            "Symbol.iterator",             "Symbol.asyncIterator",     "Symbol.hasInstance",
            "Symbol.isConcatSpreadable",    "Symbol.species",           "Symbol.toPrimitive",
            "Symbol.toStringTag",           "Symbol.unscopables",       "Symbol.match",
            "Symbol.replace",               "Symbol.search",            "Symbol.split",
        };
        for (descriptions) |d| {
            created[count] = try ZSymbol.create(allocator, d);
            count += 1;
        }

        return .{
            .iterator = created[0],
            .async_iterator = created[1],
            .has_instance = created[2],
            .is_concat_spreadable = created[3],
            .species = created[4],
            .to_primitive = created[5],
            .to_string_tag = created[6],
            .unscopables = created[7],
            .match = created[8],
            .replace = created[9],
            .search = created[10],
            .split = created[11],
        };
    }

    pub fn deinit(self: *WellKnownSymbols) void {
        self.iterator.destroy();
        self.async_iterator.destroy();
        self.has_instance.destroy();
        self.is_concat_spreadable.destroy();
        self.species.destroy();
        self.to_primitive.destroy();
        self.to_string_tag.destroy();
        self.unscopables.destroy();
        self.match.destroy();
        self.replace.destroy();
        self.search.destroy();
        self.split.destroy();
    }
};

test "well-known symbols are all distinct from each other" {
    const allocator = std.testing.allocator;
    var wk = try WellKnownSymbols.init(allocator);
    defer wk.deinit();

    const all = [_]*ZSymbol{
        wk.iterator,       wk.async_iterator, wk.has_instance, wk.is_concat_spreadable,
        wk.species,        wk.to_primitive,   wk.to_string_tag, wk.unscopables,
        wk.match,          wk.replace,        wk.search,        wk.split,
    };
    for (all, 0..) |a, i| {
        for (all[i + 1 ..]) |b| {
            try std.testing.expect(a != b);
        }
    }
}

test "well-known symbols carry their spec description" {
    const allocator = std.testing.allocator;
    var wk = try WellKnownSymbols.init(allocator);
    defer wk.deinit();

    try std.testing.expectEqualStrings("Symbol.iterator", wk.iterator.description.?);
    try std.testing.expectEqualStrings("Symbol.toPrimitive", wk.to_primitive.description.?);
}
