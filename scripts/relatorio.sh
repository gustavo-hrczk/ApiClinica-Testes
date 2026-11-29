#!/usr/bin/env bash
# Serve uma pasta de relatorios em http://localhost:8000. No Codespaces, a porta 8000
# aparece na aba PORTS; clique no icone de globo para abrir.
# Uso (na raiz do repositorio):
#   bash scripts/relatorio.sh              -> relatorio de cobertura (coverage-report/)
#   bash scripts/relatorio.sh k6/results   -> dashboards do k6 (abra o arquivo .html desejado)
# Ctrl+C para parar.
set -euo pipefail
cd "$(dirname "$0")/.."

pasta="${1:-coverage-report}"

if [ ! -d "$pasta" ]; then
  echo "Pasta $pasta nao encontrada."
  [ "$pasta" = coverage-report ] && echo "Gere o relatorio antes: bash scripts/cobertura.sh"
  exit 1
fi

echo "Servindo $pasta em http://localhost:8000  (Ctrl+C para parar)"
python3 -m http.server 8000 --directory "$pasta"
