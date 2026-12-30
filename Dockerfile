FROM eclipse-temurin:25-jre-noble

ARG TARGETARCH
ARG INSTALLER_VERSION=v1.0.54
ARG INSTALLER_SHA256_AMD64=4000f33360e101e86e5e6841898b6ff83a067317757283b7081e00b7f29135d5
ARG INSTALLER_SHA256_ARM64=a4f2b2346095ffac438f6085122b9e994be9478a15c9a51ae5098b3323c164ae

RUN set -eux; \
    case "$TARGETARCH" in \
        amd64) sha="$INSTALLER_SHA256_AMD64" ;; \
        arm64) sha="$INSTALLER_SHA256_ARM64" ;; \
        *) echo "unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl; \
    rm -rf /var/lib/apt/lists/*; \
    curl -fsSL -o /usr/local/bin/ftb-server-installer \
        "https://github.com/FTBTeam/FTB-Server-Installer/releases/download/${INSTALLER_VERSION}/ftb-server-linux-${TARGETARCH}"; \
    echo "$sha  /usr/local/bin/ftb-server-installer" | sha256sum -c -; \
    chmod 755 /usr/local/bin/ftb-server-installer

COPY --chmod=755 entrypoint.sh healthcheck.sh /usr/local/bin/

# FTB Evolution 2 is pack 135. Version 100690 is release 1.13.2.
ARG PACK_VERSION_ID=100690
ENV PACK_ID=135 \
    PACK_VERSION_ID=${PACK_VERSION_ID} \
    EULA=false \
    MEMORY=8G \
    JVM_OPTS="" \
    PUID=1000 \
    PGID=1000

WORKDIR /data
VOLUME /data
EXPOSE 25565/tcp

HEALTHCHECK --start-period=15m --interval=30s --timeout=10s --retries=5 \
    CMD ["/usr/local/bin/healthcheck.sh"]

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
