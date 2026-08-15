# Arquitetura — CN Ecossistema

**CN Soluções & Assessoria** · Documento técnico · Padrão v2

---

## 1. Princípio que governa tudo

**Transparência-by-design. Sem captura oculta.**

Prova obtida às escondidas é ilícita (CF art. 5º, LVI) e inadmissível em juízo.
O ecossistema inteiro é desenhado para que qualquer registro seja:

- **declarado** — o titular sabe que o evento é registrado;
- **auditável** — existe um elo no ledger para cada acesso;
- **verificável** — o encadeamento por hash denuncia adulteração.

Quando uma credencial secundária ("chave errada") é usada, o sistema **não**
grava tela, câmera, microfone ou localização. Ele abre um **perfil restrito
auditável** (papel `restrito`), com leitura mínima e cada acesso lançado no
ledger. Vigilância furtiva não é uma opção de configuração — ela não existe no
schema.

---

## 2. Visão em camadas

```
┌──────────────────────────────────────────────────────────────┐
│  Ponto de entrada nativo por SO                              │
│  Windows: Credential Provider v2  (MVP — prioridade)         │
│  Linux:   PAM (pam_exec)                                     │
│  Android: DPC / Android Management API                       │
│  iOS:     app gerenciado / supervisionado                    │
└────────────────────────────┬─────────────────────────────────┘
                             │  identidade declarada
┌────────────────────────────▼─────────────────────────────────┐
│  eJuk Bot — motor de atendimento                             │
│  Triagem, coleta guiada, abertura de OS, encaminhamento       │
└────────────────────────────┬─────────────────────────────────┘
                             │  Supabase client (RLS ativa)
┌────────────────────────────▼─────────────────────────────────┐
│  Supabase / PostgreSQL                                        │
│                                                               │
│  schema cn         schema auditoria                           │
│  ├ organizacao     └ evento  (append-only, hash encadeado)    │
│  ├ usuario                                                    │
│  ├ papel/permissao ── RBAC                                    │
│  ├ prestador                                                  │
│  ├ ordem_servico                                              │
│  ├ avaliacao                                                  │
│  ├ artefato        ── hash de fixação                         │
│  └ custodia_elo    ── CN CUSTÓDIA (append-only)               │
└────────────────────────────┬─────────────────────────────────┘
                             │  vw_desempenho_prestador
┌────────────────────────────▼─────────────────────────────────┐
│  score_modeling.py — ranking auditável de prestadores        │
└──────────────────────────────────────────────────────────────┘
```

---

## 3. Isolamento: como um dado não vaza para outra organização

Três barreiras independentes. Qualquer uma sozinha já bloqueia; as três juntas
são defesa em profundidade.

| Barreira | Mecanismo | Onde está |
|---|---|---|
| 1. Tenant | `organizacao_id = cn.org_atual()` em toda policy | RLS |
| 2. Papel | `cn.tem_permissao('...')` em toda policy | RBAC |
| 3. Privilégio | `REVOKE UPDATE, DELETE` nas tabelas seladas | GRANT |

`cn.org_atual()` e `cn.tem_permissao()` são `SECURITY DEFINER`. Isso não é
detalhe de estilo: sem elas, uma policy que lê `cn.usuario` dispararia a RLS de
`cn.usuario`, que leria `cn.usuario` de novo — recursão infinita. As funções
rodam com o dono do schema e cortam o ciclo.

---

## 4. Auditoria imutável

Cada INSERT/UPDATE/DELETE nas tabelas do domínio dispara
`auditoria.registrar()`, que grava uma linha em `auditoria.evento` contendo
`dados_antes` e `dados_depois` em JSONB.

O encadeamento é o que dá força probatória:

```
hash_evento(n) = SHA256( hash_evento(n-1) || ocorrido_em || ator || acao
                         || alvo || dados_antes || dados_depois )
```

Consequências práticas:

- **Alterar** uma linha antiga quebra o hash dela e o de todas as seguintes.
- **Remover** uma linha quebra o elo da seguinte.
- `auditoria.verificar_cadeia()` recalcula tudo e aponta exatamente onde quebrou.
- `auditoria.raiz_merkle()` condensa o ledger inteiro em um hash só — é esse
  valor que vai para o carimbo RFC 3161 e para o OpenTimestamps.

Além do encadeamento, `UPDATE`/`DELETE`/`TRUNCATE` são bloqueados por trigger
*e* revogados por privilégio. Um erro de aplicação não consegue apagar o ledger;
nem um bug de policy.

---

## 5. Cadeia de custódia — CPP art. 158-B

As 10 etapas legais viram valores do enum `cn.etapa_custodia`, e cada evento é
um elo em `cn.custodia_elo`.

| Etapa (lei) | Controle técnico |
|---|---|
| Reconhecimento | UUID do artefato |
| Isolamento | storage WORM / append-only |
| Fixação | SHA-256 no momento zero |
| Coleta | cópia controlada + hash conferido |
| Acondicionamento | contêiner assinado + manifesto |
| Transporte | TLS + hash de trânsito |
| Recebimento | conferência de hash + ator + timestamp |
| Processamento | evento por análise (hash antes/depois) |
| Armazenamento | ledger + árvore de Merkle |
| Descarte | descarte assinado + retenção LGPD |

O trigger `cn.encadear_custodia()` faz mais do que numerar os elos: ele recusa o
INSERT quando o `hash_antes` do elo novo não bate com o `hash_depois` do elo
anterior. **Descontinuidade material não entra no banco** — ela vira exceção no
momento da tentativa, e não uma inconsistência descoberta meses depois pela
defesa.

### Camada de tempo e assinatura

| Instrumento | Papel |
|---|---|
| SHA-256 | fixação |
| RFC 3161 / 5816 | carimbo de tempo confiável |
| OpenTimestamps | ancoragem em blockchain |
| ICP-Brasil (MP 2.200-2) | validade jurídica no Brasil |
| eIDAS (UE 910/2014) | carimbo qualificado — meta europeia |

O par RSA-2048/SHA-256 já em uso na CN Soluções é reaproveitado; não se cria
uma segunda raiz de confiança.

---

## 6. Score de prestadores

`cn.vw_desempenho_prestador` agrega OS, prazo, custo e avaliação.
`score_modeling.py` normaliza quatro eixos em [0,1] e aplica pesos:

| Eixo | Peso | Leitura |
|---|---|---|
| prazo | 0,30 | horas gastas ÷ prazo contratado |
| custo | 0,25 | custo real ÷ custo previsto |
| qualidade | 0,30 | nota média (1..5) reescalada |
| retrabalho | 0,15 | proporção de OS que voltaram |

Dois cuidados deliberados:

- **Ausência de dado é neutra (0,5), nunca punitiva.** Um prestador novo não é
  penalizado por falta de histórico.
- **O score sai acompanhado do eixo.** Um número de 0 a 100 sozinho não se
  defende numa reunião; os quatro eixos, sim. O campo `confianca` avisa quando o
  volume de OS é pequeno demais para sustentar a conclusão.

---

## 7. Ordem de execução

1. Rodar `install.py` (cria diretórios, `.env`, instala dependências).
2. Preencher `.env` com as credenciais do projeto Supabase.
3. Aplicar `cn_ecossistema_completo_v2.sql` via `psql` — ou `scripts/supabase_start.sh`
   para stack local.
4. Criar a organização e o primeiro usuário `admin` (service role).
5. Conferir `auditoria.verificar_cadeia()` — deve retornar zero elos quebrados.
6. Selar a raiz: `auditoria.raiz_merkle()` → RFC 3161 → OpenTimestamps.
7. Integrar o eJuk Bot (ver `ejuk_bot/especificacao.md`).
8. Rodar `score_modeling.py` quando houver volume de OS.

---

**CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876**
