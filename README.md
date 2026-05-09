# pkgaxiom

A static analyzer for npm, PyPI, and Maven packages. Refuses to let
malicious code reach `npm install`, `pip install`, or `mvn package`.

```
pkgaxiom scan --package-path ./node_modules/some-pkg
```

```json
{"package":"some-pkg","verdict":"block","reason":"manifest: install-time postinstall script: classify=Malicious"}
```

Exit code: `0` Allow, `1` Block, `2` Quarantine.

## Install

### Linux / macOS one-liner

```sh
curl -fsSL https://raw.githubusercontent.com/Fizan324926/pkgaxiom/main/install.sh | sh
```

The installer downloads the binary for your platform from the
[releases page](https://github.com/Fizan324926/pkgaxiom/releases),
verifies its SHA-256, and drops it in `~/.local/bin`.

### Manual download

| Platform | Asset |
|---|---|
| Linux x86-64 | [`pkgaxiom-linux-x86_64.tar.gz`](https://github.com/Fizan324926/pkgaxiom/releases/latest/download/pkgaxiom-linux-x86_64.tar.gz) |
| Linux arm64 | [`pkgaxiom-linux-aarch64.tar.gz`](https://github.com/Fizan324926/pkgaxiom/releases/latest/download/pkgaxiom-linux-aarch64.tar.gz) |
| macOS x86-64 | [`pkgaxiom-macos-x86_64.tar.gz`](https://github.com/Fizan324926/pkgaxiom/releases/latest/download/pkgaxiom-macos-x86_64.tar.gz) |
| macOS arm64 | [`pkgaxiom-macos-aarch64.tar.gz`](https://github.com/Fizan324926/pkgaxiom/releases/latest/download/pkgaxiom-macos-aarch64.tar.gz) |
| Windows x86-64 | [`pkgaxiom-windows-x86_64.zip`](https://github.com/Fizan324926/pkgaxiom/releases/latest/download/pkgaxiom-windows-x86_64.zip) |

Each artefact ships a matching `.sha256` file.

### Container

```sh
docker pull ghcr.io/fizan324926/pkgaxiom:latest
docker run --rm -v "$PWD":/work ghcr.io/fizan324926/pkgaxiom \
  scan --package-path /work/my-package
```

## What it catches

Nine attack classes. Detection rate on confirmed-malicious corpora:

| Corpus | Hit rate |
|---|---|
| 1 000 npm packages (DataDog malicious-software-packages-dataset) | 92.1 % |
| 2 479 PyPI packages (DataDog) | 73.4 % |

| Class | Example |
|---|---|
| Install-time RCE | `"postinstall": "curl http://… \| sh"` |
| CI token exfiltration | postinstall reads `GITHUB_TOKEN`, POSTs to webhook.site |
| Heavy obfuscation | `exec(b64decode(...))` in PyPI `__init__.py` |
| Embedded native binary | Mach-O / ELF / PE bundled in tarball |
| Typosquats | `lodassh` (Levenshtein-1 of `lodash`) |
| Dependency confusion | PEP 517 `requires` direct-reference URL |
| Parser confusion | duplicate JSON keys (npm sees one, scanner sees another) |
| Path traversal | tar PAX-LongLink chain escape |
| Build-system hijack | `.mvn/extensions.xml` with no-TLD groupId |

Every class has a worked end-to-end demo with a sandboxed victim
and a fake exfil server proving both the attack and the catch.

The 7.9 % npm miss is dominated by Mach-O binaries hidden inside
macOS `.app` bundles. The 26.6 % PyPI miss is dominated by
dependency-confusion stub packages whose malice is "the package
exists" rather than any code shipped — that detection requires
external context (the victim's private namespace).

## How it works

```
                       npm publish / pip publish / mvn deploy
                                      |
                                      v
                          public registry caches the package
                                      |
   +----------------------------------+----------------------------------+
   |              consumer side       |                                  |
   |                                  v                                  |
   |    npm install / pip install / mvn package                          |
   |                                  |                                  |
   |       +--------------------------+-------------------------+        |
   |       |              pkgaxiom decision pipeline             |       |
   |       |                                                     |       |
   |       |   1. parse manifest        (verified parser)        |       |
   |       |   2. install-hook scan     (lifecycle scripts)      |       |
   |       |   3. novel-class detectors (PEP 517, mvn ext, ...)  |       |
   |       |   4. tarball walk          (obfuscation, binaries)  |       |
   |       |   5. import-time AST       (top-level effects)      |       |
   |       |   6. typosquat oracle      (Levenshtein-1)          |       |
   |       |   7. TUF binding           (if metadata supplied)   |       |
   |       |                                                     |       |
   |       |   verdict in {Allow, Block(reason), Quarantine}     |       |
   |       +--------------------------+--------------------------+       |
   |                                  |                                  |
   |       +--------------------------+--------------------------+       |
   |       v                                                     v       |
   |  Allow:  install proceeds                Block:  exit 1, install    |
   |                                          aborts                     |
   +---------------------------------------------------------------------+
```

The pipeline is short-circuit: the first non-Allow verdict ends
the chain. Suspicious findings can escalate when a later stage
sees a stronger signal (e.g. install-hook = Suspicious + GitHub
Actions confused-deputy match = Block).

## Architecture

Seven layers, named L0–L6.

```
   L6   ZK attestation         Halo2 PLONKish (verdict + Merkle inclusion)
   L6   transparency log       RFC 6962 append-only on disk
   L5   behavioural detectors  install-hook, typosquat, novel-attack-class
   L5   import-time AST        module-level network/exec/fs effects
   L4   resolver + version     SAT resolver, OSV propagation
   L3   source <-> binary      path-set, install-trace, sym-diff (angr)
   L2   provenance             in-toto / Sigstore-shaped envelopes
   L1   format parsers         tar, wheel, sdist, jar, pom, package.json
   L0   acquisition            BLAKE3 hash chain over fetch transcripts
```

Each parser carries a Lean 4 reference specification. A
bounded-exhaustive equivalence harness runs **45.9 million** input
cases comparing the Rust implementation against the Lean spec and
asserts zero divergence. Source for the Lean side will go public
along with the Rust source after the alpha cycle.

The **L6 ZK substrate** is a real Halo2 PLONKish circuit over the
Pasta `Fp` field with the IPA polynomial-commitment backend
(no trusted setup). At depth-4 with Poseidon-2 inner hash:

| | Time | Size |
|---|---|---|
| Key generation (one-time) | ~ 250 ms | — |
| Prove (per inclusion) | ~ 136 ms | 2 880 B |
| Verify (per inclusion) | ~ 4.6 ms | — |

This lets you publish a daily attestation that "every package my
team installed today was scanned and not Blocked" without
revealing which packages your team actually uses. The transparency
log on disk is byte-level tamper-evident: any retroactive edit to
`leaves.bin` desynchronises the head hash chain on the next
`pkgaxiom log verify-chain`.

## What's different from Phylum / Socket / Snyk / OSSF Scorecard

| Capability | pkgaxiom | Phylum | Socket | Snyk | OSSF |
|---|---|---|---|---|---|
| Mechanically-verified parsers | yes | no | no | no | no |
| PEP 517 build-backend hijack | yes | no | no | no | no |
| Maven `extensions.xml` injection | yes | no | no | no | no |
| GitHub Actions confused-deputy via transitive npm dep | yes | partial | no | no | no |
| PAX-LongLink tar escape | yes | no | no | no | no |
| Real ZK supply-chain attestation | yes | no | no | no | no |
| RFC 6962 transparency log on disk | yes | no | no | no | partial (Sigstore) |
| Differential-fuzz against the registry's own parser | yes | no | no | no | no |
| Open detection logic | alpha | no | no | no | yes |

## Use it in CI

### GitHub Actions

```yaml
- name: pkgaxiom scan
  run: |
    curl -fsSL https://raw.githubusercontent.com/Fizan324926/pkgaxiom/main/install.sh | sh
    ~/.local/bin/pkgaxiom scan --package-path ./pkg
```

A reusable composite action ships in `v0.1.0-beta`.

### GitLab CI

```yaml
include:
  - remote: https://raw.githubusercontent.com/Fizan324926/pkgaxiom/main/gitlab-ci/pkgaxiom-scan.yml

pkgaxiom-scan:
  variables:
    PKGAXIOM_PACKAGE_PATH: ./pkg
```

### Verdaccio (private npm proxy)

Add a `before_publish` middleware that shells out to
`pkgaxiom scan`. The decision core doesn't bind a specific HTTP
server, so the same approach works for devpi (Python) and Nexus
(Maven). Sample wiring lives in
<https://github.com/Fizan324926/pkgaxiom/tree/main/docs/integrations>.

## Subcommands

```
pkgaxiom scan        --package-path <DIR> [--artefact <FILE>] [--ecosystem npm|pypi|maven]
pkgaxiom watch       <CHANGES-EVENT-JSON>
pkgaxiom log         append <ROOT> <DATA-FILE>
                     root <ROOT>
                     inclusion-proof <ROOT> <INDEX>
                     verify-chain <ROOT>
pkgaxiom prove       --verdict <0..4> --blinding <INT>
pkgaxiom disclose    --finding <JSON-FILE> [--cve <ID>] [--osv <ID>]
pkgaxiom tuf-verify  --root <root.json> --timestamp ... --snapshot ... --targets ...
pkgaxiom version
pkgaxiom help        [<command>]
```

`pkgaxiom help <command>` gives the full per-command options.

## Status

**v0.1.0-alpha.1** — first public release.

| | |
|---|---|
| Detection logic | Production-grade. 40 deterministic gate checks pass on every release; 9/9 end-to-end attack-and-defence demos pass. |
| Multi-platform builds | Linux x86-64 / arm64, macOS x86-64 / arm64, Windows x86-64. |
| Code signing | Not yet (planned for `v0.1.0-beta`). Releases ship SHA-256 sums. |
| Source code | Closed during the alpha pilot. Apache-2.0 binary distribution. |

## Reporting issues

- **Bugs / false positives**: open an issue at
  <https://github.com/Fizan324926/pkgaxiom/issues>.
- **Security vulnerabilities in pkgaxiom itself**: see
  [SECURITY.md](SECURITY.md). Do not file these as public issues.
- **Malicious packages found by pkgaxiom**: report to the registry
  (npm / PyPI / Maven Central) first, then file a CVE via GitHub
  Security Advisory or MITRE. `pkgaxiom disclose` produces the
  CVE/OSV bundle for you.

## Licence

[Apache-2.0](LICENSE).
