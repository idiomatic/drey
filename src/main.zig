//! drey: NAT-piercing collection backup to a buddy.

const std = @import("std");
const Io = std.Io;

const version = @import("build_options").version;

const usage = "usage: drey [--help | --version]\n";

pub fn main(init: std.process.Init) !u8 {
    const arena = init.arena.allocator();
    const io = init.io;
    const args = try init.minimal.args.toSlice(arena);

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer: Io.File.Writer = .initStreaming(.stdout(), io, &stdout_buffer);
    const stdout = &stdout_writer.interface;
    var stderr_buffer: [1024]u8 = undefined;
    var stderr_writer: Io.File.Writer = .initStreaming(.stderr(), io, &stderr_buffer);
    const stderr = &stderr_writer.interface;

    const status: u8 = blk: {
        if (args.len == 2 and std.mem.eql(u8, args[1], "--version")) {
            try stdout.print("drey {s}\n", .{version});
            break :blk 0;
        }
        if (args.len == 2 and std.mem.eql(u8, args[1], "--help")) {
            try stdout.writeAll(usage);
            break :blk 0;
        }
        try stderr.writeAll(usage);
        break :blk 2;
    };
    try stdout.flush();
    try stderr.flush();
    return status;
}

test "usage names the program" {
    try std.testing.expect(std.mem.startsWith(u8, usage, "usage: drey"));
}
