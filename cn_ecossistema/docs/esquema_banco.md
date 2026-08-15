# Esquema do banco — referência de tabelas

**CN Soluções & Assessoria** · fonte: `cn_ecossistema_completo_v2.sql`

---

## Diagrama de relacionamento

```
                        ┌──────────────────┐
                        │  cn.organizacao  │
                        └────────┬─────────┘
                                 │ 1:N (organizacao_id em toda tabela do domínio)
        ┌────────────────────────┼────────────────────────┐
        │                        │                        │
┌───────▼──────┐        ┌────────▼────────┐      ┌────────▼────────┐
│ cn.usuario   │        │  cn.prestador   │      │  cn.artefato    │
│ (= auth.users)│        └────────┬────────┘      └────────┬────────┘
└───────┬──────┘                 │ 1:N                    │ 1:N
        │ N:M                    │                        │
┌───────▼───────────┐   ┌────────▼─────────┐     ┌────────▼─────────┐
│ cn.usuario_papel  │   │ cn.ordem_servico │     │ cn.custodia_elo  │
└───────┬───────────┘   └────────┬─────────┘     │  (append-only)   │
        │ N:M                    │ 1:N           │  elo_anterior ──┐│
┌───────▼──────┐        ┌────────▼────────┐      └─────────────────┼┘
│  cn.papel    │        │  cn.avaliacao   │            auto-ref ───┘
└───────┬──────┘        └─────────────────┘
        │ N:M
┌───────▼─────────────┐
│ cn.papel_permissao  │──▶ cn.permissao
└─────────────────────┘

    Toda tabela acima ──trigger──▶ auditoria.evento (append-only, encadeado)
```

---

## Tabelas do domínio

### `cn.organizacao`
Raiz do isolamento multi-inquilino. Toda tabela do domínio carrega
`organizacao_id`, e toda policy compara com `cn.org_atual()`.

| Coluna | Tipo | Nota |
|---|---|---|
| `id` | uuid PK | |
| `nome` | text | |
| `cnpj` | text unique | |
| `ativo` | boolean | |

### `cn.usuario`
Espelho de `auth.users`. **A chave primária é o `id` do Supabase Auth** — não há
id próprio, para que `auth.uid()` case direto sem tabela intermediária.

### `cn.papel` / `cn.permissao` / `cn.papel_permissao` / `cn.usuario_papel`
RBAC clássico. Papéis de partida: `admin`, `perito`, `operador`, `auditor`,
`restrito`. Permissões no formato `recurso.acao` (`os.ler`, `custodia.registrar`…).

O catálogo (`papel`, `permissao`, `papel_permissao`) é legível por qualquer
autenticado e gravável só via `service_role` — mudar o mapa de permissões é ato
administrativo, não operação de aplicação.

### `cn.prestador` / `cn.ordem_servico` / `cn.avaliacao`
Domínio operacional. `ordem_servico` guarda `prazo_horas`, `custo_previsto`,
`custo_real` e `retrabalho` — são exatamente os quatro insumos do score.

`unique (organizacao_id, codigo)` permite que duas organizações usem a mesma
numeração de OS sem colidir.

---

## Tabelas seladas

### `cn.artefato`
| Coluna | Nota |
|---|---|
| `hash_sha256` | Hash de fixação (momento zero). `check` exige 64 hexdigits minúsculos. |
| `storage_path` | Caminho no bucket WORM |

**Sem policy de UPDATE ou DELETE.** Um artefato fixado não se reescreve. Correção
se faz registrando um artefato novo e um elo de custódia que explique a relação.

### `cn.custodia_elo`
Um elo por evento da cadeia. Campos conforme o schema CN CUSTÓDIA:
`custody_id`, `artefato_id`, `etapa`, `ator`, `timestamp_iso`, `hash_antes`,
`hash_depois`, `rfc3161_token`, `assinatura_rsa`, `opentimestamps_proof`,
`observacao`.

Acrescentados pelo trigger, não pelo cliente:

| Coluna | Origem |
|---|---|
| `sequencia` | `max(sequencia) + 1` por artefato |
| `elo_anterior` | último elo do mesmo artefato |
| `hash_elo` | `SHA256(hash_elo anterior ‖ campos do elo)` |

**Regra de continuidade:** se `hash_antes` do elo novo não for igual ao
`hash_depois` do elo anterior, o INSERT levanta exceção
(`integrity_constraint_violation`). A quebra é recusada, não registrada.

### `auditoria.evento`
| Coluna | Nota |
|---|---|
| `dados_antes` / `dados_depois` | JSONB da linha inteira |
| `hash_anterior` / `hash_evento` | encadeamento global do ledger |
| `ator` / `ator_id` | resolvidos por `cn.ator_atual()` e `auth.uid()` |

Preenchida só por trigger. `INSERT` direto por `authenticated` é revogado.

---

## Funções

| Função | Tipo | Para quê |
|---|---|---|
| `cn.org_atual()` | stable, definer | Organização do usuário corrente |
| `cn.tem_permissao(text)` | stable, definer | Checagem RBAC usada por toda policy |
| `cn.eh_admin()` | stable, definer | Atalho para `org.gerenciar` |
| `cn.ator_atual()` | stable, definer | E-mail do ator, ou `sistema@cnsolucoes` |
| `auditoria.verificar_cadeia()` | stable, definer | Recalcula o ledger; `ok = false` = adulteração |
| `auditoria.raiz_merkle(uuid)` | stable, definer | Raiz do ledger inteiro, ou da cadeia de um artefato |

> As três primeiras são `SECURITY DEFINER` por necessidade, não por conveniência:
> uma policy que lesse `cn.usuario` sob RLS entraria em recursão infinita.

---

## Visão analítica

`cn.vw_desempenho_prestador` — criada com `security_invoker = true`, ou seja,
**a RLS de quem consulta continua valendo dentro da visão.** Uma visão comum em
PostgreSQL roda com os privilégios do dono e furaria o isolamento entre
organizações.

Colunas: `total_os`, `os_concluidas`, `os_retrabalho`, `horas_medias`,
`prazo_medio_horas`, `fator_custo`, `nota_media`.

---

## Consultas úteis

```sql
-- O ledger está íntegro?
select count(*) filter (where not ok) as elos_quebrados
  from auditoria.verificar_cadeia();

-- Raiz para carimbar via RFC 3161 / OpenTimestamps
select auditoria.raiz_merkle();

-- Cadeia completa de um artefato, em ordem legal
select sequencia, etapa, ator, timestamp_iso, hash_antes, hash_depois
  from cn.custodia_elo
 where artefato_id = '00000000-0000-0000-0000-000000000000'
 order by sequencia;

-- Quem tocou em quê nas últimas 24h
select ocorrido_em, ator, acao, tabela_alvo, registro_id
  from auditoria.evento
 where ocorrido_em > now() - interval '24 hours'
 order by ocorrido_em desc;

-- Permissões efetivas de um usuário
select p.codigo as papel, perm.codigo as permissao
  from cn.usuario_papel up
  join cn.papel p            on p.id = up.papel_id
  join cn.papel_permissao pp on pp.papel_id = p.id
  join cn.permissao perm     on perm.id = pp.permissao_id
 where up.usuario_id = auth.uid();
```

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
