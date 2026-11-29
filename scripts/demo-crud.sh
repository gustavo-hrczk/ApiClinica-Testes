#!/usr/bin/env bash
# Demonstracao do CRUD de pacientes, passo a passo, contra a API ja rodando
# (veja scripts/api-carga.sh). Para em cada passo ate voce apertar Enter.
# Uso (na raiz do repositorio):  bash scripts/demo-crud.sh      (sem pausas: --direto)
set -uo pipefail

BASE="${BASE_URL:-http://localhost:5052}"
PAUSA=1; [ "${1:-}" = "--direto" ] && PAUSA=0
J='Content-Type: application/json'

verde=$'\e[32m'; vermelho=$'\e[31m'; negrito=$'\e[1m'; cinza=$'\e[90m'; fim=$'\e[0m'

# CPF valido e diferente a cada execucao (assim a demonstracao pode ser repetida).
cpf_valido() {
  local d=() i s r
  for i in 0 1 2 3 4 5 6 7 8; do d[i]=$((RANDOM % 10)); done
  s=0; for i in 0 1 2 3 4 5 6 7 8; do s=$((s + d[i] * (10 - i))); done
  r=$((s % 11)); d[9]=$(( r < 2 ? 0 : 11 - r ))
  s=0; for i in 0 1 2 3 4 5 6 7 8 9; do s=$((s + d[i] * (11 - i))); done
  r=$((s % 11)); d[10]=$(( r < 2 ? 0 : 11 - r ))
  printf '%d%d%d.%d%d%d.%d%d%d-%d%d' "${d[@]}"
}

json_campo() { python3 -c "import sys,json; print(json.load(sys.stdin).get('$1',''))" 2>/dev/null; }
bonito() {
  python3 -c '
import sys, json
texto = sys.stdin.read()
try:
    dados = json.loads(texto)
except ValueError:
    print(texto); sys.exit()
if isinstance(dados, dict) and len(str(dados.get("token", ""))) > 40:
    dados["token"] = dados["token"][:40] + "..."
print(json.dumps(dados, indent=4, ensure_ascii=False))
' 2>/dev/null || cat
}

passo=0
# chamar "descricao" status_esperado metodo url [token] [corpo]
chamar() {
  local desc="$1" esperado="$2" metodo="$3" url="$4" token="${5:-}" corpo="${6:-}"
  passo=$((passo + 1))
  echo
  echo "${negrito}[$passo] $desc${fim}"
  echo "${cinza}    $metodo $url${fim}"
  [ -n "$corpo" ] && echo "${cinza}    $corpo${fim}"
  local args=(-s -o /tmp/demo-resp -w '%{http_code}' -X "$metodo" "$BASE$url" -D /tmp/demo-head)
  [ -n "$token" ] && args+=(-H "Authorization: Bearer $token")
  [ -n "$corpo" ] && args+=(-H "$J" -d "$corpo")
  STATUS=$(curl "${args[@]}")
  RESP=$(cat /tmp/demo-resp)
  if [ "$STATUS" = "$esperado" ]; then
    echo "    ${verde}-> $STATUS (esperado $esperado)${fim}"
  else
    echo "    ${vermelho}-> $STATUS (esperado $esperado)${fim}"
  fi
  local loc; loc=$(grep -i '^location:' /tmp/demo-head | tr -d '\r')
  [ -n "$loc" ] && echo "    $loc"
  [ -n "$RESP" ] && echo "$RESP" | bonito | sed 's/^/    /'
  if [ "$PAUSA" = 1 ]; then read -r -p "${cinza}    (Enter para continuar)${fim}" _; fi
}

if ! curl -s -o /dev/null "$BASE/api/pacientes"; then
  echo "${vermelho}A API nao respondeu em $BASE. Suba antes com: bash scripts/api-carga.sh${fim}"
  exit 1
fi

CPF=$(cpf_valido)

chamar "Listar pacientes sem token" 401 GET /api/pacientes

# Login de admin (o registro devolve 400 se o usuario ja existir; tudo bem).
curl -s -o /dev/null -X POST "$BASE/api/auth/register" -H "$J" -d '{"Login":"admin","Senha":"admin123","Perfil":"admin"}'
chamar "Login como admin" 200 POST /api/auth/login "" '{"Login":"admin","Senha":"admin123"}'
TOKEN=$(echo "$RESP" | json_campo token)

chamar "Criar paciente (Create)" 201 POST /api/pacientes "$TOKEN" \
  "{\"Nome\":\"Ana Souza\",\"Email\":\"ana.souza@example.com\",\"Telefone\":\"(47) 98888-8888\",\"DataNasc\":\"1995-03-24\",\"Cpf\":\"$CPF\"}"
ID=$(echo "$RESP" | json_campo id)

chamar "Buscar o paciente criado (Read)" 200 GET "/api/pacientes/$ID" "$TOKEN"

chamar "Criar outro paciente com o mesmo CPF" 409 POST /api/pacientes "$TOKEN" \
  "{\"Nome\":\"Outra Pessoa\",\"Email\":\"outra@example.com\",\"Telefone\":\"(47) 97777-7777\",\"DataNasc\":\"1990-01-01\",\"Cpf\":\"$CPF\"}"

chamar "Criar paciente com CPF invalido" 400 POST /api/pacientes "$TOKEN" \
  '{"Nome":"Teste","Email":"teste@example.com","Telefone":"(47) 97777-7777","DataNasc":"1990-01-01","Cpf":"111.111.111-11"}'

chamar "Atualizar so o nome (Update parcial)" 200 PATCH "/api/pacientes/$ID" "$TOKEN" '{"Nome":"Ana Souza Lima"}'

# Usuario sem perfil admin, para mostrar o 403.
curl -s -o /dev/null -X POST "$BASE/api/auth/register" -H "$J" -d '{"Login":"recepcao","Senha":"recepcao123"}'
TOKEN_USUARIO=$(curl -s -X POST "$BASE/api/auth/login" -H "$J" -d '{"Login":"recepcao","Senha":"recepcao123"}' | json_campo token)
chamar "Excluir com perfil usuario (sem admin)" 403 DELETE "/api/pacientes/$ID" "$TOKEN_USUARIO"

chamar "Excluir o paciente (Delete)" 204 DELETE "/api/pacientes/$ID" "$TOKEN"

chamar "Buscar de novo o paciente excluido" 404 GET "/api/pacientes/$ID" "$TOKEN"

echo
echo "${verde}${negrito}Demonstracao concluida.${fim}"
