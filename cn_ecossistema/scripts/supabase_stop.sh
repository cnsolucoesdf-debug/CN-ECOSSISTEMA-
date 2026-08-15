#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# CN ECOSSISTEMA — derruba a stack local do Supabase.
#
# Uso:
#   ./supabase_stop.sh              # para os contêineres, preserva os dados
#   ./supabase_stop.sh --zerar      # para e APAGA o volume do banco
#
# CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
# ---------------------------------------------------------------------------
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ZERAR=0

for arg in "$@"; do
  case "$arg" in
    --zerar) ZERAR=1 ;;
    -h|--help) sed -n '2,10p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "argumento desconhecido: $arg" >&2; exit 2 ;;
  esac
done

if ! command -v supabase >/dev/null 2>&1; then
  echo "ERRO: Supabase CLI não encontrado." >&2
  exit 1
fi

cd "$RAIZ"

if [ "$ZERAR" -eq 1 ]; then
  echo "ATENÇÃO: isso apaga o banco local, incluindo o ledger de auditoria."
  echo "         O ledger é append-only por projeto; zerar o volume é a única"
  echo "         forma de descartá-lo, e é irreversível."
  read -r -p "Digite ZERAR para confirmar: " confirmacao
  if [ "$confirmacao" != "ZERAR" ]; then
    echo "Cancelado."
    exit 1
  fi
  supabase stop --no-backup
  echo "==> Stack parada e volume removido."
else
  supabase stop
  echo "==> Stack parada. Dados preservados — use ./supabase_start.sh para retomar."
fi
