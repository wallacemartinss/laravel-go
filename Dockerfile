# syntax=docker/dockerfile:1.7
# Imagem de PRODUÇÃO do Laravel Go (publicada no GHCR pela esteira; deploy no Kronn).
# Contexto de build = raiz do repo; o app fica em app/.

# 1) Assets do frontend (Vite → public/build)
FROM node:24-bookworm-slim AS assets
WORKDIR /src
COPY app/package.json app/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund
COPY app/ ./
RUN npm run build

# 2) Binário (views, migrações e schema vão embutidos via go:embed)
FROM golang:1-bookworm AS build
WORKDIR /src
ENV CGO_ENABLED=0 GOOS=linux GOARCH=amd64
COPY app/go.mod app/go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
COPY app/ ./
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go build -trimpath -ldflags="-s -w" -o /out/app .

# 3) Runtime: binário + public/ + storage/
FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates tzdata curl \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --create-home --home-dir /home/app app
WORKDIR /srv/app
COPY --from=build /out/app /srv/app/app
COPY --from=assets /src/public /srv/app/public
COPY docker/entrypoint.sh /usr/local/bin/entrypoint
RUN mkdir -p storage/app storage/framework storage/logs && chown -R app:app storage && chmod +x /usr/local/bin/entrypoint
USER app

ENV APP_ENV=production \
    APP_DEBUG=false \
    LOG_CHANNEL=stderr \
    SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8000 \
    RUN_MIGRATIONS=true \
    TZ=America/Sao_Paulo

EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --start-period=20s --retries=3 \
  CMD curl -fsS "http://127.0.0.1:${SERVER_PORT}/up" >/dev/null || exit 1

ENTRYPOINT ["entrypoint"]
CMD ["serve"]
