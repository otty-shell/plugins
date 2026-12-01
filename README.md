# OTTY plugins

The registry of OTTY plugins. OTTY installs only the plugins listed here,
and only the versions listed here, plus a local folder for plugin authors.

A plugin has full access to the computer, so what protects the user is
that every version was read by the OTTY team and built by this
repository's CI from exactly that code. A version that is out never
changes: new code is a new version, and it is read again.

## Add a plugin or a version

Open a pull request that changes only `plugins/<id>.toml` files, where
`<id>` is the `id` of the plugin's `otty-plugin.toml`; usually one. For a new plugin:

```toml
name = "Example"
description = "What the plugin brings, in one sentence."
repository = "https://github.com/<you>/<repo>"

[[versions]]
version = "0.1.0"
commit = "<the full commit of that version>"
```

For a new version, add one more `[[versions]]` with its commit and leave
the listed ones as they are. You make no GitHub release: the registry
builds the files.

The check refuses the pull request unless:

- only files `plugins/<id>.toml` changed, and none was removed;
- every listed version stays as it was, except that `yanked` or `blocked`
  may be added (by the OTTY team);
- a new version is greater than every listed one, with no pre-release;
- the commit is on the default branch of `repository`;
- at that commit `otty-plugin.toml` has the same `id`, `version` and
  `repository`, and an open source `license`;
- the plugin builds for `wasm32-wasip2` with `cargo build --locked
  --release`, with the Rust of its `rust-toolchain.toml`.

The summary of the check gives the reviewer the code diff since the
previous version and the crates that changed in `Cargo.lock`.

## Yanked and blocked

- `yanked = "why"`: a version with a bug. OTTY does not install it and
  offers to update one that is installed.
- `blocked = "why"`: a harmful version. OTTY stops loading it and offers
  to remove it. A blocked version is never built.

## What happens after a merge

The workflow `Publish` builds every version that has no release yet, in
a job with no permissions. Another job, which runs no plugin code, makes
the release `<id>-v<version>` with the manifest, the `.wasm`, the icons,
`SHA256SUMS` and `CONTRACTS`. Releases are immutable. Then
`registry.json`, the catalog OTTY reads, is built and deployed to
<https://otty-shell.github.io/plugins/registry.json>.

The checks and the build of `registry.json` are the tool
`otty-plugin-registry` of OTTY (`crates/plugins/registry`), pinned by
`OTTY_REV` in the workflows.

## Settings this repository needs

- Releases: immutable releases on.
- Pages: source GitHub Actions.
- Branch `main`: changes only through pull requests, the check `Check`
  required, review by code owners required, no force push, no deletion.
- Actions: workflows have read-only permissions by default.
