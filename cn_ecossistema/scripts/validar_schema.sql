-- ---------------------------------------------------------------------------
-- CN ECOSSISTEMA — validação funcional do schema
--
-- Confere que as garantias do projeto são reais, não declaradas:
--   isolamento entre organizações, RBAC, imutabilidade do ledger,
--   encadeamento por hash e recusa de quebra de cadeia de custódia.
--
-- Uso (contra base descartável, NUNCA produção):
--   psql "$SUPABASE_DB_URL" -f scripts/validar_schema.sql
--
-- Fora do Supabase, aplique antes o stub de auth/ — ver README §Validação.
-- Os blocos marcados "deve FALHAR" imprimem ERROR: isso é o resultado correto.
--
-- CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
-- ---------------------------------------------------------------------------

\set ON_ERROR_STOP off
\pset pager off

\set org1 '''aaaaaaaa-0000-0000-0000-000000000001'''
\set org2 '''aaaaaaaa-0000-0000-0000-000000000002'''
\set usr1 '''bbbbbbbb-0000-0000-0000-000000000001'''
\set usr2 '''bbbbbbbb-0000-0000-0000-000000000002'''
\set art1 '''cccccccc-0000-0000-0000-000000000001'''

-- ===========================================================================
-- Semeadura — duas organizações independentes
-- ===========================================================================
insert into cn.organizacao (id, nome, cnpj) values
  (:org1, 'Organização A', '00000000000191'),
  (:org2, 'Organização B', '00000000000272')
on conflict do nothing;

insert into auth.users (id, email) values
  (:usr1, 'admin@org-a'), (:usr2, 'operador@org-b')
on conflict do nothing;

insert into cn.usuario (id, organizacao_id, nome, email) values
  (:usr1, :org1, 'Admin A',    'admin@org-a'),
  (:usr2, :org2, 'Operador B', 'operador@org-b')
on conflict do nothing;

insert into cn.usuario_papel (usuario_id, papel_id, organizacao_id)
  select :usr1, p.id, :org1 from cn.papel p where p.codigo = 'admin'
on conflict do nothing;
insert into cn.usuario_papel (usuario_id, papel_id, organizacao_id)
  select :usr2, p.id, :org2 from cn.papel p where p.codigo = 'operador'
on conflict do nothing;

insert into cn.ordem_servico (organizacao_id, codigo, titulo) values
  (:org1, 'OS-A-001', 'Chamado da Organização A'),
  (:org2, 'OS-B-001', 'Chamado da Organização B')
on conflict do nothing;

\echo ''
\echo '### 1. Auditoria dispara sozinha nos INSERTs acima'
select count(*) > 0 as passou, count(*) as eventos from auditoria.evento;

\echo ''
\echo '### 2. Cadeia de auditoria íntegra (elos_quebrados deve ser 0)'
select count(*) filter (where not ok) = 0 as passou,
       count(*) filter (where not ok)     as elos_quebrados,
       count(*)                           as total
  from auditoria.verificar_cadeia();

\echo ''
\echo '### 3. UPDATE no ledger — deve FALHAR'
update auditoria.evento set ator = 'falsificado' where id = 1;

\echo ''
\echo '### 4. DELETE no ledger — deve FALHAR'
delete from auditoria.evento where id = 1;

-- ===========================================================================
-- Cadeia de custódia
-- ===========================================================================
insert into cn.artefato (id, organizacao_id, nome, mime, tamanho_bytes, hash_sha256)
values (:art1, :org1, 'evidencia.pdf', 'application/pdf', 1024,
        'aaaa000000000000000000000000000000000000000000000000000000000001')
on conflict do nothing;

\echo ''
\echo '### 5. Elo 1 (fixacao) — deve passar'
insert into cn.custodia_elo (artefato_id, organizacao_id, etapa, ator, hash_depois)
values (:art1, :org1, 'fixacao', 'perito@cnsolucoes',
        'aaaa000000000000000000000000000000000000000000000000000000000001');

\echo ''
\echo '### 6. Elo 2 (processamento) com continuidade CORRETA — deve passar'
insert into cn.custodia_elo (artefato_id, organizacao_id, etapa, ator, hash_antes, hash_depois)
values (:art1, :org1, 'processamento', 'perito@cnsolucoes',
        'aaaa000000000000000000000000000000000000000000000000000000000001',
        'bbbb000000000000000000000000000000000000000000000000000000000002');

\echo ''
\echo '### 7. Elo 3 com hash_antes QUEBRADO — deve FALHAR (esta é a garantia central)'
insert into cn.custodia_elo (artefato_id, organizacao_id, etapa, ator, hash_antes, hash_depois)
values (:art1, :org1, 'armazenamento', 'invasor',
        'dead000000000000000000000000000000000000000000000000000000000099',
        'cccc000000000000000000000000000000000000000000000000000000000003');

\echo ''
\echo '### 8. Sequência e encadeamento gerados pelo trigger'
select sequencia, etapa, left(hash_elo, 16) as hash_elo,
       elo_anterior is not null as tem_anterior
  from cn.custodia_elo where artefato_id = :art1 order by sequencia;

\echo ''
\echo '### 9. UPDATE em elo de custódia — deve FALHAR'
update cn.custodia_elo set ator = 'outro' where artefato_id = :art1;

\echo ''
\echo '### 10. Raiz de Merkle (valor a carimbar via RFC 3161 / OpenTimestamps)'
select left(auditoria.raiz_merkle(:art1), 24) as raiz_artefato,
       left(auditoria.raiz_merkle(), 24)      as raiz_ledger;

-- ===========================================================================
-- Isolamento — exige papel de login que herde `authenticated`.
-- No Supabase isso já existe; local, crie com:
--   create role tester login; grant authenticated to tester;
-- e rode os SELECTs abaixo conectado como `tester`, definindo a identidade:
--   set request.jwt.claim.sub = '<uuid do usuário>';
--
-- Superusuário e dono da tabela ignoram RLS — testar como postgres não prova nada.
-- ===========================================================================

\echo ''
\echo '### 11. Isolamento entre organizações (rode como `tester`, não como postgres)'
\echo '    set request.jwt.claim.sub = ''bbbbbbbb-0000-0000-0000-000000000001'';'
\echo '    select codigo from cn.ordem_servico;   -- esperado: apenas OS-A-001'
\echo '    set request.jwt.claim.sub = ''bbbbbbbb-0000-0000-0000-000000000002'';'
\echo '    select codigo from cn.ordem_servico;   -- esperado: apenas OS-B-001'
\echo '    reset request.jwt.claim.sub;'
\echo '    select count(*) from cn.ordem_servico; -- esperado: 0 (sem identidade)'
\echo ''
\echo '### 12. RBAC e privilégio (também como `tester`)'
\echo '    insert into cn.artefato ...   -- operador sem artefato.escrever: RLS recusa'
\echo '    delete from cn.artefato;      -- REVOKE recusa antes mesmo da RLS'
\echo '    select * from cn.vw_desempenho_prestador; -- security_invoker: só a própria org'
\echo ''
