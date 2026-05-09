# pkgaxiom container image — distroless, statically-linked, ~ 8 MB.
#
# Built by CI from a prebuilt linux-x86_64 binary and pushed to
# ghcr.io/Fizan324926/pkgaxiom on every tagged release.
#
# Usage:
#   docker pull ghcr.io/Fizan324926/pkgaxiom:latest
#   docker run --rm -v "$PWD":/work \
#     ghcr.io/Fizan324926/pkgaxiom \
#     scan --package-path /work/my-package
#
# The image is non-root by default (uid 65532).

FROM gcr.io/distroless/cc-debian12:nonroot

LABEL org.opencontainers.image.title="pkgaxiom"
LABEL org.opencontainers.image.description="Verified package supply-chain detector"
LABEL org.opencontainers.image.source="https://github.com/Fizan324926/pkgaxiom"
LABEL org.opencontainers.image.licenses="Apache-2.0"

COPY pkgaxiom /usr/local/bin/pkgaxiom

WORKDIR /work
ENTRYPOINT ["/usr/local/bin/pkgaxiom"]
CMD ["help"]
