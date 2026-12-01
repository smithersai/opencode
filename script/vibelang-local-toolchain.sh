#!/bin/sh
# Packs a VibeLang checkout into the local toolchain archives this repository pins.
#
#   sh script/vibelang-local-toolchain.sh /path/to/vibelang [label]
#
# Before running it, build the checkout's native compiler and runtime:
#
#   (cd typescript/tsc && go build -trimpath -o ../built/local/tsc ./cmd/tsc)
#   typescript/built/local/tsc -p packages/runtime/tsconfig.json
#
# The archives land in .vibelang-toolchain/<version>-<label>/tarballs/, which is
# ignored. The vibelang archive carries the compiler built for this machine as
# native/vibelang (the path the package resolves before any platform package),
# so the archives run only on the platform that built them. label defaults to
# the checkout's commit (jj, then git). Point the package.json pins at the
# printed directory, then run bun install.
set -eu
src=$(CDPATH= cd -- "${1:?usage: vibelang-local-toolchain.sh /path/to/vibelang [label]}" && pwd)
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
version=$(sed -n 's/^const Version = "\(.*\)"$/\1/p' "$src/typescript/tsc/internal/vibelang/identity.go")
label=${2:-$( (cd "$src" && jj log --no-graph -r @- -T 'commit_id.short(12)' 2>/dev/null) || (cd "$src" && git rev-parse --short=12 HEAD))}
full="$version-$label"
binary="$src/typescript/built/local/tsc"
[ -x "$binary" ] || { echo "missing $binary; build the compiler first" >&2; exit 1; }
[ -f "$src/packages/runtime/dist/index.js" ] || { echo "missing packages/runtime/dist; build the runtime first" >&2; exit 1; }
"$binary" --version | grep -q "VibeLang $version " || { echo "$binary is not VibeLang $version" >&2; exit 1; }

out="$root/.vibelang-toolchain/$full"
stage="$out/stage"
rm -rf "$out"
mkdir -p "$stage" "$out/tarballs"

# stage <name> <dir>: copies the files a package's manifest lists.
stage() {
  name=$1
  dir=$2
  mkdir -p "$stage/$name"
  cp "$dir/package.json" "$stage/$name/"
  for file in $(node -p 'require(process.argv[1]).files.join("\n")' "$dir/package.json"); do
    [ -e "$dir/$file" ] || continue
    mkdir -p "$stage/$name/$(dirname "$file")"
    cp -R "$dir/$file" "$stage/$name/$file"
  done
  node -e '
    const fs = require("fs"), file = process.argv[1], version = process.argv[2]
    const pkg = JSON.parse(fs.readFileSync(file, "utf8"))
    pkg.version = version
    // The native compiler ships inside the package, so no platform package is needed.
    delete pkg.optionalDependencies
    if (pkg.name === "vibelang") pkg.files.push("native", "tree-sitter")
    fs.writeFileSync(file, JSON.stringify(pkg, null, 2) + "\n")
  ' "$stage/$name/package.json" "$full"
}

stage vibelang "$src/packages/compiler"
mkdir -p "$stage/vibelang/native" "$stage/vibelang/tree-sitter"
cp "$binary" "$stage/vibelang/native/vibelang"
chmod 755 "$stage/vibelang/native/vibelang"
grammar="$src/editors/tree-sitter-vibelang"
cp "$grammar/tree-sitter.json" "$stage/vibelang/tree-sitter/"
for path in $(node -p 'require(process.argv[1]).grammars.map(g => g.path ?? ".").join("\n")' "$grammar/tree-sitter.json"); do
  mkdir -p "$stage/vibelang/tree-sitter/$path"
  cp -R "$grammar/$path/src" "$stage/vibelang/tree-sitter/$path/src"
done
stage vibelang-runtime "$src/packages/runtime"
stage vibelang-unplugin "$src/packages/unplugin"
stage vibelang-vite "$src/packages/vite"

for name in vibelang vibelang-runtime vibelang-unplugin vibelang-vite; do
  (cd "$stage/$name" && npm pack --silent --pack-destination "$out/tarballs" >/dev/null)
done
rm -rf "$stage"
# The archives carry this machine's compiler build, so their bytes differ from
# the machine that wrote bun.lock. Record their integrity in the lockfile
# entries that name this toolchain, so bun install --frozen-lockfile accepts them.
node -e '
  const fs = require("fs"), crypto = require("crypto"), path = require("path")
  const [lock, dir, prefix] = process.argv.slice(1)
  let text = fs.readFileSync(lock, "utf8")
  for (const file of fs.readdirSync(dir)) {
    const integrity = "sha512-" + crypto.createHash("sha512").update(fs.readFileSync(path.join(dir, file))).digest("base64")
    const name = prefix + "/" + file
    const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
    text = text.replace(new RegExp("(@" + escaped + "\",[^\\n]*\")sha512-[^\"]+(\"\\])", "g"), "$1" + integrity + "$2")
  }
  fs.writeFileSync(lock, text)
' "$root/bun.lock" "$out/tarballs" ".vibelang-toolchain/$full/tarballs"
ls "$out/tarballs"
echo ".vibelang-toolchain/$full/tarballs"
