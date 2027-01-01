# Archive · safe inspection before extraction

The initial implementation inspects and verifies a conservative in-memory ZIP32 subset. Qualification is pending. `Inspect`, `Path` and `PathWith` validate metadata only; `Read` validates actual output length and CRC before publishing. Callers provide disjoint arrays and keep source immutable during each call. See the README for the supported subset and resource limits.

## Remaining work

- [ ] Qualify stored and DEFLATE ZIP32 fixtures and malformed inputs under all supported profiles, including independent producers and boundary-sized archives.
- [ ] Consider separately specified support for ZIP64, descriptors, extras, comments and other file types. Preserve exact bounds and local/central agreement.
- [ ] Implement bounded read-only ustar listing with checksum, padding and truncation checks.
- [ ] Keep filesystem extraction unavailable until a checked directory-relative host API supports no-follow creation, safe publication and symlink-race tests. Never imply whole-archive rollback.

## Oberon Patterns review

The metadata scan follows the handbook’s live-prefix rule: only the supplied `used` span is read. `Read` stages data in caller scratch and publishes only after size, extent and CRC checks, following preflight and commit. `Large.ob` exercises caller-selected entry budgets, long paths and atomic short-buffer refusal. No caller buffers are retained; every operation revalidates its source. No new handbook entry is proposed.
