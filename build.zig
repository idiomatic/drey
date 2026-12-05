const std = @import("std");

/// Targets `zig build check` type-checks: every platform, each on x86_64
/// and aarch64.
const check_targets = [_][]const u8{
    "aarch64-macos",
    "x86_64-macos",
    "aarch64-linux-musl",
    "x86_64-linux-musl",
    "aarch64-windows",
    "x86_64-windows",
};

fn executable(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode, build_options: *std.Build.Module) *std.Build.Step.Compile {
    return b.addExecutable(.{
        .name = "drey",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "build_options", .module = build_options }},
        }),
    });
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // The version has one source, build.zig.zon.
    const options = b.addOptions();
    options.addOption([]const u8, "version", @import("build.zig.zon").version);
    const build_options = options.createModule();

    const exe = executable(b, target, optimize, build_options);
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    run.step.dependOn(b.getInstallStep());
    run.addPassthruArgs();
    b.step("run", "Run drey").dependOn(&run.step);

    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = exe.root_module })).step);

    const check_step = b.step("check", "Type-check every target");
    for (check_targets) |triple| {
        const query = std.Target.Query.parse(.{ .arch_os_abi = triple }) catch @panic("bad check target");
        const each = executable(b, b.resolveTargetQuery(query), optimize, build_options);
        check_step.dependOn(&each.step);
        check_step.dependOn(&b.addTest(.{ .root_module = each.root_module, .name = b.fmt("test-{s}", .{triple}) }).step);
    }
}
