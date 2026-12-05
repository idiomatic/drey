# Development

[AGENTS.md](AGENTS.md) is the specification; [README.md](README.md) explains it for users.

## Requirements

* Zig 0.17+

## Building and testing

```sh
zig build                   # zig-out/bin/drey
zig build test              # unit tests
zig build check             # type-check every target
zig fmt --check build.zig build.zig.zon src
```

## Releasing

* Set `.version` in [build.zig.zon](build.zig.zon) and rename Unreleased in [CHANGELOG.md](CHANGELOG.md) to that version.
* Tag `vX.Y.Z` (only when asked); [CI](.github/workflows/ci.yml) checks the tag against both, then publishes archives for every platform.

## Next

* Settle the Unresolved bullets in [AGENTS.md](AGENTS.md), starting with [Reaching a buddy](AGENTS.md#reaching-a-buddy) and [Transport](AGENTS.md#transport).
* A test enforcing module layering, once there are modules.
* Native Windows build and test in CI.

## Routine

Each covers only what changed since the commit it last looked at.

| Task | Scope | Last done | Commit |
| --- | --- | --- | --- |
| Code review | All code against [AGENTS.md](AGENTS.md) | Never | |
| Security audit | Untrusted network and peer input | Never | |
| Documentation audit | Docs against current behavior and [AGENTS.md](AGENTS.md) | 2026-12-05 | 5c26ae6 |
