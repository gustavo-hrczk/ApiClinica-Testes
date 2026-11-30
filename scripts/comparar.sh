#!/usr/bin/env bash
# Compara as execucoes ao vivo (k6/results/ao-vivo/) com as execucoes completas
# registradas (k6/results/). Mostra so os testes que ja rodaram ao vivo.
# Uso (na raiz do repositorio):  bash scripts/comparar.sh
set -euo pipefail
cd "$(dirname "$0")/.."

python3 - <<'EOF'
import json, os

TESTES = [('smoke', 'Smoke'), ('average-load', 'Average load'), ('stress', 'Stress')]

def carregar(caminho):
    try:
        with open(caminho) as f:
            return json.load(f)['metrics']
    except (OSError, ValueError, KeyError):
        return None

def ms(v):
    if v is None:
        return '—'
    return f'{v / 1000:.2f} s'.replace('.', ',') if v >= 1000 else f'{v:.0f} ms'

def linhas(m):
    d = lambda k: m.get(k, {})
    reprovados = [f'{metrica} {regra}' for metrica, v in m.items()
                  for regra, cruzou in (v.get('thresholds') or {}).items() if cruzou]
    return [
        ('Requisições', f"{d('http_reqs').get('count', 0):,}".replace(',', '.')),
        ('Requisições/s', f"{d('http_reqs').get('rate', 0):.1f}".replace('.', ',')),
        ('Falhas HTTP', f"{d('http_req_failed').get('value', 0) * 100:.2f}%".replace('.', ',')),
        ('Checks corretos', f"{d('checks').get('value', 0) * 100:.2f}%".replace('.', ',')),
        ('Mediana', ms(d('http_req_duration').get('med'))),
        ('p95 geral', ms(d('http_req_duration').get('p(95)'))),
        ('p95 leitura', ms(d('http_req_duration{tipo:leitura}').get('p(95)'))),
        ('p95 escrita', ms(d('http_req_duration{tipo:escrita}').get('p(95)'))),
        ('Máximo', ms(d('http_req_duration').get('max'))),
    ], ('todos aprovados' if not reprovados else 'reprovado em ' + '; '.join(reprovados))

algum = False
for chave, nome in TESTES:
    vivo = carregar(f'k6/results/ao-vivo/{chave}-summary.json')
    if vivo is None:
        continue
    algum = True
    reg = carregar(f'k6/results/{chave}-summary.json')
    (lv, tv), (lr, tr) = linhas(vivo), (linhas(reg) if reg else (None, '—'))
    print(f'\n=== {nome} ===')
    print(f"{'Métrica':<17}{'Registrado (23/11)':<22}Ao vivo")
    for i, (rotulo, valor) in enumerate(lv):
        r = lr[i][1] if lr else '—'
        print(f'{rotulo:<17}{r:<22}{valor}')
    print(f'Thresholds registrado: {tr}')
    print(f'Thresholds ao vivo:    {tv}')

if not algum:
    print('Nenhuma execucao ao vivo encontrada em k6/results/ao-vivo/.')
    print('Rode antes: bash scripts/carga.sh smoke   (ou bash scripts/carga-completa.sh)')
else:
    print('\nOs valores absolutos mudam com a maquina; compare o padrao: falhas, leitura x escrita e degradacao no stress.')
EOF
