# Contributing

The pkgaxiom **source code** is closed during the alpha pilot, so PRs
to the source aren't possible yet. The public repo accepts contributions
to:

- this README, CHANGELOG, SECURITY.md, install.sh
- documentation under `docs/`
- the GitHub Actions / GitLab CI integration recipes

Issues are open for everything: bug reports, false positives, feature
requests, integration help, packaging requests (Homebrew, Nix, AUR, ...).

## Reporting a bug

Open an issue at <https://github.com/Fizan324926/pkgaxiom/issues>
and include:

1. The pkgaxiom version (`pkgaxiom version`).
2. Your OS + arch (`uname -a`).
3. The exact command you ran.
4. The full stdout + exit code.
5. The package or input that triggered the issue (if shareable).

For false positives, include the package name and version. We'll
investigate and add a regression test before patching.

For false negatives where a known-malicious package is not flagged,
the most useful report is a minimal reproducer (a test package
directory) and a citation to the public report of the original
incident if there is one.

## Reporting a security vulnerability

See [SECURITY.md](SECURITY.md). Do not file public issues for these.

## Suggesting a feature

Open an issue. If the feature requires deep architectural changes,
expect a longer discussion before any commitment to ship.

## Working on documentation

Fork, edit, open a PR. Same guarantees as any other documentation
project.

## Working on integration recipes

`docs/integrations/` is open to PRs for new ecosystems (Verdaccio,
devpi, Nexus, JFrog, npm Enterprise, Artifactory, …). The decision
core API is stable; you only need to wire its `decide()` output
into your registry's hook layer.

## Code of conduct

[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). Adapted from the
Contributor Covenant 2.1.

## When source goes public

When the alpha pilot ends and the source goes public, this file
will expand with a developer-setup section (toolchain, test
runner, audit gate, formatting). For now the public surface is
documentation + integration recipes.
