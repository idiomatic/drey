# drey

Backs up a collection of files to a buddy's machine, and restores it, over a direct peer-to-peer link that pierces NATs, so neither side usually needs port forwarding. A copy can be open, which the buddy can read, or sealed, which only you can.

> **Status:** a skeleton. The binary prints its version and help; backup isn't built yet. [AGENTS.md](AGENTS.md) is the specification, with its open questions.

## Requirements

* macOS, Linux, or Windows, on x86_64 or aarch64
* To build: Zig 0.17 or later

## Usage

```sh
zig build
zig-out/bin/drey --version
zig-out/bin/drey --help
```

See [DEVELOPMENT.md](DEVELOPMENT.md) for building, testing, and releasing.

## How it was made

drey was written with [Claude](https://claude.com).

## License

BSD 3-Clause; see [LICENSE](LICENSE).
