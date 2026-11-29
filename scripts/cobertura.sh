#!/usr/bin/env bash
# Roda os testes unitarios e gera o relatorio de cobertura em coverage-report/index.html
# Uso (na raiz do repositorio):  bash scripts/cobertura.sh
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf TestResults

dotnet tool restore
dotnet test --settings tests/ApiClinica.Tests/coverlet.runsettings \
  --collect:"XPlat Code Coverage" --results-directory TestResults

dotnet reportgenerator "-reports:TestResults/*/coverage.cobertura.xml" \
  "-targetdir:coverage-report" "-reporttypes:Html;TextSummary"

echo
head -n 22 coverage-report/Summary.txt
echo
echo "Relatorio completo: coverage-report/index.html"
echo "Para abrir no navegador: bash scripts/relatorio.sh"
