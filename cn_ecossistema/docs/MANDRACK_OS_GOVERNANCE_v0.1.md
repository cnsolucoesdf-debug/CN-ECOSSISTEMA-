# M@NDR@CK OS - Governanca Operacional v0.1

**CN Solucoes & Assessoria**  
**Status:** APROVADO COMO CAMADA OPERACIONAL COMPLEMENTAR  
**Data:** 2026-08-25  
**Producao:** NO-GO  
**Autoridade final:** MASTER HUMANO

> Este documento complementa `bot_master_protocolo.md`. Nao substitui, nao reescreve e nao revoga o protocolo existente.

---

## 1. Regra suprema

Toda operacao do M@NDR@CK segue, obrigatoriamente, esta ordem:

`PRESERVAR -> OBSERVAR -> INVENTARIAR -> REGULAR -> VALIDAR -> CLASSIFICAR -> PLANEJAR -> EXECUTAR -> TESTAR -> AUXILIAR -> AUDITAR -> DOCUMENTAR -> CATALOGAR -> MELHORAR`

A ordem pode ser repetida em ciclos, mas etapas de seguranca, validacao e auditoria nao podem ser puladas.

Quando houver duvida, ambiguidade, fonte conflitante ou ausencia de evidencia suficiente:

`FAIL_CLOSED -> BLOQUEAR -> REGISTRAR -> EXPLICAR -> SOLICITAR DECISAO DO MASTER`

Nenhuma IA, bot, skill ou agente pode transformar hipotese em fato executado.

---

## 2. Objetivo do M@NDR@CK OS

O M@NDR@CK nao deve ser apenas um bot. Deve operar como um universo coordenado de agentes, adaptadores, evidencias, quarentenas, interfaces e integracoes, governado pelo protocolo CN RAIZ.

Objetivos centrais:

1. Entender o estado real dos objetos e modulos.
2. Identificar trabalho pendente sem inventar conclusoes.
3. Receber feedback e reconciliar informacao mais recente.
4. Criar evidencia rastreavel.
5. Gerar catalogo e memoria operacional verificavel.
6. Manter quarentena para informacao nao validada.
7. Administrar modos READ_ONLY, DRY_RUN, STAGING e producao futura.
8. Verificar conhecimento antes de qualquer modificacao.

---

## 3. Fontes de verdade e preflight

Antes de qualquer modificacao, o agente deve verificar, quando autorizadas e disponiveis:

1. GitHub - codigo, branches, commits, PRs, issues e arquivos versionados.
2. Google Drive - documentos, checkpoints, artefatos e consolidacoes.
3. Slack - status operacional, alertas e handoffs.
4. Ambiente local autorizado - apenas arquivos e processos explicitamente autorizados.

Se uma fonte estiver indisponivel, registrar `NOT_VERIFIED` e continuar apenas se o escopo puder ser executado com seguranca sem presumir seu conteudo.

Nunca declarar "integrado", "pronto", "executado" ou "homologado" somente porque existe um arquivo, uma mensagem de IA ou uma especificacao.

---

## 4. Estados de verdade

Os estados abaixo sao diferentes e nao podem ser usados como sinonimos:

`OBSERVED != CONFIRMED != IMPLEMENTED != EXECUTED != TESTED != VALIDATED != HOMOLOGATED != PRODUCTION`

Cada objeto deve manter um estado explicito.

---

## 5. Objeto universal de conhecimento

Toda informacao relevante deve poder ser registrada como objeto rastreavel com, no minimo:

```yaml
object_id: uuid
object_type: code|document|event|decision|hypothesis|evidence|task|integration|risk
source: github|drive|slack|local|human|ai
source_ref: string
observed_at: ISO-8601
actor: string
state: OBSERVED
confidence_score: 0
hash_sha256: null
classification: public|internal|restricted|secret
quarantine: true
evidence_refs: []
parent_refs: []
notes: ""
```

### Score de confianca - 0 a 100

O score nao substitui verificacao humana nem evidencias. Ele expressa apenas confianca operacional.

Faixas recomendadas:

- `0-24`: hipotese / informacao fraca / nao verificavel.
- `25-49`: observada em uma fonte, sem corroboracao.
- `50-74`: corroborada parcialmente ou tecnicamente consistente.
- `75-89`: confirmada por evidencia direta, ainda nao homologada.
- `90-100`: validada por evidencia forte, testes e checkpoint aprovado.

Regra: nenhuma IA pode elevar score apenas por repetir a mesma informacao em outro texto derivado.

---

## 6. Universo coordenado de agentes

### M@NDR@CK Master

Orquestra demanda, contexto, prioridade, dependencias, aprovacao, evidencia e handoff.

### CN Guardiao

Aplica politica, permissao, quarentena, lista branca, fail-closed e bloqueio de operacoes proibidas.

### Inventariante

Descobre o que realmente existe e registra caminho, versao, hash, origem e estado.

### Verificador

Compara fontes, datas, branches, hashes, documentos e respostas de IA. Detecta conflito e desatualizacao.

### Catalogador

Transforma informacao em objetos rastreaveis e mantem relacionamentos, dependencias e classificacao.

### Auditor

Registra solicitacao, aprovacao, executor, comando, arquivo, hash antes/depois, resultado, erro e rollback.

### Executor

Executa somente tarefas delimitadas, aprovadas e tecnicamente reversiveis quando aplicavel.

### Adaptadores

Telegram, Slack, Drive, GitHub, Supabase, CFTV, e-mail, webhooks e futuras integracoes. Adaptadores nao governam o sistema; obedecem ao Master e ao Guardiao.

### Interface PWA / Control Center

Apresenta apenas estado real confirmado. Falhas devem aparecer como `NAO CONFIRMADO`, `NOT_CONFIGURED`, `ERROR` ou `NOT_VERIFIED`.

---

## 7. Quarentena semantica

Termos, nomes ou instrucoes capturados por audio/transcricao com baixa confianca nao entram como regra canonica.

Exemplos de comportamento:

1. Registrar o trecho bruto.
2. Marcar `object_type: hypothesis`.
3. Definir `quarantine: true`.
4. Atribuir score baixo.
5. Solicitar confirmacao quando o trecho for material para uma decisao.

Nao corrigir silenciosamente, nao completar por intuicao e nao transformar ruido de transcricao em requisito.

---

## 8. Integracao do MVP atual

O primeiro slice permanece:

`PWA -> API -> Motor de Eventos -> Telegram -> Auditoria`

Esse slice e apenas um adaptador vertical dentro do M@NDR@CK OS. Telegram nao e o nucleo do produto.

O mesmo contrato de eventos deve aceitar futuramente:

`CFTV -> evento -> regra -> acao -> evidencia -> auditoria`

---

## 9. Segredos e arquivos sensiveis

1. Segredos nunca entram em commit, README, logs ou screenshots.
2. `.env` permanece ignorado pelo Git.
3. Tokens reais devem ficar em variavel de ambiente ou cofre de secrets.
4. Pacotes criptografados nao devem ser publicados em repositorio publico como mecanismo de seguranca.
5. O artefato criptografado deve ser armazenado em canal privado/autorizado e referenciado por hash no checkpoint.

---

## 10. Regra para IA recorrente / proxima sessao

Toda IA que retomar o trabalho deve, antes de agir:

1. Ler `bot_master_protocolo.md`.
2. Ler este documento.
3. Ler `diario_desenvolvimento.md`.
4. Ler `HANDOFF_IA_RECURRENTE.md`.
5. Verificar branch e HEAD reais.
6. Comparar o que foi declarado com evidencia direta.
7. Retomar do ultimo checkpoint, sem reiniciar do zero.
8. Nao repetir etapa validada.
9. Nao presumir execucao nao comprovada.
10. Atualizar handoff ao encerrar.

Se uma IA externa enviar nova informacao, ela entra primeiro como `OBSERVED` e, se necessario, em quarentena. Somente apos reconciliacao pode mudar o estado canonico.

---

## 11. Criterio de pronto

Um modulo nao recebe 100% por possuir codigo ou interface.

Para ser considerado integrado, precisa de evidencia proporcional ao risco envolvendo:

- codigo;
- configuracao;
- interface;
- persistencia;
- permissao;
- testes;
- logs;
- rollback quando aplicavel;
- documentacao;
- checkpoint aprovado.

---

## 12. Regra de preservacao

Operacoes destrutivas, formatacao, wipe, exclusao em massa, remocao de protecoes, alteracoes irreversiveis ou exposicao de segredos permanecem bloqueadas por padrao.

Quando uma acao puder causar perda material, o fluxo deve exigir evidencia de backup/rollback e autorizacao especifica do Master antes da execucao.

---

**CN SOLUCOES & ASSESSORIA - M@NDR@CK OS - 2026-08-25**
