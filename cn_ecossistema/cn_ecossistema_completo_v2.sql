-- =====================================================================
-- CN ECOSSISTEMA — SCRIPT DDL PRINCIPAL v2
-- Alvo: Supabase / PostgreSQL 15+
-- Padrão: CN Soluções & Assessoria
--
-- Camadas entregues por este script:
--   1. Multi-tenant (organizacao) com isolamento por RLS
--   2. RBAC (papel -> permissao) resolvido por funções SECURITY DEFINER
--   3. Auditoria imutável (append-only, encadeada por hash SHA-256)
--   4. Cadeia de custódia CPP art. 158-B (10 etapas) sobre artefatos
--   5. Domínio operacional (prestador / ordem de serviço / avaliação)
--
-- Princípio inegociável: transparência-by-design.
-- Nada aqui captura tela, câmera, microfone ou localização de forma oculta.
-- Todo registro de acesso é declarado, auditável e legível pelo titular.
--
-- Execução: idempotente. Pode ser reaplicado sobre a mesma base.
-- =====================================================================

begin;

create extension if not exists pgcrypto;

create schema if not exists cn;
create schema if not exists auditoria;

comment on schema cn        is 'Domínio operacional do CN Ecossistema.';
comment on schema auditoria is 'Ledger append-only. Nenhuma linha aqui pode ser alterada ou removida.';


-- =====================================================================
-- 1. TIPOS
-- =====================================================================

do $$ begin
  create type cn.etapa_custodia as enum (
    'reconhecimento',   -- UUID do artefato
    'isolamento',       -- storage WORM / append-only
    'fixacao',          -- hash SHA-256 no momento zero
    'coleta',           -- cópia controlada + hash conferido
    'acondicionamento', -- contêiner assinado + manifesto
    'transporte',       -- TLS + hash de trânsito
    'recebimento',      -- conferência de hash + ator + timestamp
    'processamento',    -- evento por análise (hash antes/depois)
    'armazenamento',    -- ledger + árvore de Merkle
    'descarte'          -- descarte assinado + retenção LGPD
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type cn.acao_auditoria as enum (
    'insert','update','delete','login','logout','acesso_negado','exportacao','selagem'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type cn.status_os as enum ('aberta','em_execucao','concluida','cancelada');
exception when duplicate_object then null; end $$;


-- =====================================================================
-- 2. MULTI-TENANT E IDENTIDADE
-- =====================================================================

create table if not exists cn.organizacao (
  id          uuid primary key default gen_random_uuid(),
  nome        text not null,
  cnpj        text unique,
  ativo       boolean not null default true,
  criado_em   timestamptz not null default now()
);

create table if not exists cn.usuario (
  id              uuid primary key references auth.users(id) on delete restrict,
  organizacao_id  uuid not null references cn.organizacao(id) on delete restrict,
  nome            text not null,
  email           text not null,
  ativo           boolean not null default true,
  criado_em       timestamptz not null default now()
);
create index if not exists ix_usuario_org on cn.usuario(organizacao_id);

comment on table cn.usuario is
  'Espelho de auth.users com vínculo organizacional. A chave primária é o id do Supabase Auth.';


-- =====================================================================
-- 3. RBAC
-- =====================================================================

create table if not exists cn.papel (
  id         uuid primary key default gen_random_uuid(),
  codigo     text not null unique,
  nome       text not null,
  descricao  text
);

create table if not exists cn.permissao (
  id         uuid primary key default gen_random_uuid(),
  codigo     text not null unique,
  descricao  text
);

create table if not exists cn.papel_permissao (
  papel_id      uuid not null references cn.papel(id)     on delete cascade,
  permissao_id  uuid not null references cn.permissao(id) on delete cascade,
  primary key (papel_id, permissao_id)
);

create table if not exists cn.usuario_papel (
  usuario_id      uuid not null references cn.usuario(id) on delete cascade,
  papel_id        uuid not null references cn.papel(id)   on delete cascade,
  organizacao_id  uuid not null references cn.organizacao(id) on delete cascade,
  concedido_em    timestamptz not null default now(),
  concedido_por   uuid references cn.usuario(id),
  primary key (usuario_id, papel_id, organizacao_id)
);

-- Papéis de partida ------------------------------------------------------
insert into cn.papel (codigo, nome, descricao) values
  ('admin',      'Administrador',  'Controle total dentro da própria organização.'),
  ('perito',     'Perito',         'Opera cadeia de custódia e artefatos.'),
  ('operador',   'Operador',       'Opera ordens de serviço e prestadores.'),
  ('auditor',    'Auditor',        'Leitura irrestrita do ledger. Não escreve no domínio.'),
  ('restrito',   'Perfil Restrito','Perfil auditável aberto por credencial secundária. Somente leitura mínima.')
on conflict (codigo) do nothing;

insert into cn.permissao (codigo, descricao) values
  ('org.gerenciar',       'Gerenciar dados da organização'),
  ('usuario.gerenciar',   'Criar, editar e desativar usuários'),
  ('papel.conceder',      'Conceder e revogar papéis'),
  ('prestador.ler',       'Consultar prestadores'),
  ('prestador.escrever',  'Criar e editar prestadores'),
  ('os.ler',              'Consultar ordens de serviço'),
  ('os.escrever',         'Criar e editar ordens de serviço'),
  ('artefato.ler',        'Consultar artefatos'),
  ('artefato.escrever',   'Registrar artefatos e fixar hash'),
  ('custodia.registrar',  'Registrar elos de cadeia de custódia'),
  ('auditoria.ler',       'Ler o ledger de auditoria')
on conflict (codigo) do nothing;

-- admin: tudo
insert into cn.papel_permissao (papel_id, permissao_id)
select p.id, x.id from cn.papel p cross join cn.permissao x where p.codigo = 'admin'
on conflict do nothing;

-- perito: artefato + custódia + leitura
insert into cn.papel_permissao (papel_id, permissao_id)
select p.id, x.id from cn.papel p join cn.permissao x
  on x.codigo in ('artefato.ler','artefato.escrever','custodia.registrar','os.ler','prestador.ler')
where p.codigo = 'perito'
on conflict do nothing;

-- operador: domínio operacional
insert into cn.papel_permissao (papel_id, permissao_id)
select p.id, x.id from cn.papel p join cn.permissao x
  on x.codigo in ('prestador.ler','prestador.escrever','os.ler','os.escrever')
where p.codigo = 'operador'
on conflict do nothing;

-- auditor: leitura do ledger e do domínio
insert into cn.papel_permissao (papel_id, permissao_id)
select p.id, x.id from cn.papel p join cn.permissao x
  on x.codigo in ('auditoria.ler','artefato.ler','os.ler','prestador.ler')
where p.codigo = 'auditor'
on conflict do nothing;

-- restrito: leitura mínima, declarada e auditada
insert into cn.papel_permissao (papel_id, permissao_id)
select p.id, x.id from cn.papel p join cn.permissao x on x.codigo in ('os.ler')
where p.codigo = 'restrito'
on conflict do nothing;


-- =====================================================================
-- 4. RESOLUÇÃO DE CONTEXTO (SECURITY DEFINER)
--    Sem estas funções as policies entrariam em recursão ao ler cn.usuario.
-- =====================================================================

create or replace function cn.org_atual()
returns uuid
language sql stable security definer set search_path = cn, public as $$
  select u.organizacao_id from cn.usuario u where u.id = auth.uid() and u.ativo;
$$;

create or replace function cn.tem_permissao(p_codigo text)
returns boolean
language sql stable security definer set search_path = cn, public as $$
  select exists (
    select 1
      from cn.usuario_papel up
      join cn.papel_permissao pp on pp.papel_id = up.papel_id
      join cn.permissao perm     on perm.id     = pp.permissao_id
      join cn.usuario u          on u.id        = up.usuario_id
     where up.usuario_id     = auth.uid()
       and up.organizacao_id = u.organizacao_id
       and u.ativo
       and perm.codigo = p_codigo
  );
$$;

create or replace function cn.eh_admin()
returns boolean
language sql stable security definer set search_path = cn, public as $$
  select cn.tem_permissao('org.gerenciar');
$$;

create or replace function cn.ator_atual()
returns text
language sql stable security definer set search_path = cn, public as $$
  select coalesce((select u.email from cn.usuario u where u.id = auth.uid()),
                  'sistema@cnsolucoes');
$$;


-- =====================================================================
-- 5. DOMÍNIO OPERACIONAL
-- =====================================================================

create table if not exists cn.prestador (
  id              uuid primary key default gen_random_uuid(),
  organizacao_id  uuid not null references cn.organizacao(id) on delete restrict,
  nome            text not null,
  documento       text,
  especialidade   text,
  ativo           boolean not null default true,
  criado_em       timestamptz not null default now()
);
create index if not exists ix_prestador_org on cn.prestador(organizacao_id);

create table if not exists cn.ordem_servico (
  id              uuid primary key default gen_random_uuid(),
  organizacao_id  uuid not null references cn.organizacao(id) on delete restrict,
  prestador_id    uuid references cn.prestador(id) on delete set null,
  codigo          text not null,
  titulo          text not null,
  descricao       text,
  status          cn.status_os not null default 'aberta',
  aberta_em       timestamptz not null default now(),
  prazo_horas     numeric(10,2),
  concluida_em    timestamptz,
  custo_previsto  numeric(14,2),
  custo_real      numeric(14,2),
  retrabalho      boolean not null default false,
  criado_por      uuid references cn.usuario(id),
  unique (organizacao_id, codigo)
);
create index if not exists ix_os_org       on cn.ordem_servico(organizacao_id);
create index if not exists ix_os_prestador on cn.ordem_servico(prestador_id);

create table if not exists cn.avaliacao (
  id                uuid primary key default gen_random_uuid(),
  organizacao_id    uuid not null references cn.organizacao(id) on delete restrict,
  ordem_servico_id  uuid not null references cn.ordem_servico(id) on delete cascade,
  nota              smallint not null check (nota between 1 and 5),
  comentario        text,
  criado_em         timestamptz not null default now()
);
create index if not exists ix_avaliacao_os on cn.avaliacao(ordem_servico_id);


-- =====================================================================
-- 6. ARTEFATOS E CADEIA DE CUSTÓDIA (CPP art. 158-B)
-- =====================================================================

create table if not exists cn.artefato (
  id                uuid primary key default gen_random_uuid(),
  organizacao_id    uuid not null references cn.organizacao(id) on delete restrict,
  ordem_servico_id  uuid references cn.ordem_servico(id) on delete set null,
  nome              text not null,
  mime              text,
  tamanho_bytes     bigint check (tamanho_bytes >= 0),
  hash_sha256       text not null check (hash_sha256 ~ '^[a-f0-9]{64}$'),
  storage_path      text,
  criado_por        uuid references cn.usuario(id),
  criado_em         timestamptz not null default now()
);
create index if not exists ix_artefato_org  on cn.artefato(organizacao_id);
create index if not exists ix_artefato_hash on cn.artefato(hash_sha256);

comment on column cn.artefato.hash_sha256 is
  'Hash de fixação (momento zero). Minúsculo, 64 hexdigits. Nunca reescrito.';

-- Ledger de custódia: um elo por evento, encadeado por hash ---------------
create table if not exists cn.custodia_elo (
  custody_id           uuid primary key default gen_random_uuid(),
  artefato_id          uuid not null references cn.artefato(id) on delete restrict,
  organizacao_id       uuid not null references cn.organizacao(id) on delete restrict,
  sequencia            bigint not null,
  etapa                cn.etapa_custodia not null,
  ator                 text not null,
  timestamp_iso        timestamptz not null default now(),
  hash_antes           text check (hash_antes  ~ '^[a-f0-9]{64}$'),
  hash_depois          text check (hash_depois ~ '^[a-f0-9]{64}$'),
  rfc3161_token        text,
  assinatura_rsa       text,
  opentimestamps_proof text,
  observacao           text,
  elo_anterior         uuid references cn.custodia_elo(custody_id),
  hash_elo             text not null,
  unique (artefato_id, sequencia)
);
create index if not exists ix_custodia_artefato on cn.custodia_elo(artefato_id, sequencia);

comment on table cn.custodia_elo is
  'Append-only. UPDATE e DELETE bloqueados por trigger e por REVOKE. '
  'hash_elo encadeia o elo anterior, tornando qualquer remoção detectável.';


-- =====================================================================
-- 7. AUDITORIA IMUTÁVEL
-- =====================================================================

create table if not exists auditoria.evento (
  id             bigint generated always as identity primary key,
  ocorrido_em    timestamptz not null default now(),
  organizacao_id uuid,
  ator           text not null,
  ator_id        uuid,
  acao           cn.acao_auditoria not null,
  schema_alvo    text,
  tabela_alvo    text,
  registro_id    text,
  dados_antes    jsonb,
  dados_depois   jsonb,
  origem_ip      inet,
  hash_anterior  text,
  hash_evento    text not null
);
create index if not exists ix_evento_tabela on auditoria.evento(schema_alvo, tabela_alvo, registro_id);
create index if not exists ix_evento_ator   on auditoria.evento(ator_id, ocorrido_em desc);

comment on table auditoria.evento is
  'Ledger append-only encadeado por SHA-256. Uma linha removida quebra a cadeia e é detectável.';


-- Bloqueio de mutação -----------------------------------------------------
create or replace function auditoria.bloquear_alteracao()
returns trigger
language plpgsql as $$
begin
  raise exception
    'Registro imutável: % em %.% é proibido (auditoria append-only).',
    tg_op, tg_table_schema, tg_table_name
    using errcode = 'insufficient_privilege';
end;
$$;

drop trigger if exists trg_evento_imutavel on auditoria.evento;
create trigger trg_evento_imutavel
  before update or delete or truncate on auditoria.evento
  for each statement execute function auditoria.bloquear_alteracao();

drop trigger if exists trg_custodia_imutavel on cn.custodia_elo;
create trigger trg_custodia_imutavel
  before update or delete or truncate on cn.custodia_elo
  for each statement execute function auditoria.bloquear_alteracao();


-- Encadeamento de hash do ledger de auditoria -----------------------------
create or replace function auditoria.encadear_evento()
returns trigger
language plpgsql security definer set search_path = auditoria, cn, public as $$
declare
  v_anterior text;
begin
  select e.hash_evento into v_anterior
    from auditoria.evento e order by e.id desc limit 1;

  new.hash_anterior := v_anterior;
  new.hash_evento := encode(digest(
      coalesce(v_anterior,'GENESIS')
      || '|' || coalesce(new.ocorrido_em::text,'')
      || '|' || coalesce(new.ator,'')
      || '|' || coalesce(new.acao::text,'')
      || '|' || coalesce(new.schema_alvo,'')
      || '|' || coalesce(new.tabela_alvo,'')
      || '|' || coalesce(new.registro_id,'')
      || '|' || coalesce(new.dados_antes::text,'')
      || '|' || coalesce(new.dados_depois::text,''),
      'sha256'), 'hex');
  return new;
end;
$$;

drop trigger if exists trg_evento_encadear on auditoria.evento;
create trigger trg_evento_encadear
  before insert on auditoria.evento
  for each row execute function auditoria.encadear_evento();


-- Encadeamento e sequência do ledger de custódia --------------------------
create or replace function cn.encadear_custodia()
returns trigger
language plpgsql security definer set search_path = cn, public as $$
declare
  v_ant   cn.custodia_elo%rowtype;
begin
  select * into v_ant
    from cn.custodia_elo
   where artefato_id = new.artefato_id
   order by sequencia desc limit 1;

  new.sequencia    := coalesce(v_ant.sequencia, 0) + 1;
  new.elo_anterior := v_ant.custody_id;

  -- Continuidade material: o hash_antes deve casar com o hash_depois do elo anterior.
  if v_ant.custody_id is not null
     and new.hash_antes is not null
     and v_ant.hash_depois is not null
     and new.hash_antes <> v_ant.hash_depois then
    raise exception
      'Quebra de cadeia de custódia no artefato %: hash_antes (%) não corresponde ao hash_depois do elo % (%).',
      new.artefato_id, new.hash_antes, v_ant.sequencia, v_ant.hash_depois
      using errcode = 'integrity_constraint_violation';
  end if;

  new.hash_elo := encode(digest(
      coalesce(v_ant.hash_elo,'GENESIS')
      || '|' || new.artefato_id::text
      || '|' || new.sequencia::text
      || '|' || new.etapa::text
      || '|' || new.ator
      || '|' || new.timestamp_iso::text
      || '|' || coalesce(new.hash_antes,'')
      || '|' || coalesce(new.hash_depois,''),
      'sha256'), 'hex');
  return new;
end;
$$;

drop trigger if exists trg_custodia_encadear on cn.custodia_elo;
create trigger trg_custodia_encadear
  before insert on cn.custodia_elo
  for each row execute function cn.encadear_custodia();


-- Trigger genérico de auditoria aplicado ao domínio -----------------------
create or replace function auditoria.registrar()
returns trigger
language plpgsql security definer set search_path = auditoria, cn, public as $$
declare
  v_org uuid;
  v_id  text;
begin
  begin
    v_org := case tg_op when 'DELETE' then (to_jsonb(old)->>'organizacao_id')::uuid
                        else (to_jsonb(new)->>'organizacao_id')::uuid end;
  exception when others then v_org := null;
  end;

  v_id := case tg_op when 'DELETE' then to_jsonb(old)->>'id' else to_jsonb(new)->>'id' end;

  insert into auditoria.evento
    (organizacao_id, ator, ator_id, acao, schema_alvo, tabela_alvo,
     registro_id, dados_antes, dados_depois)
  values
    (v_org, cn.ator_atual(), auth.uid(), lower(tg_op)::cn.acao_auditoria,
     tg_table_schema, tg_table_name, v_id,
     case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) end,
     case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) end);

  return case tg_op when 'DELETE' then old else new end;
end;
$$;

do $$
declare t text;
begin
  foreach t in array array['organizacao','usuario','usuario_papel','prestador',
                           'ordem_servico','avaliacao','artefato','custodia_elo']
  loop
    execute format('drop trigger if exists trg_auditoria on cn.%I', t);
    execute format(
      'create trigger trg_auditoria after insert or update or delete on cn.%I
         for each row execute function auditoria.registrar()', t);
  end loop;
end $$;


-- Verificação da cadeia e raiz de Merkle ----------------------------------
create or replace function auditoria.verificar_cadeia()
returns table (id bigint, ok boolean, hash_esperado text, hash_registrado text)
language plpgsql stable security definer set search_path = auditoria, public as $$
declare
  r        record;
  v_ant    text := null;
  v_calc   text;
begin
  for r in select * from auditoria.evento order by id loop
    v_calc := encode(digest(
        coalesce(v_ant,'GENESIS')
        || '|' || coalesce(r.ocorrido_em::text,'')
        || '|' || coalesce(r.ator,'')
        || '|' || coalesce(r.acao::text,'')
        || '|' || coalesce(r.schema_alvo,'')
        || '|' || coalesce(r.tabela_alvo,'')
        || '|' || coalesce(r.registro_id,'')
        || '|' || coalesce(r.dados_antes::text,'')
        || '|' || coalesce(r.dados_depois::text,''),
        'sha256'), 'hex');
    id := r.id; ok := (v_calc = r.hash_evento);
    hash_esperado := v_calc; hash_registrado := r.hash_evento;
    return next;
    v_ant := r.hash_evento;
  end loop;
end;
$$;

comment on function auditoria.verificar_cadeia() is
  'Recalcula o encadeamento inteiro. Qualquer linha com ok = false indica adulteração ou remoção.';

create or replace function auditoria.raiz_merkle(p_artefato_id uuid default null)
returns text
language plpgsql stable security definer set search_path = auditoria, cn, public as $$
declare
  v_nivel text[];
  v_prox  text[];
  i       int;
begin
  if p_artefato_id is null then
    select array_agg(hash_evento order by id) into v_nivel from auditoria.evento;
  else
    select array_agg(hash_elo order by sequencia) into v_nivel
      from cn.custodia_elo where artefato_id = p_artefato_id;
  end if;

  if v_nivel is null or array_length(v_nivel,1) is null then
    return null;
  end if;

  while array_length(v_nivel,1) > 1 loop
    v_prox := array[]::text[];
    i := 1;
    while i <= array_length(v_nivel,1) loop
      if i + 1 <= array_length(v_nivel,1) then
        v_prox := v_prox || encode(digest(v_nivel[i] || v_nivel[i+1], 'sha256'), 'hex');
      else
        v_prox := v_prox || v_nivel[i];   -- nó ímpar sobe inalterado
      end if;
      i := i + 2;
    end loop;
    v_nivel := v_prox;
  end loop;

  return v_nivel[1];
end;
$$;

comment on function auditoria.raiz_merkle(uuid) is
  'Raiz de Merkle do ledger completo (sem argumento) ou da cadeia de um artefato. '
  'Publicar esta raiz via RFC 3161 / OpenTimestamps sela o estado do ledger no tempo.';


-- =====================================================================
-- 8. ROW LEVEL SECURITY
-- =====================================================================

alter table cn.organizacao    enable row level security;
alter table cn.usuario        enable row level security;
alter table cn.papel          enable row level security;
alter table cn.permissao      enable row level security;
alter table cn.papel_permissao enable row level security;
alter table cn.usuario_papel  enable row level security;
alter table cn.prestador      enable row level security;
alter table cn.ordem_servico  enable row level security;
alter table cn.avaliacao      enable row level security;
alter table cn.artefato       enable row level security;
alter table cn.custodia_elo   enable row level security;
alter table auditoria.evento  enable row level security;

-- Organização -------------------------------------------------------------
drop policy if exists org_leitura on cn.organizacao;
create policy org_leitura on cn.organizacao
  for select using (id = cn.org_atual());

drop policy if exists org_escrita on cn.organizacao;
create policy org_escrita on cn.organizacao
  for update using (id = cn.org_atual() and cn.tem_permissao('org.gerenciar'))
          with check (id = cn.org_atual());

-- Usuário -----------------------------------------------------------------
drop policy if exists usuario_leitura on cn.usuario;
create policy usuario_leitura on cn.usuario
  for select using (id = auth.uid() or organizacao_id = cn.org_atual());

drop policy if exists usuario_escrita on cn.usuario;
create policy usuario_escrita on cn.usuario
  for all using (organizacao_id = cn.org_atual() and cn.tem_permissao('usuario.gerenciar'))
      with check (organizacao_id = cn.org_atual() and cn.tem_permissao('usuario.gerenciar'));

-- Catálogo RBAC: leitura aberta a autenticados, escrita só via service_role
drop policy if exists papel_leitura on cn.papel;
create policy papel_leitura on cn.papel for select using (auth.uid() is not null);

drop policy if exists permissao_leitura on cn.permissao;
create policy permissao_leitura on cn.permissao for select using (auth.uid() is not null);

drop policy if exists papel_permissao_leitura on cn.papel_permissao;
create policy papel_permissao_leitura on cn.papel_permissao for select using (auth.uid() is not null);

drop policy if exists usuario_papel_leitura on cn.usuario_papel;
create policy usuario_papel_leitura on cn.usuario_papel
  for select using (usuario_id = auth.uid() or organizacao_id = cn.org_atual());

drop policy if exists usuario_papel_escrita on cn.usuario_papel;
create policy usuario_papel_escrita on cn.usuario_papel
  for all using (organizacao_id = cn.org_atual() and cn.tem_permissao('papel.conceder'))
      with check (organizacao_id = cn.org_atual() and cn.tem_permissao('papel.conceder'));

-- Domínio operacional -----------------------------------------------------
drop policy if exists prestador_leitura on cn.prestador;
create policy prestador_leitura on cn.prestador
  for select using (organizacao_id = cn.org_atual() and cn.tem_permissao('prestador.ler'));

drop policy if exists prestador_escrita on cn.prestador;
create policy prestador_escrita on cn.prestador
  for all using (organizacao_id = cn.org_atual() and cn.tem_permissao('prestador.escrever'))
      with check (organizacao_id = cn.org_atual() and cn.tem_permissao('prestador.escrever'));

drop policy if exists os_leitura on cn.ordem_servico;
create policy os_leitura on cn.ordem_servico
  for select using (organizacao_id = cn.org_atual() and cn.tem_permissao('os.ler'));

drop policy if exists os_escrita on cn.ordem_servico;
create policy os_escrita on cn.ordem_servico
  for all using (organizacao_id = cn.org_atual() and cn.tem_permissao('os.escrever'))
      with check (organizacao_id = cn.org_atual() and cn.tem_permissao('os.escrever'));

drop policy if exists avaliacao_leitura on cn.avaliacao;
create policy avaliacao_leitura on cn.avaliacao
  for select using (organizacao_id = cn.org_atual() and cn.tem_permissao('os.ler'));

drop policy if exists avaliacao_escrita on cn.avaliacao;
create policy avaliacao_escrita on cn.avaliacao
  for all using (organizacao_id = cn.org_atual() and cn.tem_permissao('os.escrever'))
      with check (organizacao_id = cn.org_atual() and cn.tem_permissao('os.escrever'));

-- Artefato ----------------------------------------------------------------
drop policy if exists artefato_leitura on cn.artefato;
create policy artefato_leitura on cn.artefato
  for select using (organizacao_id = cn.org_atual() and cn.tem_permissao('artefato.ler'));

drop policy if exists artefato_insercao on cn.artefato;
create policy artefato_insercao on cn.artefato
  for insert with check (organizacao_id = cn.org_atual() and cn.tem_permissao('artefato.escrever'));

-- Sem policy de UPDATE/DELETE: artefato fixado não se reescreve.

-- Custódia: insert e select apenas. -------------------------------------
drop policy if exists custodia_leitura on cn.custodia_elo;
create policy custodia_leitura on cn.custodia_elo
  for select using (organizacao_id = cn.org_atual()
                    and (cn.tem_permissao('artefato.ler') or cn.tem_permissao('auditoria.ler')));

drop policy if exists custodia_insercao on cn.custodia_elo;
create policy custodia_insercao on cn.custodia_elo
  for insert with check (organizacao_id = cn.org_atual() and cn.tem_permissao('custodia.registrar'));

-- Auditoria: leitura para auditor. Ninguém escreve direto. ---------------
drop policy if exists evento_leitura on auditoria.evento;
create policy evento_leitura on auditoria.evento
  for select using (organizacao_id = cn.org_atual() and cn.tem_permissao('auditoria.ler'));


-- =====================================================================
-- 9. GRANTS — defesa em profundidade além da RLS
-- =====================================================================

grant usage on schema cn, auditoria to authenticated;

grant select on all tables in schema cn to authenticated;
grant insert, update, delete on cn.organizacao, cn.usuario, cn.usuario_papel,
      cn.prestador, cn.ordem_servico, cn.avaliacao to authenticated;
grant insert on cn.artefato, cn.custodia_elo to authenticated;

-- Imutabilidade no nível do privilégio, não só do trigger:
revoke update, delete, truncate on cn.artefato    from authenticated;
revoke update, delete, truncate on cn.custodia_elo from authenticated;

grant select on auditoria.evento to authenticated;
revoke insert, update, delete, truncate on auditoria.evento from authenticated;

grant execute on function cn.org_atual(), cn.tem_permissao(text), cn.eh_admin(),
      cn.ator_atual(), auditoria.verificar_cadeia(), auditoria.raiz_merkle(uuid)
      to authenticated;


-- =====================================================================
-- 10. VISÃO ANALÍTICA — insumo do score_modeling.py
-- =====================================================================

create or replace view cn.vw_desempenho_prestador
with (security_invoker = true) as
select
  p.id                                   as prestador_id,
  p.organizacao_id,
  p.nome,
  p.especialidade,
  count(os.id)                           as total_os,
  count(os.id) filter (where os.status = 'concluida')  as os_concluidas,
  count(os.id) filter (where os.retrabalho)            as os_retrabalho,
  avg(extract(epoch from (os.concluida_em - os.aberta_em)) / 3600.0)
    filter (where os.concluida_em is not null)         as horas_medias,
  avg(os.prazo_horas)                    as prazo_medio_horas,
  avg(os.custo_real / nullif(os.custo_previsto, 0))    as fator_custo,
  avg(a.nota)                            as nota_media
from cn.prestador p
left join cn.ordem_servico os on os.prestador_id = p.id
left join cn.avaliacao a      on a.ordem_servico_id = os.id
group by p.id, p.organizacao_id, p.nome, p.especialidade;

grant select on cn.vw_desempenho_prestador to authenticated;

commit;

-- =====================================================================
-- CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
-- =====================================================================
