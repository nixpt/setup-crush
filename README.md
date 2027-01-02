# setup-crush

A GitHub Action that installs a pinned [Crush](https://github.com/nixpt/crush-ast) release
(`crush-run`, `crush-pkg`, `crushc` and the rest) on the runner, with no Rust toolchain and no
source build.

```yaml
- uses: nixpt/setup-crush@v1
  with:
    version: "0.17.0"
- run: crush-run run --fs tools/check.crush
- run: cd tests && crush-pkg run
```

## What it does

1. Downloads `crush-<version>-x86_64-unknown-linux-gnu.tar.gz` and `SHA256SUMS` from the
   `v<version>` release of nixpt/crush-ast.
2. Checks the tarball against `SHA256SUMS`, and against `sha256` when you pin it.
3. Unpacks the binaries into the runner's tool cache, adds them to `PATH`, and caches them for
   later runs.
4. Runs a one-line Crush program to prove the install works.

A wrong checksum, a malformed version or a release without a Linux tarball fails the step with a
one-line reason.

## Inputs

| Input | Required | Default | Meaning |
|---|---|---|---|
| `version` | yes | none | Release to install, e.g. `0.17.0`. Pin it; there is no `latest` alias. |
| `sha256` | no | `""` | SHA-256 of the release tarball. Recommended for CI that must not change under you. |
| `cache` | no | `"true"` | Cache the unpacked release between runs. |

## Outputs

| Output | Meaning |
|---|---|
| `version` | The installed version. |
| `bin-dir` | Directory holding the binaries (already on `PATH`). |
| `cache-hit` | `true` when the release came from the cache. |

## Which versions have binaries

Only minor releases (`vX.Y.0`, such as `v0.17.0`) publish the Linux tarball and `SHA256SUMS`.
The patch tags between them (`v0.17.1`, `v0.17.2`, ...) are version bumps on `main` with no
release assets, so pinning one fails with `no release asset`. Pin the latest `X.Y.0`.

## Platforms

Crush releases ship `x86_64-unknown-linux-gnu` binaries only, so the action supports
`ubuntu-*` x86_64 runners. Anything else fails with a clear message rather than building from
source.

## Grants

Installing Crush grants nothing. Every `crush-run` invocation still needs its own grant flags
(`--fs`, `--process`, `--net`, ...), and a program that reaches an ungranted capability is refused
before it runs.

## License

MIT OR Apache-2.0
