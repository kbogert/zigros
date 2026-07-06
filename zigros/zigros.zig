// Common functions and structs used throughout the zigros build.
const std = @import("std");
const Interface = @import("../rosidl/src/RosidlGenerator.zig").Interface;

pub const Language = enum {
    c,
    cpp,
};

// This links all relevant fields in a struct of dependencies to the provided module.
// This will link any *Compile field, add all lazy paths as include files, and use the link helper
// with any provided Interface types. the lang arg is only used for interfaces for now. If .c is
// provided, linkC is called. If .cpp is provided it calls link.
pub fn linkDependencyStruct(module: *std.Build.Module, dependencies: anytype, lang: Language) void {
    comptime switch (@typeInfo(@TypeOf(dependencies))) {
        .@"struct" => {},
        else => @compileError("dependency type must be a struct"),
    };
    const deps_info = @typeInfo(@TypeOf(dependencies)).@"struct";
    inline for (deps_info.field_names, deps_info.field_types) |field_name, field_type| {
        if (field_type == *std.Build.Step.Compile) {
            module.linkLibrary(@field(dependencies, field_name));
        } else if (field_type == std.Build.LazyPath) {
            module.addIncludePath(@field(dependencies, field_name));
        } else if (field_type == Interface) {
            switch (lang) {
                .c => module.linkLibrary(@field(dependencies, field_name).c),
                .cpp => module.linkLibrary(@field(dependencies, field_name).cpp),
            }
        }
    }
}

// Like above but exports all includes of linked dependencies
pub fn linkDependencyStructForwardIncludes(compile: *std.Build.Step.Compile, dependencies: anytype, lang: Language) void {
    comptime switch (@typeInfo(@TypeOf(dependencies))) {
        .@"struct" => {},
        else => @compileError("dependency type must be a struct"),
    };
    const deps_info = @typeInfo(@TypeOf(dependencies)).@"struct";
    inline for (deps_info.field_names, deps_info.field_types) |field_name, field_type| {
        if (field_type == *std.Build.Step.Compile) {
            compile.root_module.linkLibrary(@field(dependencies, field_name));
            compile.installLibraryHeaders(@field(dependencies, field_name));
        } else if (field_type == std.Build.LazyPath) {
            compile.root_module.addIncludePath(@field(dependencies, field_name));
            compile.installHeadersDirectory(@field(dependencies, field_name), "", .{ .include_extensions = &.{ ".h", ".hpp" } });
        } else if (field_type == Interface) {
            switch (lang) {
                .c => {
                    compile.root_module.linkLibrary(@field(dependencies, field_name).c);
                    compile.installLibraryHeaders(@field(dependencies, field_name).c);
                },
                .cpp => {
                    compile.root_module.linkLibrary(@field(dependencies, field_name).cpp);
                    compile.installLibraryHeaders(@field(dependencies, field_name).c);
                },
            }
        }
    }
}

pub const PythonDep = union(enum) {
    system: []const u8, // Path to system python executable
    build: *std.Build.Step.Compile,
};

pub const CompileArgs = struct {
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.OptimizeMode,
    linkage: std.builtin.LinkMode = .static,
};
