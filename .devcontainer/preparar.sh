#!/usr/bin/env bash
# Executado uma vez, quando o Codespace é criado: instala o k6 e deixa o projeto compilado.
set -euo pipefail

K6_VERSAO="2.4.0"   # mesma versão usada nas execuções registradas em k6/results/

instalar_k6() {
  local arq dir
  case "$(uname -m)" in
    x86_64) arq=amd64 ;;
    aarch64|arm64) arq=arm64 ;;
    *) echo "Arquitetura não suportada: $(uname -m)"; return 1 ;;
  esac
  dir="k6-v${K6_VERSAO}-linux-${arq}"
  echo ">> Baixando k6 v${K6_VERSAO}"
  if curl -fsSL "https://github.com/grafana/k6/releases/download/v${K6_VERSAO}/${dir}.tar.gz" -o /tmp/k6.tar.gz; then
    tar -xzf /tmp/k6.tar.gz -C /tmp
    sudo install -m 0755 "/tmp/${dir}/k6" /usr/local/bin/k6
  else
    echo ">> Download direto falhou; instalando pelo repositório oficial do k6"
    sudo gpg -k >/dev/null 2>&1 || true
    sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg \
      --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
    echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" \
      | sudo tee /etc/apt/sources.list.d/k6.list >/dev/null
    sudo apt-get update -qq
    sudo apt-get install -y -qq k6
  fi
}

command -v k6 >/dev/null || instalar_k6
command -v python3 >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq python3; }

echo ">> Restaurando dependências e compilando"
dotnet restore
dotnet tool restore
dotnet build --no-restore
dotnet build --no-restore -c Release src/ApiClinica

chmod +x scripts/*.sh

echo
echo "Pronto: $(dotnet --version | sed 's/^/.NET SDK /') · $(k6 version | head -n 1)"
echo "Roteiro de execução: docs/execucao-no-navegador.md"
