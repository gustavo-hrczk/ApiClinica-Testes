# Execução pelo navegador — roteiro para o dia da apresentação

Este roteiro permite **demonstrar tudo ao vivo sem instalar nada** na máquina da sala: nem .NET, nem k6, nem Git. Basta um navegador e o login no GitHub.

São dois caminhos. Prepare os dois na véspera:

| | Caminho A — Codespaces (principal) | Caminho B — GitHub Actions (plano B) |
| --- | --- | --- |
| O que é | Um computador Linux na nuvem, com editor e terminal no navegador | Uma execução automática nos servidores do GitHub |
| O que demonstra | CRUD ao vivo, testes, relatório de cobertura, smoke com dashboard | Testes, cobertura e smoke, com log e resumo |
| Interação | Total: vocês digitam os comandos | Um clique em "Run workflow" e acompanham o log |
| Tempo na hora | ~1 min para reabrir o Codespace já criado | ~1 a 2 min do clique ao resultado |

> Os testes longos (average load, 5 min; stress, 6 min) continuam sendo apresentados pelas execuções completas registradas em `k6/results/`, como o enunciado permite. Se sobrar tempo, dá para rodá-los no Codespace, mas os números serão diferentes dos registrados, porque a máquina é outra.

---

## Antes do dia (uma vez só, ~10 minutos)

1. **Garanta que estes arquivos estão no branch que vocês vão usar** (de preferência o `main`): a pasta `.devcontainer/`, o arquivo `.github/workflows/demonstracao.yml` e os scripts `.sh` em `scripts/`.
2. **Crie o Codespace na véspera.** A primeira criação leva de 3 a 5 minutos, porque instala o .NET 10 e o k6 e compila o projeto. No dia, só reabre.
   1. No GitHub, abra o repositório e clique em **Code** → aba **Codespaces** → **Create codespace on main**.
   2. Espere o terminal mostrar `Pronto: .NET SDK 10.0.x · k6 v2.4.0`.
   3. Faça um ensaio completo do Caminho A (abaixo).
   4. Feche a aba. O Codespace para sozinho após 30 minutos sem uso e **fica guardado**, com tudo instalado.
3. **Rode o Caminho B uma vez** (aba **Actions** → **Demonstração** → **Run workflow**) para confirmar que fica verde.
4. **Anote o login do GitHub** de quem vai apresentar. Na sala, é só entrar em github.com com ele.

Cota gratuita: contas pessoais do GitHub têm 120 horas-núcleo de Codespaces por mês (60 horas na máquina de 2 núcleos). O ensaio e a apresentação gastam bem menos de 2 horas.

---

## Caminho A — Codespaces (no dia)

**Reabrir:** github.com → repositório → **Code** → **Codespaces** → clique no Codespace criado na véspera. Em cerca de 1 minuto abre o editor com o terminal embaixo.

Dica: use **Ctrl + `** para mostrar ou esconder o terminal e o botão **+** do terminal para abrir um segundo. Aumente a fonte com **Ctrl +** se a sala for grande.

### 1. Subir a API (terminal 1)

```bash
bash scripts/api-carga.sh
```

Espere a linha `Now listening on: http://localhost:5052`. Deixe esse terminal rodando.

### 2. Demonstrar o CRUD (terminal 2)

Duas opções; escolham uma.

**Opção 1 — script guiado.** Mostra cada requisição, o código esperado e o obtido (verde = igual) e para até vocês apertarem Enter:

```bash
bash scripts/demo-crud.sh
```

| Passo | Requisição | Esperado |
| --- | --- | --- |
| 1 | Listar pacientes sem token | 401 |
| 2 | Login como admin | 200 + token |
| 3 | Criar paciente | 201 + Location, sem o CPF na resposta |
| 4 | Buscar o paciente criado | 200 |
| 5 | Criar outro com o mesmo CPF | 409 |
| 6 | Criar com CPF inválido | 400 |
| 7 | Atualizar só o nome | 200, demais campos intactos |
| 8 | Excluir com perfil usuario | 403 |
| 9 | Excluir com admin | 204 |
| 10 | Buscar de novo | 404 |

O script gera um CPF novo a cada execução, então pode ser repetido quantas vezes quiserem.

**Opção 2 — clicando nas requisições.** Abra `src/ApiClinica/ApiClinica.http` e clique em **Send Request** acima de cada requisição, de cima para baixo. A resposta aparece ao lado. O token do login e o id do paciente criado são usados automaticamente nas requisições seguintes. (Como o CPF é fixo nesse arquivo, para repetir é preciso reiniciar a API, que recria o banco.)

### 3. Rodar os testes unitários e gerar a cobertura (terminal 2)

```bash
bash scripts/cobertura.sh
```

Leva uns 30 segundos. No fim aparecem `Passed! - Failed: 0, Passed: 172` e o resumo com `Line coverage: 100%`.

### 4. Abrir o relatório de cobertura

```bash
bash scripts/relatorio.sh
```

Aparece um aviso no canto da tela com o botão **Open in Browser**. Se não aparecer: aba **PORTS** (ao lado do terminal) → linha **8000 — Relatório de cobertura** → ícone de globo. Mostre a tabela com todas as classes em 100% e entre em `ConsultaService` para ver as linhas verdes. Depois, **Ctrl+C** para parar o servidor.

### 5. Rodar o smoke test do k6 (terminal 2, com a API ainda rodando no terminal 1)

```bash
bash scripts/carga.sh smoke
```

Dura cerca de 40 segundos. Enquanto roda, abra o dashboard ao vivo: aviso **Open in Browser** ou aba **PORTS** → **5665 — Dashboard do k6**. No fim, mostre os thresholds com ✓ e os checks das respostas de erro (`sem token: 401`, `cpf duplicado: 409`…).

Os resultados ao vivo vão para `k6/results/ao-vivo/`, que o git ignora: as execuções completas em `k6/results/` não são sobrescritas.

### 6. Apresentar average load e stress

Mostre os resultados registrados pelos slides ou, no Codespace, pelos dashboards completos:

```bash
bash scripts/relatorio.sh k6/results
```

Abra a porta **8000** (aviso **Open in Browser** ou aba **PORTS**) e clique em `average-load-dashboard.html` ou `stress-dashboard.html`. **Ctrl+C** para parar.

---

## Caminho B — GitHub Actions (plano B)

Use se o Codespace não abrir ou demorar.

1. github.com → repositório → aba **Actions**.
2. À esquerda, **Demonstração** → botão **Run workflow** → **Run workflow**.
3. Clique na execução que aparece. Há dois blocos rodando em paralelo:
   - **Testes unitários e cobertura** — abra o passo *Rodar os testes com cobertura* para mostrar os 172 testes passando;
   - **Smoke test (k6)** — abra o passo *Rodar o smoke test* para mostrar a saída do k6.
4. Quando terminar (~1 a 2 min), a página da execução mostra um **resumo** com a tabela de cobertura e os thresholds do smoke. Em **Artifacts**, no fim da página, baixe `relatorio-de-cobertura` e abra o `index.html` para mostrar o relatório completo.

Como o resultado leva 1 a 2 minutos, a sugestão é **disparar no início da apresentação** e voltar à aba quando chegar a parte dos testes.

---

## Se algo der errado

| Sintoma | O que fazer |
| --- | --- |
| `A API não respondeu` no `demo-crud.sh` | O terminal 1 precisa estar com `bash scripts/api-carga.sh` rodando e mostrando `Now listening on` |
| `address already in use` ao subir a API | Já há uma API rodando em outro terminal. Use aquela, ou **Ctrl+C** nela e suba de novo |
| O smoke falha no setup com 409 | Sobrou dado de uma execução interrompida. **Ctrl+C** no terminal 1 e `bash scripts/api-carga.sh` de novo (recria o banco) |
| `k6: command not found` | A preparação do Codespace não terminou ou falhou. Rode `bash .devcontainer/preparar.sh` |
| O aviso **Open in Browser** não apareceu | Aba **PORTS** → ícone de globo na porta desejada |
| O Codespace não abre ou demora mais de 3 minutos | Caminho B |
| Sem internet na sala | Slides: todos os resultados estão neles |
