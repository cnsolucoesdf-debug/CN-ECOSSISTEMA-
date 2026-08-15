# CN ECOSSISTEMA

**CN Soluções & Assessoria** · plataforma de gestão operacional com auditoria
imutável e cadeia de custódia digital.

---

## O que é

Um banco de dados que registra o trabalho da empresa e as evidências que ela
guarda de um jeito que **terceiros conseguem conferir** — inclusive quem duvida.

Três camadas sustentam isso:

| Camada | O que garante |
|---|---|
| **RLS + RBAC** | Uma organização nunca enxerga o dado da outra; cada papel alcança só o que precisa |
| **Auditoria imutável** | Todo INSERT/UPDATE/DELETE vira evento encadeado por SHA-256 — alterar ou remover quebra a cadeia e é detectável |
| **CN CUSTÓDIA** | As 10 etapas do CPP art. 158-B, com recusa de registro quando a continuidade de hash não fecha |

**Princípio inegociável: transparência-by-design.** Nada aqui captura tela,
câmera, microfone ou localização de forma oculta. Prova oculta é ilícita
(CF art. 5º, LVI) e inadmissível — ver `cn_ecossistema/docs/conformidade.md`.

---

## Estrutura

```
cn_ecossistema/
├── docs/
│   ├── arquitetura.md             Documento técnico principal
│   ├── esquema_banco.md           Referência de tabelas e funções
│   ├── conformidade.md            norma → exige → onde entra
│   └── explicacao_popular.md      Sem termo técnico, para decisão de negócio
├── ejuk_bot/
│   ├── especificacao.md           Motor de atendimento: contrato e limites
│   └── fluxos.md                  F1–F7, cada um com caminho de falha
├── scripts/
│   ├── supabase_start.sh          Sobe a stack local e aplica o DDL
│   └── supabase_stop.sh           Derruba (--zerar apaga o ledger, com confirmação)
├── cn_ecossistema_completo_v2.sql DDL principal — RLS, RBAC, auditoria
├── score_modeling.py              Ranking auditável de prestadores
├── install.py                     Instalador Android/Termux, Linux, Windows
├── bot_master_protocolo.md        Diretrizes inegociáveis do laboratório
└── diario_desenvolvimento.md      Checkpoints e pendências
```

---

## Começando

```bash
cd cn_ecossistema

python install.py --verificar     # diagnostica o ambiente
python install.py                 # cria .env, diretórios e instala dependências

# preencha o .env com as credenciais do Supabase, depois:
psql "$SUPABASE_DB_URL" -f cn_ecossistema_completo_v2.sql

# o ledger está íntegro?
psql "$SUPABASE_DB_URL" -c "select count(*) filter (where not ok) from auditoria.verificar_cadeia();"
```

Para stack local com Docker: `./scripts/supabase_start.sh`.

Ordem completa de execução em `cn_ecossistema/bot_master_protocolo.md` §2.

---

## Validação

O schema foi executado e testado contra PostgreSQL real. Para reproduzir em base
descartável (nunca em produção):

```bash
cd cn_ecossistema
psql "$URL_LOCAL" -f scripts/stub_auth_local.sql        # simula o ambiente Supabase
psql "$URL_LOCAL" -f cn_ecossistema_completo_v2.sql
psql "$URL_LOCAL" -f scripts/validar_schema.sql
```

Os blocos marcados **"deve FALHAR"** imprimem `ERROR:` — esse é o resultado
correto: são as tentativas de adulterar o ledger e de quebrar a cadeia de
custódia sendo recusadas.

O isolamento entre organizações precisa ser testado como o papel `tester`
(criado pelo stub), **não** como `postgres` — superusuário e dono de tabela
ignoram RLS.

## Estado atual

Estrutura versionada, documentada e validada — 18 verificações registradas em
`cn_ecossistema/diario_desenvolvimento.md`, junto das pendências e do próximo
passo em aberto.

---

## Requisitos

Python 3.10+ · PostgreSQL 15+ (Supabase) · `psql` · Docker e Supabase CLI
(apenas para a stack local).

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
