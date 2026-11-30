#!/usr/bin/env bash
# Roda os tres testes de carga em sequencia (smoke -> average load -> stress, ~13 min)
# e, no fim, compara com as execucoes registradas. Feito para ficar rodando enquanto
# a apresentacao acontece. A API precisa estar rodando (bash scripts/api-carga.sh).
# Uso (na raiz do repositorio):  bash scripts/carga-completa.sh
set -uo pipefail
cd "$(dirname "$0")/.."

if ! curl -s -o /dev/null http://localhost:5052/api/pacientes; then
  echo "A API nao respondeu em http://localhost:5052. Suba antes com: bash scripts/api-carga.sh"
  exit 1
fi

inicio=$(date +%s)
for teste in smoke average-load stress; do
  echo
  echo "################  $teste  -  iniciado as $(date +%H:%M:%S)  ################"
  echo "Dashboard ao vivo: porta 5665 (recarregue a aba ao trocar de teste)"
  bash scripts/carga.sh "$teste"
  codigo=$?
  if [ "$codigo" -eq 0 ]; then
    echo ">> $teste: todos os thresholds aprovados"
  elif [ "$codigo" -eq 99 ]; then
    echo ">> $teste: algum threshold foi ultrapassado (veja as linhas com x acima)"
  else
    echo ">> $teste: o k6 terminou com erro (codigo $codigo)"
  fi
done

echo
echo "################  Comparacao com as execucoes registradas  ################"
bash scripts/comparar.sh
echo
echo "Tempo total: $(( ($(date +%s) - inicio) / 60 )) min"
