-- =============================================================================
-- VINOVIM — Initial schema
-- Tables: profiles, user_addons, library_items, watch_history
--
-- Sync model
--   * Every row carries `updated_at` (set by the server on every write) and a
--     soft-delete tombstone `deleted_at`. Clients pull rows with
--     `updated_at > last_sync_at` (tombstones included) and push upserts.
--   * `user_id` is denormalised on child tables so RLS stays a single,
--     index-backed equality check. A composite FK (profile_id, user_id)
--     guarantees a row can only point at a profile owned by the same user.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- profiles — one account can own several viewing profiles
-- ---------------------------------------------------------------------------
create table public.profiles (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null default auth.uid()
               references auth.users (id) on delete cascade,
  name         text not null check (char_length(btrim(name)) between 1 and 32),
  avatar       text check (avatar is null or char_length(avatar) <= 64),
  is_kids      boolean not null default false,
  is_default   boolean not null default false,
  preferences  jsonb not null default '{}'::jsonb
               check (jsonb_typeof(preferences) = 'object'),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz,
  constraint profiles_id_user_key unique (id, user_id)
);

create index profiles_user_id_idx on public.profiles (user_id);
create index profiles_sync_idx on public.profiles (user_id, updated_at);
-- At most one live default profile per account.
create unique index profiles_one_default_idx
  on public.profiles (user_id) where is_default and deleted_at is null;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Max 6 live profiles per account.
create or replace function public.enforce_profile_limit()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (select count(*) from public.profiles
       where user_id = new.user_id and deleted_at is null) >= 6 then
    raise exception 'profile_limit_reached' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger profiles_enforce_limit
  before insert on public.profiles
  for each row execute function public.enforce_profile_limit();

-- ---------------------------------------------------------------------------
-- user_addons — addons installed on an account (addon manifests)
-- ---------------------------------------------------------------------------
create table public.user_addons (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null default auth.uid()
                   references auth.users (id) on delete cascade,
  transport_url    text not null
                   check (transport_url ~* '^https?://' and char_length(transport_url) <= 2048),
  addon_id         text not null check (char_length(addon_id) between 1 and 256),
  manifest         jsonb not null check (jsonb_typeof(manifest) = 'object'),
  config           jsonb not null default '{}'::jsonb
                   check (jsonb_typeof(config) = 'object'),
  enabled          boolean not null default true,
  position         integer not null default 0,
  last_status      text not null default 'unknown'
                   check (last_status in ('ok', 'error', 'unknown')),
  last_checked_at  timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  deleted_at       timestamptz,
  constraint user_addons_user_url_key unique (user_id, transport_url)
);

create index user_addons_sync_idx on public.user_addons (user_id, updated_at);
create index user_addons_order_idx
  on public.user_addons (user_id, position) where deleted_at is null;

create trigger user_addons_set_updated_at
  before update on public.user_addons
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- library_items — saved titles / favourites, per profile
-- ---------------------------------------------------------------------------
create table public.library_items (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null default auth.uid(),
  profile_id      uuid not null,
  content_id      text not null check (char_length(content_id) between 1 and 256),
  content_type    text not null
                  check (content_type in ('movie', 'series', 'channel', 'tv', 'other')),
  title           text not null check (char_length(title) between 1 and 512),
  poster_url      text check (poster_url is null or char_length(poster_url) <= 2048),
  background_url  text check (background_url is null or char_length(background_url) <= 2048),
  release_info    text check (release_info is null or char_length(release_info) <= 64),
  is_favorite     boolean not null default false,
  added_at        timestamptz not null default now(),
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  deleted_at      timestamptz,
  constraint library_items_profile_fkey foreign key (profile_id, user_id)
    references public.profiles (id, user_id) on delete cascade,
  constraint library_items_profile_content_key unique (profile_id, content_id)
);

create index library_items_sync_idx on public.library_items (user_id, updated_at);
create index library_items_profile_idx
  on public.library_items (profile_id, added_at desc) where deleted_at is null;

create trigger library_items_set_updated_at
  before update on public.library_items
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- watch_history — playback progress per profile, per title / episode
-- ---------------------------------------------------------------------------
create table public.watch_history (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null default auth.uid(),
  profile_id       uuid not null,
  content_id       text not null check (char_length(content_id) between 1 and 256),
  content_type     text not null
                   check (content_type in ('movie', 'series', 'channel', 'tv', 'other')),
  -- Episode / video id ('' for movies) — keeps the unique key NULL-free.
  video_id         text not null default '' check (char_length(video_id) <= 256),
  season           integer check (season is null or season >= 0),
  episode          integer check (episode is null or episode >= 0),
  title            text not null check (char_length(title) between 1 and 512),
  episode_title    text check (episode_title is null or char_length(episode_title) <= 512),
  poster_url       text check (poster_url is null or char_length(poster_url) <= 2048),
  position_ms      bigint not null default 0 check (position_ms >= 0),
  duration_ms      bigint not null default 0 check (duration_ms >= 0),
  completed        boolean not null default false,
  last_watched_at  timestamptz not null default now(),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  deleted_at       timestamptz,
  constraint watch_history_profile_fkey foreign key (profile_id, user_id)
    references public.profiles (id, user_id) on delete cascade,
  constraint watch_history_profile_video_key unique (profile_id, content_id, video_id)
);

create index watch_history_sync_idx on public.watch_history (user_id, updated_at);
create index watch_history_continue_idx
  on public.watch_history (profile_id, last_watched_at desc)
  where deleted_at is null and completed = false;

create trigger watch_history_set_updated_at
  before update on public.watch_history
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- Default profile on sign-up
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  display_name text;
begin
  display_name := coalesce(
    nullif(btrim(new.raw_user_meta_data ->> 'name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Perfil'
  );
  insert into public.profiles (user_id, name, is_default)
  values (new.id, left(display_name, 32), true);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

revoke execute on function public.handle_new_user() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security — every row is private to its owner
-- ---------------------------------------------------------------------------
alter table public.profiles      enable row level security;
alter table public.user_addons   enable row level security;
alter table public.library_items enable row level security;
alter table public.watch_history enable row level security;

revoke all on public.profiles, public.user_addons,
              public.library_items, public.watch_history from anon;

do $$
declare
  t text;
begin
  foreach t in array array['profiles', 'user_addons', 'library_items', 'watch_history']
  loop
    execute format(
      'create policy %1$I on public.%2$I for select to authenticated
         using ((select auth.uid()) = user_id)', t || '_select_own', t);
    execute format(
      'create policy %1$I on public.%2$I for insert to authenticated
         with check ((select auth.uid()) = user_id)', t || '_insert_own', t);
    execute format(
      'create policy %1$I on public.%2$I for update to authenticated
         using ((select auth.uid()) = user_id)
         with check ((select auth.uid()) = user_id)', t || '_update_own', t);
    execute format(
      'create policy %1$I on public.%2$I for delete to authenticated
         using ((select auth.uid()) = user_id)', t || '_delete_own', t);
  end loop;
end;
$$;
