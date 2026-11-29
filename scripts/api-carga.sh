#!/usr/bin/env bash
# Sobe a API em modo Release na porta 5052 com um banco descartavel
# (src/ApiClinica/carga.db), recriado do zero a cada execucao.
# Equivalente ao scripts/api-carga.ps1.
# Uso (na raiz do repositorio):  bash scripts/api-carga.sh      (Ctrl+C para parar)
set -euo pipefail
cd "$(dirname "$0")/.."

rm -f src/ApiClinica/carga.db src/ApiClinica/carga.db-shm src/ApiClinica/carga.db-wal

export ASPNETCORE_URLS='http://localhost:5052'
export ConnectionStrings__Default='Data Source=carga.db'

cd src/ApiClinica
exec dotnet run -c Release --no-launch-profile
