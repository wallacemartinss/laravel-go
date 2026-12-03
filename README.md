# Laravel Go — ambiente de DEV + imagem de produção

Laravel Go (beta) na rede `devhub`, usando a estrutura dela: Postgres `postgres` (banco `laravel_go`) e Redis `redis` (DBs 10 e 11), de `/opt/docker`.

| Serviço | Container | No host |
|---|---|---|
| App (`laravel dev`: server + queue + vite) | `laravel-go` | http://localhost:8010 · Vite :5183 |
| Postgres (compartilhado) | `postgres` | banco `laravel_go` |
| Redis (compartilhado) | `redis` | DB 10 (default) e 11 (cache) |

```sh
docker compose up -d                      # o app sobe rodando `laravel dev` (reload ao salvar .go)
docker compose logs -f laravel-go
docker exec -it -w /workspace/app laravel-go bash
docker exec -w /workspace/app laravel-go laravel migrate
docker exec -w /workspace/app laravel-go go test ./...
```

Notas de dev:
- `SERVER_HOST=0.0.0.0` vem do compose (o padrão é 127.0.0.1). O Vite lê `VITE_SERVER_HOST` em `app/vite.config.ts`, porta 5183.
- Não use `server.origin` no Vite: o laravel-vite-plugin restringe o CORS a ela e a página fica em branco.
- Terreno WebGPU da tela inicial: ver `apresentacao.sh` do projeto Laravel Rust (Chrome na NVIDIA).

## Imagem de produção (GHCR)

Todo push na `main` dispara `.github/workflows/docker-publish.yml` e publica `ghcr.io/wallacemartinss/laravel-go` com `latest` e `main-<sha>` (tag `vX.Y.Z` gera `X.Y.Z` e `X.Y`). O deploy é feito no Kronn.

A imagem tem só o binário estático (views, migrações e schema embutidos), `public/` e `storage/`; roda como uid 10001 na porta **8000**, healthcheck em `/up`. O comando padrão migra (`RUN_MIGRATIONS=true`) e sobe o servidor; para worker use o comando `queue:work` com `RUN_MIGRATIONS=false`.

`.env` de produção (formato do Laravel Go — **não** o do Laravel PHP):

```ini
APP_NAME="laravel-go"
APP_ENV=production
APP_KEY=base64:...            # docker run --rm --entrypoint /srv/app/app ghcr.io/wallacemartinss/laravel-go key:generate --show
APP_DEBUG=false
APP_URL=https://SEU-DOMINIO   # obrigatório certo: outro host recebe 400
LOG_CHANNEL=stderr            # stack/single não existem
LOG_LEVEL=warning
DATABASE_URL=postgres://USUARIO:SENHA@HOST:5432/BANCO   # é o único que vale; DB_HOST/DB_* são ignorados
SESSION_DRIVER=database
CACHE_STORE=redis
QUEUE_CONNECTION=redis
REDIS_URL=redis://:SENHA@HOST:6379                      # REDIS_HOST/PASSWORD/PORT são ignorados
REDIS_DB=0
REDIS_CACHE_DB=1
MAIL_MAILER=log
```

Não coloque `DB_CONNECTION=pgsql`: no Laravel Go, `DB_CONNECTION` é o nome de uma conexão definida no código, não o driver. No compose do Kronn, a porta do app tem que ser **8000** (ou defina `SERVER_PORT` igual à porta do Kronn).
