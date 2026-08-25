# HANDOFF - IA RECORRENTE - CN RAIZ / M@NDR@CK

**Data de abertura:** 2026-08-25  
**Branch de trabalho:** `feature/mandrack-mvp-telegram-pwa`  
**Base confirmada:** `2c0693b235ce0c163b1acb0c82cbb08816aec791`  
**Producao:** NO-GO

---

## Regra de entrada

Antes de qualquer resposta executiva ou alteracao, a IA deve ler:

1. `cn_ecossistema/bot_master_protocolo.md`
2. `cn_ecossistema/docs/MANDRACK_OS_GOVERNANCE_v0.1.md`
3. `cn_ecossistema/diario_desenvolvimento.md`
4. este handoff

Depois deve confirmar o HEAD real da branch e comparar com o checkpoint abaixo.

---

## Estado conhecido nesta passagem

### Confirmado

- Repositorio: `cnsolucoesdf-debug/CN-ECOSSISTEMA-`.
- Branch base original: `claude/status-geral-wo5waz`.
- Commit base confirmado: `2c0693b235ce0c163b1acb0c82cbb08816aec791`.
- Branch segura criada: `feature/mandrack-mvp-telegram-pwa`.
- `bot_master_protocolo.md` preservado sem sobrescrita.
- Camada de governanca M@NDR@CK OS adicionada como documento complementar.

### Conhecimento do repositorio ja observado

- Schema SQL com RLS/RBAC/auditoria append-only.
- `install.py` com suporte declarado a Termux/Linux/Windows.
- `ejuk_bot/` existe como especificacao/documentacao; implementacao real deve ser verificada antes de declarar pronto.
- Telegram, FastAPI e PWA nao devem ser declarados implementados sem codigo/teste direto na branch atual.

---

## Objetivo do proximo executor

Continuar o slice:

`PWA -> API -> Motor de Eventos -> Telegram -> Auditoria`

Sem transformar Telegram no nucleo do produto. O nucleo e o M@NDR@CK OS governado pelo CN RAIZ.

---

## Regra de recebimento de outra IA

Toda resposta de IA externa deve entrar como informacao `OBSERVED`.

Processo obrigatorio:

`RECEBER -> IDENTIFICAR ORIGEM -> DATAR -> CLASSIFICAR -> COMPARAR COM GITHUB -> COMPARAR COM CHECKPOINT -> QUARENTENAR SE HOUVER CONFLITO -> VALIDAR -> SOMENTE ENTAO ATUALIZAR ESTADO`

Nao aceitar frases como "pronto", "integrado" ou "testado" sem evidencia concreta de arquivos, commit e testes.

---

## Regra de arquivos recebidos

1. Calcular SHA-256 antes de transformacao quando houver acesso aos bytes.
2. Registrar nome, tamanho, origem, data e hash.
3. Nao abrir segredos em tela ou log.
4. Se houver duvida sobre origem/integridade, colocar em quarentena.
5. Arquivo criptografado deve permanecer em canal privado; repositorio publico armazena apenas referencia/hash quando necessario.

---

## Estados aceitos

`OBSERVED`
`CONFIRMED`
`IMPLEMENTED`
`EXECUTED`
`TESTED`
`VALIDATED`
`HOMOLOGATED`
`PRODUCTION`
`BLOCKED`
`QUARANTINED`
`NOT_VERIFIED`

Nunca promover estado por inferencia.

---

## Proximo passo unico

**Implementar e testar o primeiro slice funcional na branch atual, reutilizando o que ja existir e produzindo evidencias reais de cada arquivo e teste.**

Ao encerrar, atualizar este arquivo e `diario_desenvolvimento.md` com:

- commit final;
- arquivos alterados;
- testes PASS/FAIL/NOT_TESTED;
- bloqueios;
- riscos;
- proximo passo unico.

---

**CN SOLUCOES & ASSESSORIA - HANDOFF CONTROLADO**
