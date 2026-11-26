# Inherited Effect 4.1.0 Dependency-Upgrade Test Edits

This disclosure separates the eight test-file edits introduced by the inherited
Effect `4.1.0` dependency-upgrade commit (`d12bc9c95c`, `deps: upgrade effect to
4.1.0`, parent `891a020bcc`) from subsequent VibeLang migration changes
(`smithersai/vibelang#345`).

The verbatim raw unified diff for all eight files is preserved in
[`.vibelang/inherited-effect-upgrade-test-diffs.patch`](./inherited-effect-upgrade-test-diffs.patch)
and can be reproduced directly with:

```sh
jj diff -r d12bc9c95c --git \
  packages/ai/test/recorded-test.ts \
  packages/cli/test/updater-install.test.ts \
  packages/core/test/database-migration.test.ts \
  packages/core/test/fixture/spawn.ts \
  packages/core/test/plugin/provider-azure.test.ts \
  packages/core/test/workspace.test.ts \
  packages/httpapi-codegen/test/generated/session.ts \
  packages/httpapi-codegen/test/write.test.ts
```

## Summary of the 8 Effect 4.1.0 API-compatibility test edits

| File | Diff | Reason (Effect 4.0 -> 4.1 API change) |
| --- | --- | --- |
| `packages/ai/test/recorded-test.ts` | `+2/-2` | `NodeSocket.layerWebSocketConstructorWS` -> `NodeWS.layerWebSocketConstructor` |
| `packages/cli/test/updater-install.test.ts` | `+3/-3` | `ChildProcess.StandardCommand.args` widened; stringify via `String(...)` / `.map(String)` |
| `packages/core/test/database-migration.test.ts` | `+1/-0` | Added required `driver: "sqlite-bun"` field to SQLite client fixture |
| `packages/core/test/fixture/spawn.ts` | `+1/-1` | `command.args` -> `command.args.map(String)` |
| `packages/core/test/plugin/provider-azure.test.ts` | `+3/-2` | `command.args` -> `command.args.map(String)` |
| `packages/core/test/workspace.test.ts` | `+1/-1` | `command.args.at(3)` -> `String(...)` |
| `packages/httpapi-codegen/test/generated/session.ts` | `+1/-1` | `Omit<Parameters<RawGroup["configure"]>[0], "responseMode">` for updated Effect HttpApi client signature |
| `packages/httpapi-codegen/test/write.test.ts` | `+1/-1` | `FileSystem.File.Info.dev` changed from `number` (`0`) to `bigint` (`0n`) |
