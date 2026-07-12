const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zsymbol_module = b.addModule("zsymbol", .{
        .root_source_file = b.path("src/zsymbol.zig"),
    });

    const test_step = b.step("test", "Run all tests");

    const test_files = [_][]const u8{
        "tests/symbol_test.zig",
    };

    inline for (test_files) |test_file| {
        const unit_tests = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path(test_file),
                .target = target,
                .optimize = optimize,
            }),
        });

        unit_tests.root_module.addImport("zsymbol", zsymbol_module);

        const run_unit_tests = b.addRunArtifact(unit_tests);
        test_step.dependOn(&run_unit_tests.step);
    }

    // Also run the tests inlined in each src/ file directly (Zig's test
    // discovery does not transitively pull in tests from files that are
    // merely re-exported via `pub const X = @import(...).X`).
    const src_test_files = [_][]const u8{
        "src/zsymbol.zig",
        "src/registry.zig",
        "src/well_known.zig",
    };
    inline for (src_test_files) |src_test_file| {
        const src_tests = b.addTest(.{
            .root_module = b.createModule(.{
                .root_source_file = b.path(src_test_file),
                .target = target,
                .optimize = optimize,
            }),
        });
        const run_src_tests = b.addRunArtifact(src_tests);
        test_step.dependOn(&run_src_tests.step);
    }

    b.default_step = test_step;
}
