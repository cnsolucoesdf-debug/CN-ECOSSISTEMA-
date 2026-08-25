# CN RAIZ — Inventário de Apps e Laboratório

Data: 2026-08-25
Fonte primária desta revisão: captura de tela enviada pelo ADM MASTER da pasta `Applications` do Windows.
Estado de evidência: `OBSERVED` — a captura comprova presença visual de atalhos/aplicações na tela, mas não comprova versão, integridade, licença, configuração, execução, conexão nem segurança operacional.
Produção: `NO-GO`.

## Regra de verdade

`OBSERVED != CONFIRMED != IMPLEMENTED != EXECUTED != TESTED != VALIDATED != HOMOLOGATED != PRODUCTION`

Nenhum app recebe status superior a `OBSERVED` apenas por aparecer na tela.

## 1. Núcleo CN / M@NDR@CK

| App observado | Papel proposto no laboratório | Estado |
|---|---|---|
| CN CRM Premium — AYSHA MOURA | CRM/atendimento administrativo e integração futura com o núcleo CN | OBSERVED |
| Mandrack — CN Ecossistema | Interface/entrada do ecossistema M@NDR@CK | OBSERVED |
| Jarvis Assistant | Agente auxiliar; deve permanecer isolado até confirmar origem, permissões e integração | OBSERVED |

## 2. IAs e agentes de desenvolvimento

| App observado | Papel no laboratório | Regra |
|---|---|---|
| ChatGPT | arquitetura, revisão, handoff e coordenação | não executar estado local por presunção |
| ChatGPT Classic | apoio secundário/legado | não canônico |
| Claude | desenvolvimento/revisão complementar | exige checkpoint/handoff |
| Copilot | assistência geral Microsoft | não substituir evidência Git |
| GitHub Copilot | implementação no repositório, revisão e testes | trabalhar somente em branch autorizada |
| Interviewer Copilot | app auxiliar; uso não prioritário no laboratório CN | quarentena até necessidade real |
| Dola | assistente auxiliar | não canônico |
| Lark | comunicação/colaboração | uso controlado; não armazenar segredos sem política definida |

## 3. Desenvolvimento e automação

| App observado | Papel | Prioridade |
|---|---|---|
| IDLE (Python 3.12 64-bit) | Python local, testes e scripts CN | P0 |
| Windows PowerShell ISE | scripts e diagnóstico Windows | P0 |
| Windows PowerShell ISE (x86) | compatibilidade legada apenas | P3 |
| Install Additional Tools for Node.js | suporte à cadeia Node quando necessária | P1 |
| Inno Setup Compiler | empacotamento/instalador Windows | P2 |
| Inno Setup Documentation / Example Scripts / Revision | documentação e laboratório de empacotamento | P3 |
| Ferramentas do Windows | utilitários administrativos | uso controlado |
| Executar | acesso a comandos locais | uso controlado |

## 4. Dados, integração e produtividade

| App observado | Papel | Regra |
|---|---|---|
| Google Drive | documentos, artefatos e handoff | fonte conectada; reconciliar antes de promover estado |
| Fontes de Dados ODBC (64 bits) | integração com bancos/aplicações 64-bit | validar DSNs antes de uso |
| Fontes de Dados ODBC (32 bits) | compatibilidade legada | P3 |
| LibreOffice Base | dados/arquivos locais auxiliares | não usar como banco canônico |
| LibreOffice Calc | planilhas e relatórios | apoio |
| LibreOffice Writer | documentação | apoio |
| LibreOffice Impress | apresentações | apoio |
| LibreOffice Draw / Math | documentação técnica | apoio |

## 5. Rede, suporte e observabilidade

| App observado | Papel | Regra |
|---|---|---|
| Fing | inventário/observação de rede autorizada | READ_ONLY por padrão |
| Conexão de Área de Trabalho Remota | acesso remoto autorizado | exige identidade, MFA/política e logs quando usado |
| Assistência Rápida | suporte remoto pontual | somente com consentimento explícito |
| Gerenciamento do computador | inventário/serviços/discos | evitar alterações destrutivas |
| Gerenciador de Tarefas | observação/processos | não encerrar processos genéricos do CN |
| Diagnóstico de Memória do Windows | diagnóstico | manutenção controlada |
| Gravador de Passos | documentação de procedimentos | cuidado com dados visíveis |

## 6. Ferramentas sensíveis / manutenção

Estes itens são válidos no Windows, mas ficam classificados como `CONTROLLED` no laboratório CN:

- Editor do Registro
- Limpeza de Disco
- Desfragmentar e Otimizar Unidades
- Duplicate Cleaner!
- Configuração do Sistema
- Backup do Windows

Regra: nenhuma rotina M@NDR@CK pode acioná-los automaticamente para apagar, limpar, formatar, desabilitar, encerrar ou modificar componentes críticos. Toda alteração deve ser explícita, delimitada, registrada e reversível quando aplicável.

## 7. Apps de uso geral observados

Também aparecem na captura: Bloco de notas, Calculadora, Câmera, Clima, Fotos, Google Chrome, Microsoft Edge/History, Facebook, Instagram, Mail, Game Bar, Family, Hub de Comentários, Lupa, Legendas ao vivo, Gravador de Som, entre outros.

Eles não entram no núcleo técnico do CN por padrão. Podem ser classificados futuramente como `USER_TOOL`, `COMMUNICATION`, `MEDIA`, `ACCESSIBILITY` ou `NON_CN`.

## 8. Estrutura oficial do laboratório CN

### LAB-00 — Governança
- CN RAIZ
- protocolo
- checkpoints
- handoffs
- auditoria
- catálogo

### LAB-01 — Núcleo M@NDR@CK
- Mandrack — CN Ecossistema
- CN CRM Premium / Aysha
- motor de eventos
- regras
- PWA/API

### LAB-02 — Desenvolvimento
- GitHub
- GitHub Copilot
- Python 3.12
- PowerShell
- Node.js
- Inno Setup

### LAB-03 — IAs
- ChatGPT
- Claude
- Copilot
- Dola
- agentes auxiliares

Cada IA é adaptador/operador do processo; nenhuma é fonte absoluta de verdade.

### LAB-04 — Dados e integrações
- GitHub
- Google Drive
- Supabase/PostgreSQL
- ODBC
- Telegram
- Slack
- webhooks

### LAB-05 — Rede e CFTV
- Fing
- ONVIF/RTSP
- gateway CN
- Frigate/go2rtc futuros
- telemetria de câmeras

### LAB-06 — Segurança e quarentena
- inventário de arquivos
- hashes
- análise de scripts
- backup
- logs
- fail-closed
- área de teste isolada

### LAB-07 — Empacotamento e distribuição
- Inno Setup
- launchers Windows/Linux
- PWA Android
- releases assinadas no futuro

### LAB-08 — Suporte e recuperação
- Assistência Rápida
- RDP autorizado
- Backup do Windows
- diagnóstico
- rollback

## 9. Prioridade operacional atual

### P0 — usar hoje
1. Confirmar caminho real do `Mandrack — CN Ecossistema`.
2. Confirmar caminho real do `CN CRM Premium — AYSHA MOURA`.
3. Inventariar versões de Python, Git, Node, PowerShell e GitHub.
4. Confirmar branch `feature/mandrack-mvp-telegram-pwa`.
5. Implementar/testar o slice `PWA -> API -> Motor de Eventos -> Telegram -> Auditoria`.
6. Gerar evidência real de Windows.

### P1 — laboratório
1. baseline Windows read-only;
2. inventário de processos/serviços CN;
3. mapa de portas locais necessárias;
4. validação de acesso LAN sem desativar firewall;
5. teste PWA no Android;
6. teste Linux em ambiente isolado;
7. checkpoint com PASS/FAIL/NOT_TESTED.

### P2 — expansão
- CFTV/ONVIF/RTSP;
- Supabase staging;
- Slack/Drive como fontes reconciliadas;
- observabilidade;
- empacotamento Windows;
- appliance/gateway CN.

## 10. Critério para considerar um app integrado

Um app somente pode ser promovido para `VALIDATED` quando houver, conforme aplicável:

- identidade/caminho confirmado;
- versão registrada;
- função no ecossistema definida;
- permissões mínimas;
- configuração sem segredo exposto;
- teste funcional;
- teste de falha;
- logs/auditoria;
- rollback ou procedimento de recuperação;
- checkpoint/handoff.

## Próximo passo único

Executar um `APP/LAB PREFLIGHT` somente leitura no Windows para converter os itens `OBSERVED` desta captura em `CONFIRMED`, começando por M@NDR@CK, CN CRM/Aysha, Python, Git, Node, PowerShell e conectividade local. Nenhuma limpeza, desinstalação, alteração de firewall ou encerramento genérico de processos faz parte desse preflight.
