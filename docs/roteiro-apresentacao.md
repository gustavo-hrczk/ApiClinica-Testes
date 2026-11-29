# Roteiro da apresentação — ApiClinica: testes unitários e testes de carga

Duração-alvo: **18 minutos** (cabe na janela de 15 a 20 min, com ~2 min de folga para perguntas ou imprevistos).

Todos os números deste roteiro saem dos arquivos do repositório (`README.md`, `k6/results/` e o relatório de cobertura gerado pelo `scripts/cobertura.ps1`). Os testes unitários e a cobertura foram reexecutados em 29/11/2026 e bateram com o README: 172 aprovados e 100% das linhas.

---

## Visão geral do tempo

| #  | Bloco                                   | Tempo  | Acumulado | Sugestão de quem fala |
| -- | --------------------------------------- | ------ | --------- | --------------------- |
| 1  | Abertura e cenário da API               | 1:30   | 1:30      | Pessoa A              |
| 2  | Arquitetura, endpoints e regras         | 2:00   | 3:30      | Pessoa A              |
| 3  | Demonstração do CRUD (ao vivo)          | 2:30   | 6:00      | Pessoa B              |
| 4  | Objetivos e estratégia de testes        | 1:00   | 7:00      | Pessoa C              |
| 5  | Testes unitários + cobertura (ao vivo)  | 3:00   | 10:00     | Pessoa C              |
| 6  | Testes de carga: cenário e configuração | 2:30   | 12:30     | Pessoa D              |
| 7  | Smoke test (ao vivo)                    | 1:00   | 13:30     | Pessoa D              |
| 8  | Resultados e comparação dos três testes | 2:30   | 16:00     | Pessoa E              |
| 9  | Gargalos, melhorias e conclusão         | 2:00   | 18:00     | Pessoa E              |

Não é obrigatório que todos falem; a divisão acima é só uma sugestão de cinco blocos de ~3,5 min.

---

## Preparação antes de entrar (checklist)

Fazer **no computador da apresentação**, uns 15 minutos antes:

- [ ] `git pull` no `main` e `dotnet restore` + `dotnet tool restore` (evita download durante a apresentação).
- [ ] Rodar `.\scripts\cobertura.ps1` uma vez — compila tudo e deixa o `coverage-report/index.html` pronto como plano B.
- [ ] **Terminal 1** aberto na raiz do repositório, pronto para `.\scripts\api-carga.ps1` (sobe a API em Release com banco descartável).
- [ ] **Terminal 2** aberto na raiz, pronto para os comandos de demonstração e para `.\scripts\carga.ps1 smoke`.
- [ ] Abas do navegador já abertas:
  - `README.md` no GitHub (tabelas de endpoints, de thresholds e o comparativo);
  - `coverage-report/index.html`;
  - `k6/results/average-load-dashboard.html` e `k6/results/stress-dashboard.html`.
- [ ] Postman (ou Insomnia) com uma collection de **5 requisições** do CRUD prontas, ou os comandos `curl` num arquivo para copiar e colar. **Atenção no Windows:** no PowerShell 5.1, `curl` é apelido de `Invoke-WebRequest` e os comandos do README não funcionam como estão. Use `curl.exe`, o Git Bash ou o Postman.
- [ ] Fonte do terminal grande (zoom ~150%) e notificações desligadas.
- [ ] Fechar programas pesados: o smoke é curto, mas o projetor/videochamada disputa CPU.

---

## Bloco 1 — Abertura e cenário da API (1:30)

**Mostrar:** página inicial do repositório no GitHub.

**Falar:**

> "A ApiClinica é uma API REST para uma clínica médica: gerencia **pacientes, médicos e consultas**. Foi desenvolvida em C# com .NET 10, ASP.NET Core e Entity Framework Core, com banco SQLite e autenticação JWT com dois perfis, `admin` e `usuario`.
>
> A API veio da disciplina de Programação Server-Side. Neste trabalho a gente não mudou o comportamento dela — o foco foi **planejar, implementar, executar e interpretar testes**: 172 testes unitários com xUnit e Moq, que cobrem 100% das linhas, e três testes de carga com o Grafana k6: smoke, average load e stress."

**Cenário de negócio (uma frase para dar contexto aos testes de carga):**

> "Pensamos no uso real: uma rede de clínicas onde recepcionistas consultam a agenda, cadastram pacientes, marcam e remarcam consultas ao longo do dia. Esse é o cenário que vamos usar nos testes de carga."

---

## Bloco 2 — Arquitetura, endpoints e regras (2:00)

**Mostrar:** a tabela de endpoints do README e, rapidamente, a pasta `src/ApiClinica/`.

**Falar — os requisitos REST:**

- Recursos no plural, um por entidade: `/api/pacientes`, `/api/medicos`, `/api/consultas`.
- Método HTTP define a ação: `GET` lista ou busca por id, `POST` cria, `PATCH` atualiza parcialmente, `DELETE` remove. São **três CRUDs completos** (o mínimo pedido era um).
- Códigos de resposta com significado: **201** com cabeçalho `Location` na criação, **204** na exclusão, **400** validação, **401** sem token, **403** sem perfil `admin`, **404** não encontrado, **409** conflito com o estado atual (CPF duplicado, horário ocupado, exclusão bloqueada).

**Falar — camadas (é isso que torna a API testável):**

> "O **Controller** só traduz HTTP: recebe, chama o service e decide o status. O **Service** concentra as regras e devolve um objeto `Resultado` — sucesso, não encontrado, inválido ou conflito. O **Mapper** converte DTO em entidade e os **Validators** guardam regras reutilizáveis, como CPF e telefone. Essa separação é o que permitiu testar cada camada isoladamente."

**Regras de negócio que vão aparecer nos testes (citar 3 ou 4):**

- CPF com dígitos verificadores válidos, único, e **nunca devolvido** nas respostas.
- Data de nascimento não pode ser futura; telefone com DDD e 8 ou 9 dígitos.
- Consulta não pode ser no passado; o mesmo médico ou paciente não pode ter duas consultas a **menos de 30 minutos** uma da outra.
- Não dá para excluir paciente ou médico que tenha consulta futura (409).

---

## Bloco 3 — Demonstração do CRUD ao vivo (2:30)

**Terminal 1:** `.\scripts\api-carga.ps1` (sobe em `http://localhost:5052`, banco limpo).

**Sequência** (testada em 29/11/2026; os códigos abaixo são os que a API devolveu):

| Passo | Requisição                                                   | Esperado                          | O que comentar                                  |
| ----- | ------------------------------------------------------------ | --------------------------------- | ----------------------------------------------- |
| 1     | `GET /api/pacientes` **sem token**                           | **401**                           | Tudo exige autenticação                         |
| 2     | `POST /api/auth/register` (admin) e `POST /api/auth/login`   | 200 + `token`                     | Token JWT válido por 2 h                        |
| 3     | `POST /api/pacientes` (Ana Souza, CPF `529.982.247-25`)      | **201** + `Location: /api/Pacientes/1` | A resposta **não traz o CPF**              |
| 4     | `GET /api/pacientes/1`                                       | **200**                           | Read                                            |
| 5     | `POST` com o **mesmo CPF**                                   | **409** "Já existe um paciente com este CPF." | Regra de unicidade                  |
| 6     | `POST` com CPF `111.111.111-11`                              | **400** "CPF inválido."           | Validação dos dígitos verificadores             |
| 7     | `PATCH /api/pacientes/1` `{"Nome":"Ana Souza Lima"}`         | **200**, demais campos intactos   | Update parcial: campo não enviado não é apagado |
| 8     | `DELETE /api/pacientes/1`                                    | **204**                           | Delete                                          |
| 9     | `GET /api/pacientes/1`                                       | **404**                           | Confirma a exclusão                             |
| 10*   | `DELETE` com token de perfil `usuario`                       | **403**                           | Autorização por perfil (opcional, se sobrar tempo) |

Corpo do passo 3:

```json
{ "Nome": "Ana Souza", "Email": "ana.souza@example.com", "Telefone": "(47) 98888-8888",
  "DataNasc": "1995-03-24", "Cpf": "529.982.247-25" }
```

**Plano B** se algo travar: mostrar o resultado do smoke test (`k6/results/smoke.txt`), que exercita exatamente esse CRUD e os erros 401, 404, 400 e 409.

> Deixe a API do Terminal 1 rodando: ela será usada pelo smoke no bloco 7. Como o smoke cria um admin próprio (`k6-admin`) e CPFs gerados, os dados da demonstração não atrapalham.

---

## Bloco 4 — Objetivos e estratégia de testes (1:00)

**Falar — os objetivos:**

1. **Correção (testes unitários):** garantir que cada unidade — validators, mappers, services e controllers — faz o que deve nos cenários de **sucesso**, de **falha** (não encontrado, conflito, não autorizado) e de **validação de dados**, com pelo menos 90% das linhas cobertas.
2. **Desempenho (testes de carga):** descobrir como a API se comporta com 1 usuário, com a carga normal estimada e com 5 vezes essa carga, medindo **p95, taxa de falhas e requisições por segundo**, e identificar os gargalos.

**Pirâmide em uma frase:**

> "O teste unitário responde 'o código está certo?'; o teste de carga responde 'ele continua certo e rápido quando muita gente usa ao mesmo tempo?'. Um não substitui o outro."

---

## Bloco 5 — Testes unitários e cobertura ao vivo (3:00)

**Terminal 2:** `.\scripts\cobertura.ps1` (leva ~30 s após o primeiro build).

Enquanto roda, **mostrar a tabela de estratégia** (README, seção "O que é testado, e como"):

| Camada      | Como foi testada                                   | Por quê                                                                 |
| ----------- | -------------------------------------------------- | ----------------------------------------------------------------------- |
| Validators  | Funções puras com `[Theory]` + tabela de entradas  | Muitos casos de borda (CPF com e sem pontuação, dígitos iguais, DDD)    |
| Mappers     | Objetos em memória                                 | Garantir que o CPF não vaza no DTO e que PATCH com nulo não sobrescreve |
| Services    | Service real + **SQLite em memória**, novo por teste | As regras de conflito são consultas LINQ → SQL; mock não testaria a consulta |
| Controllers | Service substituído por **mock (Moq)**             | Testar só a tradução para HTTP: 200, 201 + Location, 204, 400, 404, 409, 500 |
| Auth        | Controller real + SQLite + configuração em memória | Token com issuer, audience, claims e validade de 2 h; senha errada → 401 |

**Exemplo bom de citar (mostra que os limites foram testados):**

> "A regra dos 30 minutos tem teste exatamente na borda: 29 minutos de diferença **conflita**, 30 minutos **não conflita**. E reagendar uma consulta para o próprio horário não pode acusar conflito com ela mesma."

**Quando terminar, mostrar:**

1. No terminal: `Passed! - Failed: 0, Passed: 172`.
2. O resumo: **linhas 100% (523/523), branches 100% (168/168), métodos 100% (138/138)** — a exigência era 90% de linhas.
3. Abrir `coverage-report/index.html`, entrar em uma classe com regra (sugestão: `ConsultaService`) e mostrar as linhas verdes.

**Justificar o que ficou fora da medição** (`coverlet.runsettings`) — o professor provavelmente vai perguntar:

- `Migrations/`: código gerado pelo `dotnet ef`, não escrito pela equipe.
- `Program.cs`: só composição (injeção de dependência, pipeline, `Migrate()`); não tem regra e só roda com o servidor de pé — é exercitado de ponta a ponta pelo k6.
- Código com `GeneratedCodeAttribute`: emitido pelo compilador, não existe no repositório.
- Controllers, services, mappers, validators, DTOs, models e `AppDbContext` **estão dentro** da medição.

---

## Bloco 6 — Testes de carga: cenário e configuração (2:30)

**Mostrar:** `k6/lib/cenarios.js` (função `jornadaRecepcao`) e a tabela "Os três testes" do README.

**O cenário — mesmo nos três testes, para serem comparáveis:**

> "Cada usuário virtual é uma recepcionista. Uma iteração tem **11 requisições — 5 leituras e 6 escritas** — com pausas de 0,5 a 1,5 s entre as etapas, simulando o tempo de tela."

1. Consultar listagens: `GET /pacientes`, `/medicos`, `/consultas`
2. Cadastrar paciente: `POST`, `GET /{id}`, `PATCH`
3. Agendar consulta: `POST`, `GET /{id}`, `PATCH` (reagenda)
4. Cancelar e remover: `DELETE /consultas/{id}`, `DELETE /pacientes/{id}`

**Por que esses endpoints:** é o fluxo principal e mistura os dois perfis de custo da API — leituras (incluindo listagens **sem paginação**) e escritas com validação (CPF único, conflito de horário), que consultam o banco várias vezes antes de gravar.

**Decisões de projeto dos scripts (falar rápido, 1 linha cada):**

- `setup()` registra o admin e faz login **uma vez**; o login fica fora da carga porque, na vida real, acontece uma vez por turno.
- Cada VU gera **CPFs válidos e únicos** e usa **um médico próprio**, com um horário por iteração → nenhum 409 é esperado, então qualquer erro é problema real.
- Massa inicial de **200 pacientes** (20 no smoke) para as listagens terem volume; o `teardown()` limpa tudo.
- `check` em todas as respostas: status **e** conteúdo (id confere, telefone mudou, CPF não exposto).
- Tag `tipo` (leitura/escrita) para ter **thresholds separados**; tag `name` para agrupar URLs com id.

**Os três testes — configuração e justificativa:**

|                   | Smoke                         | Average load                          | Stress                                         |
| ----------------- | ----------------------------- | ------------------------------------- | ---------------------------------------------- |
| VUs               | 1                             | 20                                    | até 100 (degrau em 50)                         |
| Duração           | 30 s                          | 5 min (1 sobe / 3 constante / 1 desce) | 6 min (1→50 / 1 em 50 / 1→100 / 2 em 100 / 1 desce) |
| Falhas HTTP       | = 0%                          | < 1%                                  | < 5%                                           |
| Checks            | = 100%                        | > 99%                                 | > 95%                                          |
| p95 geral         | < 300 ms                      | < 500 ms                              | < 2 s                                          |
| p95 por tipo      | —                             | leitura < 400 ms, escrita < 600 ms    | leitura < 2 s, escrita < 2 s                   |

**Justificativas (é aqui que a avaliação pesa — falar com convicção):**

- **Smoke — 1 VU, 30 s:** não mede capacidade; detecta erro de script ou ambiente antes de gastar minutos nos testes longos. Por isso o critério é rígido (zero falhas) e é o único que também testa as respostas de erro (401, 404, 400, 409).
- **Average load — 20 VUs:** premissa de uma rede de clínicas com ~20 recepcionistas simultâneas no pico. Cada uma faz uma jornada a cada ~4 s → ~55 req/s. A rampa de subida evita medir o "todo mundo chegou junto"; 3 min constantes dão mais de 10 mil requisições, o suficiente para o p95 estabilizar. 500 ms é o limite em que a tela ainda parece imediata; a escrita tem limite maior porque valida e grava.
- **Stress — até 100 VUs:** 5× a média, para passar com folga de um pico plausível. O degrau em 50 mostra **onde** a degradação começa; a descida final mostra se a API **se recupera**. Limites mais frouxos porque, sob estresse, aceita-se degradação — não se aceita colapso.

---

## Bloco 7 — Smoke test ao vivo (1:00)

**Terminal 2:** `.\scripts\carga.ps1 smoke` (~40 s com setup e teardown).

Enquanto roda, abrir `http://localhost:5665` (dashboard ao vivo do k6).

**No fim, apontar no terminal:**

- Todos os thresholds com ✓ (`rate==0`, `rate==1`, `p(95)<300`).
- Os checks de erro passando: `sem token: 401`, `paciente inexistente: 404`, `cpf invalido: 400`, `cpf duplicado: 409`, `consulta no passado: 400`.

> "Average load (5 min) e stress (6 min) não cabem no tempo da apresentação, então vamos mostrar as execuções completas feitas em 23/11 — os arquivos estão em `k6/results/`."

---

## Bloco 8 — Resultados e comparação (2:30)

**Mostrar:** a tabela "Comparativo" do README e, em seguida, o `stress-dashboard.html` (gráfico de tempo de resposta ao longo do tempo, mostrando o salto no degrau de 100 VUs).

| Métrica                | Smoke   | Average load | Stress                    |
| ---------------------- | ------- | ------------ | ------------------------- |
| VUs (máx.)             | 1       | 20           | 100                       |
| Requisições            | 180     | 16.348       | 43.678                    |
| **Req/s (média)**      | 5,4     | 53,6         | 117,6                     |
| **Taxa de falhas**     | 0%      | 0%           | 0%                        |
| Checks corretos        | 100%    | 100%         | 100%                      |
| Mediana                | 7 ms    | 6 ms         | 37 ms                     |
| **p95 geral**          | 47 ms   | 170 ms       | 1,08 s                    |
| p95 leitura            | —       | 27 ms        | 347 ms                    |
| p95 escrita            | —       | 238 ms       | **2,34 s**                |
| Máximo                 | 309 ms  | 2,75 s       | 23,2 s                    |
| **Aceitação**          | ✅      | ✅           | ❌ p95 escrita > 2 s       |

**Falar — a leitura, em três frases-chave:**

1. **Smoke e average load passaram com folga.** No average load o p95 foi 170 ms para um limite de 500 ms, com zero falhas em 16 mil requisições, e a mediana praticamente não mudou em relação ao smoke (7 → 6 ms): a requisição típica não sente a carga.
2. **Mas a cauda já avisava:** no average load o p95 de **escrita (238 ms) é quase 9× o de leitura (27 ms)**.
3. **No stress a API não caiu e não deu nenhum erro, mas reprovou em um critério:** p95 de escrita de 2,34 s, acima do limite de 2 s. A degradação foi em **latência, não em erros** — as requisições entraram em fila e todas as 70.489 verificações passaram.

**O número que mostra a saturação:**

> "Considerando as rampas, no stress tivemos em média cerca de **4 vezes mais usuários** ativos que no average load (≈ 67 contra ≈ 16), mas a vazão só cresceu **2,2 vezes** (53,6 → 117,6 req/s). O resto virou espera: o p95 geral subiu **6 vezes** e o de escrita **10 vezes**."

**Assumir a reprovação como resultado, não como falha do trabalho:**

> "Reprovar um threshold no stress é exatamente o que o stress test serve para mostrar: o ponto em que a API deixa de atender o critério. Os limites foram definidos **antes** da execução e a gente não afrouxou depois para passar."

---

## Bloco 9 — Gargalos, melhorias e conclusão (2:00)

**Gargalos (do mais para o menos provável):**

1. **Escrita no SQLite.** O SQLite aceita **um escritor por vez** e confirma cada gravação em disco; escritas simultâneas viram fila. Evidências: a diferença leitura × escrita aparece já na carga média e explode no stress, e há **zero erros** — as requisições esperam a vez em vez de falhar. (Ressalva honesta: não fizemos profiling; é a hipótese mais coerente com os dados.)
2. **Várias idas ao banco por escrita.** Criar consulta faz 4 consultas antes de gravar (paciente existe, médico existe, conflito do médico, conflito do paciente), e **não há índice** em `Cpf` nem em `MedicoId/PacienteId + DataHora`.
3. **Listagens sem paginação.** Devolvem a tabela inteira: **199 MB** trafegados em 6 minutos com só 200–300 pacientes. O custo cresce com o volume do banco.
4. **Verificar-e-gravar não é atômico.** CPF único e conflito de horário são checados em código, sem restrição no banco nem transação; sob concorrência real, duas requisições poderiam passar juntas. (Os scripts evitam colisão de propósito, por isso não apareceu.)

**Melhorias:**

- Trocar SQLite por **PostgreSQL ou SQL Server** (escritas concorrentes) — maior impacto esperado no stress.
- **Índices:** único em `Pacientes.Cpf` (também resolve o item 4) e compostos em `Consultas (MedicoId, DataHora)` e `(PacienteId, DataHora)`.
- **Paginar listagens** e usar `AsNoTracking()` nas leituras.
- Unir as duas verificações de conflito em uma só consulta.
- Repetir o stress após cada mudança e acrescentar um **breakpoint test** para achar o limite real.

**Ressalvas da medição (falar em uma frase):** k6 e API na mesma máquina, disputando CPU e disco, e uma execução de cada teste — os números servem para **comparar os três testes entre si**, não como capacidade de produção.

**Fechamento (20 segundos):**

> "Resumindo: a API está **correta** — 172 testes, 100% das linhas, cobrindo sucesso, falha e validação — e é **estável**: zero erros mesmo com 5× a carga. O que ela não tem é **escala de escrita**, e os testes de carga mostraram onde está o gargalo e o que atacar primeiro. Tudo está no repositório, com instruções para reproduzir. Obrigado — perguntas?"

---

## Perguntas prováveis e respostas preparadas

| Pergunta | Resposta curta |
| -------- | -------------- |
| Por que o `Program.cs` está fora da cobertura? | É só composição (DI, pipeline, migrations), sem regra; só roda com o servidor de pé. É exercitado de ponta a ponta pelo k6. Mesmo assim, a meta de 90% seria atingida com folga. |
| Por que SQLite em memória e não mock do `DbContext` nos services? | As regras de conflito são consultas LINQ traduzidas para SQL. Um mock devolveria o que mandássemos e não verificaria se a consulta está certa. Cada teste abre seu próprio banco, então continuam isolados e rápidos (~1 s para os 172). |
| Isso é teste unitário ou de integração? | Nos services, a unidade é o service com sua consulta ao banco; o banco em memória é um substituto leve, sem rede nem arquivo. Nos controllers, o service é mock — isolamento total. |
| Por que 20 VUs na carga média? | Premissa explícita de negócio: ~20 recepcionistas simultâneas no pico de uma rede de clínicas. Com 11 req a cada ~4 s por VU, dá ~55 req/s — e o teste mediu 53,6. |
| Por que 100 VUs no stress? | 5× a média, para ficar claramente acima de um pico plausível; o degrau em 50 mostra o início da degradação. |
| Por que o stress reprovou e vocês não ajustaram o limite? | Os critérios foram definidos antes; mudar depois para passar invalidaria o teste. A reprovação é o achado. |
| Por que o login não está na carga? | No uso real acontece uma vez por turno; incluí-lo a cada iteração distorceria o perfil de uso. |
| Por que não há 409 na carga? | Os dados são gerados para não colidir (CPF único por VU/iteração, médico próprio por VU). Assim qualquer erro é real. Os 409 são testados no smoke e nos testes unitários. |
| Por que PATCH e não PUT? | O caso de uso é atualização parcial (só o campo enviado muda). PATCH é o método REST para isso. |
| Por que o PATCH de paciente devolve 200 e o de médico/consulta devolve 204? | Herdado da API original: o de paciente devolve o recurso atualizado no corpo (200), os outros não devolvem corpo (204). Ambos são códigos válidos para PATCH; padronizar seria uma melhoria. |
| O `register` devolve 200 em vez de 201, e usuário duplicado devolve 400 em vez de 409? | Sim, herdado da API original; os CRUDs de recursos seguem o padrão (201/409). Fica como melhoria, junto das limitações listadas no README (senha sem hash, registro público aceitando `admin`). |
| A máquina influencia os números? | Sim — por isso a ressalva: k6 e API na mesma máquina. Os valores absolutos não são capacidade de produção; a comparação entre os três testes é válida porque foi feita nas mesmas condições. |

---

## Plano B (se algo falhar ao vivo)

| Falhou                      | Mostrar no lugar                                                      |
| --------------------------- | --------------------------------------------------------------------- |
| API não sobe / porta ocupada | `k6/results/smoke.txt` (cobre o CRUD e os erros) e a tabela de endpoints |
| `cobertura.ps1` demora/quebra | `coverage-report/index.html` gerado na preparação; resumo do README  |
| k6 não roda                  | `k6/results/smoke.txt` + `smoke-dashboard.html`                       |
| Smoke dá 409 no setup        | Sobrou dado de execução interrompida: Ctrl+C no Terminal 1 e `.\scripts\api-carga.ps1` de novo (recria o banco) |

---

## Checklist dos requisitos do trabalho

| Requisito | Onde está | Situação |
| --------- | --------- | -------- |
| API funcional (qualquer tecnologia) | `src/ApiClinica/` — C# / .NET 10 | ✅ Testada ao vivo em 29/11 |
| Endpoints RESTful (recursos, métodos, códigos) | Controllers; tabelas no README | ✅ |
| CRUD completo (mínimo um) | Pacientes, médicos e consultas | ✅ 3 CRUDs |
| Testes unitários com ferramenta da tecnologia | `tests/ApiClinica.Tests/` — xUnit + Moq | ✅ 172 testes |
| Cenários de sucesso, falha e validação | Todas as camadas | ✅ |
| Cobertura ≥ 90% das linhas, com relatório da ferramenta | Coverlet + ReportGenerator | ✅ 100% — relatório gerado pelo `scripts/cobertura.ps1` (a pasta não é versionada; gerar antes da apresentação) |
| k6: smoke, average load e stress | `k6/smoke.js`, `average-load.js`, `stress.js` | ✅ |
| Cenários, endpoints, VUs, duração e critérios justificados | Comentários nos scripts + README | ✅ |
| `check` e `thresholds` nos scripts | Os três scripts | ✅ |
| Análise: p95, falhas, req/s, comparação, gargalos, melhorias | README, "Resultados e análise" | ✅ |
| Resultados de execuções completas | `k6/results/` (txt, json e dashboards HTML) | ✅ |
| Instruções de ambiente, execução e reprodução | README | ✅ |
| Apresentação 15–20 min com demo do CRUD, testes, cobertura e k6 | Este roteiro | ✅ 18 min |
