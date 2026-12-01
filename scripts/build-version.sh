#!/usr/bin/env bash
# Builds one version of a plugin from its commit and collects what OTTY
# installs: the manifest, the `.wasm`, the icons, SHA256SUMS and
# CONTRACTS.
#
#   scripts/build-version.sh <id> <version> <commit> <repository> <out> [<previous> <review>]
#
# With <previous> (the commit of the version before, or `-` for the first
# one) and <review> (a Markdown file), it also appends what the reviewer
# reads: the code diff link and the crates changed in Cargo.lock.
#
# It runs the plugin's own code (build.rs, macros), so the job that calls
# it has no secrets and no write permission.
set -euo pipefail

id="$1"
version="$2"
commit="$3"
repository="$4"
out="$5"
previous="${6:-}"
review="${7:-}"

work="$(mktemp -d)"
source_dir="$work/source"

echo "::group::Fetch $repository at $commit"
git clone --quiet --filter=blob:none "$repository" "$source_dir"
git -C "$source_dir" checkout --quiet --detach "$commit"
echo "::endgroup::"

# The commit must be on the default branch, not on a side branch nobody
# merged.
default_branch="$(git -C "$source_dir" symbolic-ref --short refs/remotes/origin/HEAD)"
if ! git -C "$source_dir" merge-base --is-ancestor "$commit" "$default_branch"; then
  echo "The commit $commit is not on $default_branch of $repository" >&2
  exit 1
fi

if [ -n "$review" ]; then
  {
    echo "### $id $version"
    echo
    if [ "$previous" = "-" ]; then
      echo "A new plugin: read all of its code at $repository/tree/$commit"
    else
      echo "Read the code diff: $repository/compare/$previous...$commit"
      echo
      if git -C "$source_dir" show "$previous:Cargo.lock" > "$work/old.lock" 2> /dev/null \
        && git -C "$source_dir" show "$commit:Cargo.lock" > "$work/new.lock" 2> /dev/null; then
        otty-plugin-registry lock-diff --old "$work/old.lock" --new "$work/new.lock"
      else
        echo "No Cargo.lock to compare at one of the commits."
      fi
    fi
    echo
  } >> "$review"
fi

otty-plugin-registry check-manifest \
  --entry "plugins/$id.toml" --version "$version" --source "$source_dir"

echo "::group::Build $id $version"
(
  cd "$source_dir"
  # rust-toolchain.toml of the plugin, if it has one, picks the Rust.
  if [ -f rust-toolchain.toml ] || [ -f rust-toolchain ]; then
    rustup toolchain install
  fi
  rustup target add wasm32-wasip2
  cargo build --locked --release --target wasm32-wasip2
)
echo "::endgroup::"

crate="$(cd "$source_dir" && cargo metadata --no-deps --format-version 1 \
  | jq -r '.packages[0].name' | tr '-' '_')"
target_dir="$(cd "$source_dir" && cargo metadata --no-deps --format-version 1 \
  | jq -r '.target_directory')"

otty-plugin-registry collect \
  --entry "plugins/$id.toml" --version "$version" --source "$source_dir" \
  --wasm "$target_dir/wasm32-wasip2/release/$crate.wasm" --out "$out"

ls -l "$out"
cat "$out/CONTRACTS"
