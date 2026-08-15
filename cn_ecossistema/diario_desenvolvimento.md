# Diário de desenvolvimento — CN Ecossistema

**CN Soluções & Assessoria** · log de trabalho e checkpoints de estado

Formato: entrada por sessão, mais recente no topo. Cada entrada declara o que
ficou **pronto**, o que ficou **pendente** e qual é a **próxima decisão**.

---

## 2026-08-15 — Checkpoint 001: estrutura inicial versionada

### Contexto

Levantamento do estado dos repositórios encontrou os três vazios:

| Repositório | Estado encontrado |
|---|---|
| `CN-ECOSSISTEMA-` | 0 branches, 0 commits |
| `cn-controle-geral` | 0 branches, 0 commits |
| `cn-controle-geral-df` | 1 commit — só `README.md` (22 bytes) e um `.zip` de 394 bytes contendo apenas esse mesmo README |

Diagnóstico: o upload por `.zip` pela interface web do GitHub não trouxe o
projeto. O código do CN Controle Geral **não estava versionado em lugar nenhum**.

A partir do documento `ESTRUTURA_COMPLETA_PROJETO.txt` (07/08/2026), a árvore
foi materializada no `CN-ECOSSISTEMA-`.

### Pronto

- **`cn_ecossistema_completo_v2.sql`** — DDL principal:
  - multi-inquilino por `organizacao` com RLS em todas as tabelas;
  - RBAC (`papel` → `permissao`) com 5 papéis e 11 permissões de partida;
  - resolução de contexto via `SECURITY DEFINER` (`cn.org_atual`,
    `cn.tem_permissao`) — evita recursão de policy;
  - `auditoria.evento` append-only, encadeado por SHA-256, com trigger genérico
    aplicado a 8 tabelas do domínio;
  - `cn.custodia_elo` com as 10 etapas do CPP art. 158-B em enum, encadeamento
    por hash e **recusa de INSERT** quando `hash_antes` ≠ `hash_depois` do elo
    anterior;
  - `auditoria.verificar_cadeia()` e `auditoria.raiz_merkle()`;
  - imutabilidade em duas camadas: trigger de bloqueio **e** `REVOKE`;
  - `cn.vw_desempenho_prestador` com `security_invoker = true`.
- **`score_modeling.py`** — quatro eixos (prazo 30%, custo 25%, qualidade 30%,
  retrabalho 15%), ausência de dado tratada como neutra, campo `confianca` por
  volume de OS, saída CSV/JSON com SHA-256 impresso.
- **`install.py`** — Termux/Linux/Windows, `--dry-run`, `--verificar`,
  `--sem-deps`; detecta Termux antes de Linux; gera `.env` com permissão 600.
- **`scripts/supabase_start.sh` / `supabase_stop.sh`** — stack local; o `stop
  --zerar` exige confirmação digitada porque apaga o ledger.
- **`scripts/stub_auth_local.sql` / `validar_schema.sql`** — permitem rodar e
  validar o schema fora do Supabase, em base descartável.
- **`docs/`** — `arquitetura.md`, `esquema_banco.md`, `conformidade.md`
  (mapeamento norma → exige → onde entra), `explicacao_popular.md`.
- **`ejuk_bot/`** — `especificacao.md` (contrato de dados, proibições, estados)
  e `fluxos.md` (F1–F7, cada um com caminho de falha declarado).
- **`bot_master_protocolo.md`** — diretrizes inegociáveis e ordem canônica.

### Pendente

| # | Item | Bloqueio |
|---|---|---|
| 1 | `assinar_cn.py` | Precisa do par RSA-2048 existente da CN — não versionar chave privada |
| 2 | Migrations versionadas (`supabase/migrations/`) | Hoje o DDL é script único; virar migration quando a base for para produção |
| 3 | Seed de organização + primeiro `admin` | Depende de um projeto Supabase real |
| 4 | Testes do encadeamento (pgTAP) | Cobrir: rejeição de UPDATE, quebra de cadeia, recursão de policy |
| 5 | Credential Provider Windows | MVP do ponto de entrada nativo — ainda não iniciado |
| 6 | Implementação do eJuk Bot | Só a especificação existe; falta o código |
| 7 | Consolidar `cn-controle-geral` e `cn-controle-geral-df` | Decisão do responsável — hoje são duplicatas vazias |

### Verificado nesta sessão

O DDL **foi executado** contra PostgreSQL 16.13 real (cluster local descartável,
com `scripts/stub_auth_local.sql` no lugar do ambiente Supabase). Resultado:

| # | Verificação | Resultado |
|---|---|---|
| 1 | Aplicação do DDL em base limpa | passou |
| 2 | Reaplicação do DDL (idempotência) | passou |
| 3 | Trigger de auditoria dispara sozinho nos INSERTs | 8 eventos gerados |
| 4 | `verificar_cadeia()` — encadeamento SHA-256 | 0 elos quebrados |
| 5 | `UPDATE` em `auditoria.evento` | recusado |
| 6 | `DELETE` em `auditoria.evento` | recusado |
| 7 | Elo de custódia com continuidade correta | aceito |
| 8 | Elo com `hash_antes` divergente | **recusado** (garantia central) |
| 9 | `sequencia` e `elo_anterior` gerados pelo trigger | corretos |
| 10 | `UPDATE` em `cn.custodia_elo` | recusado |
| 11 | `raiz_merkle()` por artefato e do ledger | retorna hash |
| 12 | Isolamento: org A vê só `OS-A-001` | passou |
| 13 | Isolamento: org B vê só `OS-B-001` | passou |
| 14 | Sem identidade (anônimo) | 0 linhas |
| 15 | Operador sem `artefato.escrever` tenta inserir | RLS recusou |
| 16 | Operador tenta `DELETE` em artefato | `REVOKE` recusou antes da RLS |
| 17 | `vw_desempenho_prestador` sob `security_invoker` | respeitou a RLS |
| 18 | `score_modeling.py` com dados de exemplo | ranking correto; prestador sem histórico ficou neutro, não punido |

Os testes 12 a 17 rodaram como papel `tester` (membro de `authenticated`), não
como `postgres` — superusuário e dono de tabela ignoram RLS, e testar como eles
não provaria nada.

Ressalva: PostgreSQL **16** local contra alvo **15+** do Supabase. Nada usado é
específico de 16, mas a primeira aplicação no projeto real ainda é o teste que
vale.

### Próxima decisão

Definir se o `CN-ECOSSISTEMA-` passa a ser o repositório único do projeto — o
que implica arquivar `cn-controle-geral` e `cn-controle-geral-df` — ou se o
controle geral segue em repositório separado consumindo este schema.

Isso muda onde entra o item 2 da lista de pendências e não deve ser decidido
por quem escreve o código.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
