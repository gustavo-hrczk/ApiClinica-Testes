#!/usr/bin/env bash
# Executa um teste de carga do k6 e grava os resultados em k6/results/ao-vivo/
# (pasta ignorada pelo git, para nao sobrescrever as execucoes completas em k6/results/).
# A API precisa estar rodando (veja scripts/api-carga.sh).
# Equivalente ao scripts/carga.ps1.
# Uso (na raiz do repositorio):  bash scripts/carga.sh smoke | average-load | stress
set -euo pipefail
cd "$(dirname "$0")/.."

teste="${1:-}"
case "$teste" in
  smoke|average-load|stress) ;;
  *) echo "Uso: bash scripts/carga.sh smoke | average-load | stress"; exit 1 ;;
esac

saida=k6/results/ao-vivo
mkdir -p "$saida"

# Dashboard do k6: ao vivo em http://localhost:5665 e exportado em HTML no fim.
export K6_WEB_DASHBOARD=true
export K6_WEB_DASHBOARD_EXPORT="$saida/$teste-dashboard.html"

k6 run --summary-export="$saida/$teste-summary.json" "k6/$teste.js"
