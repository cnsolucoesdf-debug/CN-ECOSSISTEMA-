#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# CN ECOSSISTEMA — sobe a stack local do Supabase e aplica o schema.
#
# Uso:
#   ./supabase_start.sh            # sobe e aplica o DDL
#   ./supabase_start.sh --sem-ddl  # só sobe a stack
#
# CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
# ---------------------------------------------------------------------------
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DDL="$RAIZ/cn_ecossistema_completo_v2.sql"
APLICAR_DDL=1

for arg in "$@"; do
  case "$arg" in
    --sem-ddl) APLICAR_DDL=0 ;;
    -h|--help) sed -n '2,10p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "argumento desconhecido: $arg" >&2; exit 2 ;;
  esac
done

echo "==> CN Ecossistema — subindo Supabase local"

if ! command -v supabase >/dev/null 2>&1; then
  echo "ERRO: Supabase CLI não encontrado." >&2
  echo "      npm install -g supabase" >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "ERRO: Docker não está rodando. Inicie o Docker e tente de novo." >&2
  exit 1
fi

cd "$RAIZ"

if [ ! -d "supabase" ]; then
  echo "==> Projeto Supabase não inicializado. Rodando 'supabase init'."
  supabase init
fi

supabase start

echo
echo "==> Stack no ar. Credenciais locais:"
supabase status

if [ "$APLICAR_DDL" -eq 1 ]; then
  if [ ! -f "$DDL" ]; then
    echo "AVISO: DDL não encontrado em $DDL — pulando." >&2
  else
    DB_URL="$(supabase status --output json 2>/dev/null | grep -o '"DB_URL":"[^"]*"' | cut -d'"' -f4 || true)"
    DB_URL="${DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"

    echo
    echo "==> Aplicando $DDL"
    psql "$DB_URL" -v ON_ERROR_STOP=1 -f "$DDL"

    echo "==> Verificando integridade do ledger"
    psql "$DB_URL" -c "select count(*) filter (where not ok) as elos_quebrados from auditoria.verificar_cadeia();"
  fi
fi

echo
echo "==> Pronto. Studio: http://127.0.0.1:54323"
