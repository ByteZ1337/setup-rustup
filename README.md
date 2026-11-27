# setup-rustup

Installs a hash pinned [rustup](https://rustup.rs) release on Linux (`x86_64`/`aarch64`), intended for container jobs (e.g. `manylinux_2_28`) without preinstalled `rustup`, plus a `verify` sub-action that GPG-verifies an installed Rust toolchain on any image.

## Install `rustup` (Linux container jobs)

```yaml
- uses: ByteZ1337/setup-rustup@v1.29.3
```

Each semver tag pins a single `rustup` version and its `x86_64-unknown-linux-gnu` / `aarch64-unknown-linux-gnu` SHA-256 hashes.

## Verify an installed toolchain (`setup-rustup/verify`)

Verifies the installed toolchain's release manifest against the vendored official [Rust Release Signing Key](https://static.rust-lang.org/rust-key.gpg.ascii) (`108F 6620 5EAE B0AA A8DD 5E1C 85AB 96E6 FA1B E5FE`). Run immediately after installing the toolchain and **before** executing `cargo` or `rustc`:

```yaml
- run: rustup toolchain install 1.100.1 --profile minimal --no-self-update
- uses: ByteZ1337/setup-rustup/verify@v1.29.3
  with:
    version: 1.100.1
```

If `version` is omitted, `channel` is read from `rust-toolchain.toml` (or `rust-toolchain`) in the current directory. `host` is auto-detected from `$RUSTUP_HOME` (or can be passed explicitly).
