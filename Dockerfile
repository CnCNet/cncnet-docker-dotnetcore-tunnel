# Download stage: fetch the self-contained Rowtag release
FROM debian:bookworm-slim AS download

RUN apt-get update && \
    apt-get install -y --no-install-recommends wget unzip ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Repo details
ARG OWNER=Rowtag
ARG REPO=cncnet-server
ARG BASE_URL=https://github.com/${OWNER}/${REPO}/releases/download
ARG VERSION=v4.2.0

# Download EXACT asset by architecture (TARGETARCH is set by docker buildx)
ARG TARGETARCH=amd64
RUN if [ "$TARGETARCH" = "arm64" ]; then RID=linux-arm64; else RID=linux-x64; fi && \
    wget "${BASE_URL}/${VERSION}/cncnet-server-${VERSION}-${RID}.zip" -O /tmp/cncnet.zip && \
    unzip /tmp/cncnet.zip -d /app && \
    chmod +x /app/cncnet-server

# Runtime stage: binary is self-contained, only native deps needed
FROM mcr.microsoft.com/dotnet/runtime-deps:11.0

WORKDIR /app
COPY --from=download --chown=app:app /app /app
RUN mkdir -p /logs /app/logs && chown app:app /logs /app/logs

# Drop privileges (non-root user shipped with the .NET image)
USER app

# Expose ports
EXPOSE 50000/tcp 50000/udp 50001/tcp 50001/udp 8054/udp 3478/udp

# Default environment variables
ENV SERVER_NAME="My CnCNet tunnel"
ENV PORT1=50001
ENV PORT2=50000

# Run the tunnel and tee logs
CMD ["sh", "-c", "/app/cncnet-server --name \"${SERVER_NAME}\" --maxclients 200 --port ${PORT1} --portv2 ${PORT2} 2>&1 | tee /logs/cncnet-server.log"]
