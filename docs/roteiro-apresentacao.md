# Roteiro da apresentação — ApiClinica: testes unitários e testes de carga

Duração-alvo: **18 minutos** (janela de 15 a 20 min, com ~2 min de folga).

A apresentação é feita **só com slides**, sem execução ao vivo, para não depender dos computadores da instituição. Todos os números vêm de execuções registradas no repositório:

- testes unitários e cobertura: reexecutados em 29/11/2026 (172 aprovados, 100% das linhas) — resumo em `docs/evidencias/cobertura-resumo.txt` e captura em `docs/evidencias/cobertura-relatorio.png`;
- CRUD: sequência executada contra a API em 29/11/2026, com as respostas reais;
- k6: execuções completas de 23/11/2026 em `k6/results/` (txt, json e dashboards HTML); capturas dos dashboards em `docs/evidencias/`.

O enunciado permite apresentar resultados de execuções completas feitas previamente. Vale dizer isso logo na abertura.

**O texto de fala de cada slide está nas notas do apresentador do próprio deck.**

**Execução ao vivo durante a apresentação:** siga o "Roteiro ao vivo" de [`execucao-no-navegador.md`](execucao-no-navegador.md). Os três testes de carga são disparados antes do slide 1 no Codespace (`bash scripts/carga-completa.sh`, ~13 min) e os testes unitários no GitHub Actions; no slide 15, a comparação "Registrado × Ao vivo" aparece no terminal.

---

## Slides, tempo e quem fala

| #  | Slide                                     | Tempo | Acumulado | Sugestão |
| -- | ----------------------------------------- | ----- | --------- | -------- |
| 1  | Capa                                      | 0:30  | 0:30     | A        |
| 2  | Cenário                                   | 1:00  | 1:30     | A        |
| 3  | Arquitetura em camadas                    | 1:00  | 2:30     | A        |
| 4  | Endpoints RESTful e códigos               | 1:00  | 3:30     | A        |
| 5  | O CRUD funcionando (demonstração)         | 1:30  | 5:00     | B        |
| 6  | Objetivos dos testes                      | 0:45  | 5:45     | B        |
| 7  | Estratégia por camada                     | 1:30  | 7:15     | B        |
| 8  | 172 testes, 100% das linhas               | 0:45  | 8:00     | C        |
| 9  | Relatório de cobertura e exclusões        | 1:00  | 9:00     | C        |
| 10 | Jornada da recepcionista (cenário k6)     | 1:00  | 10:00     | C        |
| 11 | Decisões de projeto dos scripts           | 1:00  | 11:00     | D        |
| 12 | Configuração e critérios de aceitação     | 1:00  | 12:00     | D        |
| 13 | Script do k6: stages, thresholds e checks | 1:00  | 13:00     | D        |
| 14 | Justificativas                            | 1:15  | 14:15     | D        |
| 15 | Comparativo dos três testes               | 1:00  | 15:15     | E        |
| 16 | p95 em relação ao limite                  | 1:00  | 16:15     | E        |
| 17 | Dashboard do average load                 | 0:45  | 17:00     | E        |
| 18 | Dashboard do stress                       | 1:00  | 18:00     | E        |
| 19 | 4× usuários, 2,2× vazão                   | 0:45  | 18:45     | E        |
| 20 | Gargalos                                  | 1:15  | 20:00     | A        |
| 21 | Melhorias e ressalvas                     | 1:00  | 21:00     | A        |
| 22 | Conclusão e perguntas                     | 0:30  | 21:30     | A        |

A soma passa de 20 min se cada slide usar o tempo cheio. **Para caber em 18–19:** encurte os slides 3, 4 e 11 para 30 s cada e junte os dois dashboards (17 e 18) em 1 min. Ensaiem com cronômetro.

---

## O que precisa ficar claro em cada bloco

**API (slides 2 a 5).** Três CRUDs completos, REST com métodos e códigos corretos, camadas separadas. O slide 5 substitui a demonstração ao vivo: mostra a sequência executada e o código que a API devolveu em cada passo (401, 200, 201 + Location, 200, 409, 400, 200, 204, 404, 403).

**Testes unitários (slides 6 a 9).** Sucesso, falha e validação em todas as camadas; por que banco em memória nos services e mock nos controllers; o relatório da ferramenta (Coverlet + ReportGenerator) com 100%; por que Migrations e Program.cs estão fora da medição.

**Testes de carga (slides 10 a 13).** O mesmo cenário nos três testes; dados que não colidem (qualquer erro é real); VUs, duração e thresholds de cada teste, e a justificativa de cada número.

**Resultados (slides 14 a 18).** p95, taxa de falhas e req/s comparados. Smoke e average load aprovados; stress reprovado no p95 de escrita (2,34 s, limite 2 s) — assumir como achado, não esconder. No dashboard do stress, a vazão chega a ~185 req/s perto de 75 VUs e **cai** para ~130 req/s em 100 VUs: é o ponto de saturação.

**Análise (slides 19 a 21).** Gargalo principal: escrita no SQLite (um escritor por vez). Melhorias em ordem de impacto. Ressalva: k6 e API na mesma máquina, uma execução de cada.

---

## Preparação

- [ ] Abrir o deck no navegador e testar o modo de apresentação (setas e tela cheia).
- [ ] Baixar o deck em **PDF e PowerPoint** como plano B, num pendrive e no e-mail.
- [ ] Conferir que o link do deck foi compartilhado com quem vai apresentar.
- [ ] Ensaiar com cronômetro e combinar as trocas de quem fala.
- [ ] Ter o repositório aberto no GitHub no celular, caso o professor peça para ver um arquivo.

---

## Perguntas prováveis e respostas preparadas

| Pergunta | Resposta curta |
| -------- | -------------- |
| Por que não executaram ao vivo? | Não havia garantia do ambiente da sala (SDK .NET e k6 instalados). Os resultados são de execuções completas registradas no repositório, e qualquer pessoa pode reproduzi-las com os comandos do README. |
| Por que o `Program.cs` está fora da cobertura? | É só composição (DI, pipeline, migrations), sem regra; só roda com o servidor de pé. É exercitado de ponta a ponta pelo k6. Mesmo com ele, a meta de 90% seria atingida com folga. |
| Por que SQLite em memória e não mock do `DbContext` nos services? | As regras de conflito são consultas LINQ traduzidas para SQL. Um mock devolveria o que mandássemos e não verificaria a consulta. Cada teste abre seu banco, então continuam isolados e rápidos (~1 s para os 172). |
| Isso é teste unitário ou de integração? | Nos services, a unidade é o service com sua consulta; o banco em memória é um substituto leve, sem rede nem arquivo. Nos controllers, o service é mock — isolamento total. |
| Por que 20 VUs na carga média? | Premissa de negócio: ~20 recepcionistas simultâneas no pico de uma rede de clínicas. 11 req a cada ~4 s por VU dá ~55 req/s — o teste mediu 53,6. |
| Por que 100 VUs no stress? | 5× a média, claramente acima de um pico plausível; o degrau em 50 mostra o início da degradação. |
| Por que o stress reprovou e vocês não ajustaram o limite? | Os critérios foram definidos antes; mudar depois para passar invalidaria o teste. A reprovação é o achado. |
| Por que o login não está na carga? | No uso real acontece uma vez por turno; incluí-lo a cada iteração distorceria o perfil. |
| Por que não há 409 na carga? | Os dados são gerados para não colidir. Assim qualquer erro é real. Os 409 são testados no smoke e nos testes unitários. |
| Por que PATCH e não PUT? | O caso de uso é atualização parcial (só o campo enviado muda); PATCH é o método REST para isso. |
| Por que o PATCH de paciente devolve 200 e o de médico/consulta 204? | Herdado da API original: o de paciente devolve o recurso atualizado (200), os outros não têm corpo (204). Ambos válidos; padronizar seria uma melhoria. |
| O `register` devolve 200 em vez de 201, e usuário duplicado 400 em vez de 409? | Herdado da API original; os CRUDs de recursos seguem o padrão (201/409). Fica como melhoria, junto das limitações do README (senha sem hash, registro público aceitando `admin`). |
| A máquina influencia os números? | Sim: k6 e API na mesma máquina. Os valores absolutos não são capacidade de produção; a comparação entre os três testes vale porque foi feita nas mesmas condições. |

---

## Checklist dos requisitos do trabalho

| Requisito | Onde está | Situação |
| --------- | --------- | -------- |
| API funcional | `src/ApiClinica/` — C# / .NET 10 | ✅ Executada em 29/11 |
| Endpoints RESTful | Controllers; tabelas no README; slide 4 | ✅ |
| CRUD completo (mínimo um) | Pacientes, médicos e consultas | ✅ 3 CRUDs |
| Testes unitários | `tests/ApiClinica.Tests/` — xUnit + Moq | ✅ 172 testes |
| Sucesso, falha e validação | Todas as camadas; slide 7 | ✅ |
| Cobertura ≥ 90% com relatório | Coverlet + ReportGenerator; `docs/evidencias/` | ✅ 100% |
| k6: smoke, average load e stress | `k6/*.js` | ✅ |
| Cenários, endpoints, VUs, duração e critérios justificados | Scripts, README, slides 10 a 13 | ✅ |
| Checks e thresholds | Os três scripts | ✅ |
| Análise de p95, falhas, req/s, comparação, gargalos e melhorias | README; slides 14 a 20 | ✅ |
| Resultados de execuções completas | `k6/results/` | ✅ |
| Instruções de ambiente e reprodução | README | ✅ |
| Apresentação de 15 a 20 min | Deck de 21 slides + este roteiro | ✅ |
