-- =====================================================================
-- Instagram Clone - Initial Schema
-- Run this in the Supabase SQL Editor (Dashboard > SQL Editor > New query)
-- Safe to re-run: uses IF NOT EXISTS / CREATE OR REPLACE where possible.
-- =====================================================================

-- Needed for gen_random_uuid()
create extension if not exists "pgcrypto";

-- =====================================================================
-- PROFILES
-- =====================================================================
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  username    text unique not null,
  full_name   text,
  bio         text,
  avatar_url  text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- =====================================================================
-- POSTS  (media_urls supports multiple images; media_type: image|video)
-- =====================================================================
create table if not exists public.posts (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  caption     text,
  media_urls  text[] not null default '{}',
  media_type  text not null default 'image' check (media_type in ('image','video')),
  created_at  timestamptz not null default now()
);
create index if not exists posts_user_id_idx  on public.posts(user_id);
create index if not exists posts_created_at_idx on public.posts(created_at desc);

-- =====================================================================
-- POST LIKES
-- =====================================================================
create table if not exists public.post_likes (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references public.posts(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (post_id, user_id)
);
create index if not exists post_likes_post_id_idx on public.post_likes(post_id);

-- =====================================================================
-- COMMENTS
-- =====================================================================
create table if not exists public.comments (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references public.posts(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  content    text not null,
  created_at timestamptz not null default now()
);
create index if not exists comments_post_id_idx on public.comments(post_id);

-- =====================================================================
-- FOLLOWS
-- =====================================================================
create table if not exists public.follows (
  id           uuid primary key default gen_random_uuid(),
  follower_id  uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at   timestamptz not null default now(),
  unique (follower_id, following_id),
  check (follower_id <> following_id)
);
create index if not exists follows_follower_idx  on public.follows(follower_id);
create index if not exists follows_following_idx on public.follows(following_id);

-- =====================================================================
-- STORIES (expire after 24h)
-- =====================================================================
create table if not exists public.stories (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  media_url  text not null,
  media_type text not null default 'image' check (media_type in ('image','video')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists stories_user_id_idx   on public.stories(user_id);
create index if not exists stories_expires_at_idx on public.stories(expires_at);

-- =====================================================================
-- REELS
-- =====================================================================
create table if not exists public.reels (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles(id) on delete cascade,
  video_url     text not null,
  thumbnail_url text,
  caption       text,
  created_at    timestamptz not null default now()
);
create index if not exists reels_user_id_idx on public.reels(user_id);

create table if not exists public.reel_likes (
  id         uuid primary key default gen_random_uuid(),
  reel_id    uuid not null references public.reels(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (reel_id, user_id)
);

create table if not exists public.reel_comments (
  id         uuid primary key default gen_random_uuid(),
  reel_id    uuid not null references public.reels(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  content    text not null,
  created_at timestamptz not null default now()
);

-- =====================================================================
-- CONVERSATIONS & MESSAGES
-- =====================================================================
create table if not exists public.conversations (
  id              uuid primary key default gen_random_uuid(),
  user1_id        uuid not null references public.profiles(id) on delete cascade,
  user2_id        uuid not null references public.profiles(id) on delete cascade,
  last_message    text,
  last_message_at timestamptz,
  created_at      timestamptz not null default now(),
  unique (user1_id, user2_id),
  check (user1_id <> user2_id)
);

create table if not exists public.messages (
  id              uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id       uuid not null references public.profiles(id) on delete cascade,
  content         text not null,
  is_read         boolean not null default false,
  created_at      timestamptz not null default now()
);
create index if not exists messages_conversation_idx on public.messages(conversation_id, created_at);

-- =====================================================================
-- NOTIFICATIONS
-- type: follow | like | comment | message
-- =====================================================================
create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade, -- recipient
  actor_id   uuid not null references public.profiles(id) on delete cascade, -- who caused it
  type       text not null check (type in ('follow','like','comment','message')),
  post_id    uuid references public.posts(id) on delete cascade,
  content    text,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_idx on public.notifications(user_id, created_at desc);

-- =====================================================================
-- SAVED POSTS
-- =====================================================================
create table if not exists public.saved_posts (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  post_id    uuid not null references public.posts(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, post_id)
);

-- =====================================================================
-- HELPER: get or create a 1:1 conversation (ordered pair to keep it unique)
-- =====================================================================
create or replace function public.get_or_create_conversation(other_user uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  me   uuid := auth.uid();
  u1   uuid;
  u2   uuid;
  conv uuid;
begin
  if me is null then
    raise exception 'Not authenticated';
  end if;
  if me < other_user then u1 := me; u2 := other_user;
  else                    u1 := other_user; u2 := me;
  end if;

  select id into conv from public.conversations
    where user1_id = u1 and user2_id = u2;

  if conv is null then
    insert into public.conversations(user1_id, user2_id)
      values (u1, u2) returning id into conv;
  end if;
  return conv;
end;
$$;

-- =====================================================================
-- ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles       enable row level security;
alter table public.posts          enable row level security;
alter table public.post_likes     enable row level security;
alter table public.comments       enable row level security;
alter table public.follows        enable row level security;
alter table public.stories        enable row level security;
alter table public.reels          enable row level security;
alter table public.reel_likes     enable row level security;
alter table public.reel_comments  enable row level security;
alter table public.conversations  enable row level security;
alter table public.messages       enable row level security;
alter table public.notifications  enable row level security;
alter table public.saved_posts    enable row level security;

-- ---- PROFILES ----
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select using (true);
drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert with check (auth.uid() = id);
drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles for update using (auth.uid() = id);

-- ---- POSTS ----
drop policy if exists posts_select on public.posts;
create policy posts_select on public.posts for select using (true);
drop policy if exists posts_insert on public.posts;
create policy posts_insert on public.posts for insert with check (auth.uid() = user_id);
drop policy if exists posts_delete on public.posts;
create policy posts_delete on public.posts for delete using (auth.uid() = user_id);

-- ---- POST LIKES ----
drop policy if exists post_likes_select on public.post_likes;
create policy post_likes_select on public.post_likes for select using (true);
drop policy if exists post_likes_insert on public.post_likes;
create policy post_likes_insert on public.post_likes for insert with check (auth.uid() = user_id);
drop policy if exists post_likes_delete on public.post_likes;
create policy post_likes_delete on public.post_likes for delete using (auth.uid() = user_id);

-- ---- COMMENTS ----
drop policy if exists comments_select on public.comments;
create policy comments_select on public.comments for select using (true);
drop policy if exists comments_insert on public.comments;
create policy comments_insert on public.comments for insert with check (auth.uid() = user_id);
drop policy if exists comments_delete on public.comments;
create policy comments_delete on public.comments for delete using (auth.uid() = user_id);

-- ---- FOLLOWS ----
drop policy if exists follows_select on public.follows;
create policy follows_select on public.follows for select using (true);
drop policy if exists follows_insert on public.follows;
create policy follows_insert on public.follows for insert with check (auth.uid() = follower_id);
drop policy if exists follows_delete on public.follows;
create policy follows_delete on public.follows for delete using (auth.uid() = follower_id);

-- ---- STORIES ----
drop policy if exists stories_select on public.stories;
create policy stories_select on public.stories for select using (true);
drop policy if exists stories_insert on public.stories;
create policy stories_insert on public.stories for insert with check (auth.uid() = user_id);
drop policy if exists stories_delete on public.stories;
create policy stories_delete on public.stories for delete using (auth.uid() = user_id);

-- ---- REELS ----
drop policy if exists reels_select on public.reels;
create policy reels_select on public.reels for select using (true);
drop policy if exists reels_insert on public.reels;
create policy reels_insert on public.reels for insert with check (auth.uid() = user_id);
drop policy if exists reels_delete on public.reels;
create policy reels_delete on public.reels for delete using (auth.uid() = user_id);

drop policy if exists reel_likes_select on public.reel_likes;
create policy reel_likes_select on public.reel_likes for select using (true);
drop policy if exists reel_likes_insert on public.reel_likes;
create policy reel_likes_insert on public.reel_likes for insert with check (auth.uid() = user_id);
drop policy if exists reel_likes_delete on public.reel_likes;
create policy reel_likes_delete on public.reel_likes for delete using (auth.uid() = user_id);

drop policy if exists reel_comments_select on public.reel_comments;
create policy reel_comments_select on public.reel_comments for select using (true);
drop policy if exists reel_comments_insert on public.reel_comments;
create policy reel_comments_insert on public.reel_comments for insert with check (auth.uid() = user_id);
drop policy if exists reel_comments_delete on public.reel_comments;
create policy reel_comments_delete on public.reel_comments for delete using (auth.uid() = user_id);

-- ---- CONVERSATIONS ----
drop policy if exists conversations_select on public.conversations;
create policy conversations_select on public.conversations for select
  using (auth.uid() = user1_id or auth.uid() = user2_id);
drop policy if exists conversations_insert on public.conversations;
create policy conversations_insert on public.conversations for insert
  with check (auth.uid() = user1_id or auth.uid() = user2_id);
drop policy if exists conversations_update on public.conversations;
create policy conversations_update on public.conversations for update
  using (auth.uid() = user1_id or auth.uid() = user2_id);

-- ---- MESSAGES ----
drop policy if exists messages_select on public.messages;
create policy messages_select on public.messages for select
  using (exists (
    select 1 from public.conversations c
    where c.id = conversation_id
      and (c.user1_id = auth.uid() or c.user2_id = auth.uid())
  ));
drop policy if exists messages_insert on public.messages;
create policy messages_insert on public.messages for insert
  with check (
    auth.uid() = sender_id and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.user1_id = auth.uid() or c.user2_id = auth.uid())
    )
  );
drop policy if exists messages_update on public.messages;
create policy messages_update on public.messages for update
  using (exists (
    select 1 from public.conversations c
    where c.id = conversation_id
      and (c.user1_id = auth.uid() or c.user2_id = auth.uid())
  ));

-- ---- NOTIFICATIONS ----
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select
  using (auth.uid() = user_id);
-- any authenticated user may create a notification directed at someone else
drop policy if exists notifications_insert on public.notifications;
create policy notifications_insert on public.notifications for insert
  with check (auth.uid() = actor_id);
drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update
  using (auth.uid() = user_id);
drop policy if exists notifications_delete on public.notifications;
create policy notifications_delete on public.notifications for delete
  using (auth.uid() = user_id);

-- ---- SAVED POSTS ----
drop policy if exists saved_posts_select on public.saved_posts;
create policy saved_posts_select on public.saved_posts for select
  using (auth.uid() = user_id);
drop policy if exists saved_posts_insert on public.saved_posts;
create policy saved_posts_insert on public.saved_posts for insert
  with check (auth.uid() = user_id);
drop policy if exists saved_posts_delete on public.saved_posts;
create policy saved_posts_delete on public.saved_posts for delete
  using (auth.uid() = user_id);

-- =====================================================================
-- REALTIME: broadcast message & conversation changes
-- =====================================================================
do $$
begin
  begin
    alter publication supabase_realtime add table public.messages;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.conversations;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.notifications;
  exception when duplicate_object then null;
  end;
end $$;
