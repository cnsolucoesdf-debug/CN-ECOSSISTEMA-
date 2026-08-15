-- ---------------------------------------------------------------------------
-- CN ECOSSISTEMA — stub do ambiente Supabase para validação local
--
-- O DDL principal depende de `auth.users`, `auth.uid()` e dos papéis que o
-- Supabase provisiona. Em um PostgreSQL cru esses objetos não existem. Este
-- arquivo cria o mínimo necessário para rodar o schema fora do Supabase.
--
-- SOMENTE PARA BASE DESCARTÁVEL. Não aplicar em projeto Supabase real —
-- lá esses objetos já existem, e `auth.uid()` lê o JWT de verdade.
--
-- Uso:
--   psql "$URL_LOCAL" -f scripts/stub_auth_local.sql
--   psql "$URL_LOCAL" -f cn_ecossistema_completo_v2.sql
--   psql "$URL_LOCAL" -f scripts/validar_schema.sql
--
-- CN SOLUÇÕES & ASSESSORIA — WhatsApp (98) 99967-8876
-- ---------------------------------------------------------------------------

create extension if not exists pgcrypto;

-- Papéis são objetos do cluster, não do banco: podem já existir de outra base.
do $$ begin create role anon          nologin; exception when duplicate_object then null; end $$;
do $$ begin create role authenticated nologin; exception when duplicate_object then null; end $$;
do $$ begin create role service_role  nologin; exception when duplicate_object then null; end $$;

create schema if not exists auth;

create table if not exists auth.users (
  id    uuid primary key default gen_random_uuid(),
  email text
);

-- No Supabase, auth.uid() extrai o `sub` do JWT. Aqui lê uma GUC de sessão,
-- o que permite trocar de identidade no teste com:
--   set request.jwt.claim.sub = '<uuid>';
--   reset request.jwt.claim.sub;   -- volta a "anônimo"
create or replace function auth.uid() returns uuid
language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

-- Papel de login para exercitar a RLS. Superusuário e dono da tabela IGNORAM
-- row level security — testar isolamento como `postgres` não prova nada.
do $$ begin create role tester login; exception when duplicate_object then null; end $$;
grant authenticated to tester;
