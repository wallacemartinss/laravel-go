#!/bin/sh
# Sobe o servidor (padrão) ou qualquer comando do app: `queue:work`, `schedule:run`, `migrate --force`...
# Com RUN_MIGRATIONS=true (padrão), o container web migra antes de servir.
# Em worker de fila/scheduler, use RUN_MIGRATIONS=false para só um container migrar.
set -e
cd /srv/app
if [ "${1:-serve}" = "serve" ]; then
  [ "${RUN_MIGRATIONS:-true}" = "true" ] && ./app migrate --force
  exec ./app
fi
exec ./app "$@"
