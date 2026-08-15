# eJuk Bot — Fluxos de automação

**CN Soluções & Assessoria** · complemento de `especificacao.md`

Cada fluxo abaixo declara: gatilho, passos, o que grava no ledger e como falha.
"Como falha" não é seção opcional — fluxo sem caminho de erro definido é fluxo
que trava com a pessoa do outro lado esperando.

---

## F1 — Primeiro contato e consentimento

**Gatilho:** mensagem de origem sem sessão ativa.

| # | Passo | Registro |
|---|---|---|
| 1 | Identifica-se como automação da CN | — |
| 2 | Informa dados coletados e finalidade | — |
| 3 | Pergunta: "Posso seguir com o atendimento?" | — |
| 4 | Registra a resposta | `ejuk.consentimento` |
| 5 | Recusa → agradece e encerra sem guardar conteúdo | evento `logout` |

**Falha:** sem resposta em 24h, a sessão expira e o rascunho é descartado.
Silêncio não é consentimento.

---

## F2 — Triagem

**Gatilho:** consentimento registrado.

Classifica em uma de quatro trilhas, por palavra-chave e confirmação explícita —
nunca por inferência silenciosa:

| Trilha | Destino |
|---|---|
| Serviço técnico | F3 (abertura de OS) |
| Envio de documento/evidência | F4 (anexo) |
| Consulta de andamento | F5 (status) |
| Fora de escopo | Encaminhamento externo + encerramento |

O bot **confirma a trilha em voz alta** antes de avançar: "Entendi que você quer
abrir um chamado técnico. É isso?" Errar a trilha em silêncio custa mais caro do
que uma pergunta a mais.

**Falha:** duas incompreensões seguidas → F6 (escalada).

---

## F3 — Abertura de ordem de serviço

**Gatilho:** trilha "serviço técnico".

| # | Passo | Registro |
|---|---|---|
| 1 | Coleta: o que houve, desde quando, onde, urgência | — |
| 2 | Repete o resumo e pede confirmação | — |
| 3 | Insere em `cn.ordem_servico` (status `aberta`) | `auditoria.evento` (trigger) |
| 4 | Devolve o código do protocolo | — |
| 5 | Informa o prazo de retorno | — |

**Falha:** campo obrigatório em branco → volta ao passo 1 apenas para o que
falta, sem repetir o que já foi respondido. Falha de banco → protocolo
provisório em fila e escalada imediata; a pessoa nunca sai sem protocolo.

---

## F4 — Recebimento de anexo

**Gatilho:** arquivo enviado em qualquer ponto da conversa.

| # | Passo | Registro |
|---|---|---|
| 1 | Valida tipo e tamanho (≤ 25 MB, lista de permissão) | — |
| 2 | Calcula SHA-256 **antes** de qualquer transformação | — |
| 3 | Insere em `cn.artefato` | `auditoria.evento` |
| 4 | Cria elo `fixacao` | `cn.custodia_elo` |
| 5 | Move para bucket WORM | — |
| 6 | Cria elo `armazenamento` | `cn.custodia_elo` |
| 7 | Devolve os 12 primeiros caracteres do hash à pessoa | — |

O passo 7 existe para que quem enviou tenha, do seu lado, um comprovante
independente da nossa palavra.

**Falha:** tipo recusado → explica quais são aceitos. Falha no passo 2 → arquivo
descartado e aviso explícito. **Nunca** registra artefato sem hash de fixação.

---

## F5 — Consulta de andamento

**Gatilho:** trilha "consulta".

| # | Passo | Registro |
|---|---|---|
| 1 | Pede o código do protocolo | — |
| 2 | Valida o vínculo do solicitante com a OS | evento `acesso_negado` se não houver |
| 3 | Devolve status, data de abertura e próxima etapa | `auditoria.evento` (select registrado) |

O passo 2 é o ponto sensível do fluxo: sem ele, qualquer pessoa com um código
válido lê o chamado de outra. A RLS já bloqueia no banco, mas a checagem
explícita transforma a tentativa em evento `acesso_negado` — e é o registro da
tentativa que tem valor.

**Falha:** protocolo inexistente → mensagem neutra ("não localizei esse
protocolo"), sem revelar se o código existe e pertence a outro. Três tentativas
→ escalada.

---

## F6 — Escalada para humano

**Gatilho:** pedido da pessoa, urgência detectada, falha repetida ou assunto
que exige julgamento técnico.

| # | Passo | Registro |
|---|---|---|
| 1 | Avisa que vai transferir e por quê | — |
| 2 | Monta o resumo da sessão | — |
| 3 | Enfileira com prioridade (urgência primeiro) | `auditoria.evento` |
| 4 | Informa o tempo estimado de espera | — |

Pedido de humano é atendido **na primeira vez**, sem reformulação e sem tentar
resolver "só mais uma coisinha".

**Falha:** fora do horário → registra, informa o horário de atendimento e
garante retorno no próximo turno.

---

## F7 — Selagem periódica do ledger

**Gatilho:** agendado, diário.

| # | Passo |
|---|---|
| 1 | `select auditoria.verificar_cadeia()` — aborta e alerta se houver elo quebrado |
| 2 | `select auditoria.raiz_merkle()` |
| 3 | Grava a raiz em arquivo datado |
| 4 | `ots stamp` — carimbo em blockchain |
| 5 | Carimbo RFC 3161 no mesmo arquivo |
| 6 | Assina com a chave RSA da CN |
| 7 | Arquiva o comprovante |

Este é o fluxo que converte "nosso banco registra tudo" em "a íntegra do
registro está carimbada por terceiro independente naquela data". Sem ele, o
ledger prova apenas contra nós mesmos.

**Falha:** elo quebrado no passo 1 → **para tudo e alerta**. Não se sela um
ledger sabidamente inconsistente; o carimbo daria aparência de integridade a um
estado que já não a tem.

---

## Resumo do que cada fluxo escreve

| Fluxo | `cn.ordem_servico` | `cn.artefato` | `cn.custodia_elo` | `auditoria.evento` |
|---|:---:|:---:|:---:|:---:|
| F1 consentimento | — | — | — | ✓ |
| F2 triagem | — | — | — | ✓ |
| F3 abertura | ✓ | — | — | ✓ |
| F4 anexo | — | ✓ | ✓✓ | ✓ |
| F5 consulta | — | — | — | ✓ |
| F6 escalada | ✓ | — | — | ✓ |
| F7 selagem | — | — | — | ✓ |

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
