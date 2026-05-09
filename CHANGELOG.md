# Changelog

Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning: [SemVer](https://semver.org/spec/v2.0.0.html).

## [0.1.0-alpha.1] — 2026-05-09

First public release.

### Added

- Single `pkgaxiom` CLI binary with subcommands: `scan`, `watch`,
  `log`, `prove`, `disclose`, `tuf-verify`, `version`, `help`.
- Detector chain covering nine bug classes (see README).
- npm: 92.1 % detection on the DataDog malicious-npm corpus
  (921 / 1 000 packages).
- PyPI: 73.4 % detection on the DataDog malicious-PyPI corpus
  (1 820 / 2 479 packages).
- Mechanically-verified parsers for npm tar / package.json,
  PyPI wheel / sdist, Maven POM / JAR, paired with Lean 4
  reference specifications via a 45.9 M-case bounded-exhaustive
  equivalence harness.
- Five novel detectors: PEP 517 hijack, Maven extension XML
  injection, npm git+url, GitHub Actions confused-deputy, PAX-
  LongLink chain.
- Halo2 PLONKish ZK proofs for verdict commitment (1.2 KB,
  30 ms prove, 2 ms verify) and 4-deep Poseidon-2 Merkle
  inclusion (2.9 KB, 136 ms prove, 5 ms verify).
- RFC 6962 append-only transparency log on disk with byte-level
  tamper detection.
- TUF metadata chain verifier (ed25519 signatures, freshness
  checks, downgrade detection).
- Registry-proxy decision core suitable for Verdaccio / devpi /
  Nexus integration.
- CVE-5.x / OSV / CVSS-4.0 disclosure pipeline.
- Differential parser fuzzer against `node` `JSON.parse` plus
  npm's accept criteria.

### Security

- Patched a duplicate-JSON-key parser-confusion vector
  (`ParseError::DuplicateKey`) that allowed first-key parsers to
  see a benign `postinstall` while npm executed a malicious one.
- Patched a leading-zero semver normalisation that disagreed with
  node's preserve-string semantics.
- Patched silent acceptance of unescaped control bytes (RFC 8259
  §7).
- Patched a UTF-8 byte-by-byte mojibake bug in the JSON string
  parser that broke homoglyph-typosquat detection.
- Patched empty / non-alphanumeric prerelease identifiers per
  semver §9.

### Known limitations

- No external CVE filed yet for the `node` `JSON.parse` overlong-
  UTF-8 finding (RFC 3629 violation; tracked for upstream Node
  Security WG disclosure).
- No code signing yet (Apple / Microsoft); releases ship SHA-256
  sums but no cosign / minisign signatures.
- Source is closed during the alpha pilot.

[0.1.0-alpha.1]: https://github.com/Fizan324926/pkgaxiom/releases/tag/v0.1.0-alpha.1
