# Security policy

## Reporting a vulnerability in pkgaxiom

If you discover a security issue in **pkgaxiom itself** (the binary,
the detector logic, or the verified parsers), please do not file a
public GitHub issue.

Instead, send an encrypted email to **`security@pkgaxiom.dev`** (or
the project maintainer's GPG-published key) with:

1. A short description of the issue
2. A reproducer (the smallest input that demonstrates the bug)
3. Your assessment of impact
4. Whether you'd like public credit

We commit to:

- Acknowledging receipt within **72 hours**.
- Triaging within **7 days**.
- Releasing a fix within **30 days** for critical issues
  (90 days for medium, no SLA for low).
- Coordinating CVE assignment if you'd like one.

We participate in coordinated disclosure on standard 90-day
timelines; we will not publicly disclose your finding before our
fix lands unless we agreed otherwise.

## Reporting a vulnerability **found by** pkgaxiom

If pkgaxiom flags a real malicious package on a public registry,
please report it to **the registry operator first** (npm, PyPI,
Maven Central):

- npm: <https://www.npmjs.com/support>
- PyPI: <https://pypi.org/security/> (or `security@python.org`)
- Maven Central: <https://central.sonatype.org/faq/report-issues/>

After the registry takes the package down, file a CVE via:

- GitHub Security Advisory (the easiest path) — works for any
  GitHub-hosted dependency.
- MITRE CVE Numbering Authority (CNA) — <https://cveform.mitre.org/>
- OSV — <https://google.github.io/osv.dev/data.html#contributing>

`pkgaxiom disclose --finding finding.json` will emit the CVE-5.x
JSON, OSV JSON, and a markdown writeup ready for any of the above.

## Supported versions

Only the **latest minor release** receives security updates during
the alpha cycle.  When pkgaxiom reaches v1.0, we will adopt a
formal LTS policy.

| Version           | Supported          |
|-------------------|--------------------|
| 0.1.0-alpha.x     | ✓                  |
| < 0.1.0           | ✗                  |

## Threat model

`pkgaxiom` is a **detector**, not a sandbox.  It assumes:

- The user runs `pkgaxiom scan` **before** `npm install` /
  `pip install` / `mvn` actually execute the package.
- The user trusts the binary they downloaded (verify SHA-256;
  cosign signing in v0.1.0-beta).
- The local filesystem is not under attacker control.

`pkgaxiom` does **not** protect against:

- Attackers who can modify the `pkgaxiom` binary itself.
- Compromise of the `pkgaxiom` build pipeline (mitigated in
  v0.1.0-beta with reproducible builds + cosign).
- Runtime sandbox escape (out of scope — we're a static analyzer).

If you need runtime sandboxing, layer pkgaxiom **with** a
sandbox like Bubblewrap / Firejail / gVisor.

## Cryptographic primitives

`pkgaxiom` uses:

- **SHA-256** (RustCrypto `sha2`) for hash chains and the RFC 6962
  transparency log.
- **ed25519** (`ed25519-dalek` 2.x) for TUF metadata signatures.
- **BLAKE3** (`pkgaxiom-blake3-hacl`, hand-translated from the
  HACL\* verified C reference) for L1 commit-chain hashes.
- **Halo2 / Pasta `Fp`** (IPA polynomial commitments) for ZK
  verdict + Merkle-inclusion proofs.

If you spot a misuse of any of these primitives, please report it
under the policy above.
