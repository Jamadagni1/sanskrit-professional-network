-- Sanskrit Professional Network | V16 Supabase database foundation
-- Run once in Supabase Dashboard -> SQL Editor after creating a project.
-- This script creates app tables, profile auto-creation, and baseline RLS.
-- Review policies before public production launch.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null default 'विद्यार्थी',
  headline text not null default '',
  institution text not null default '',
  location text not null default '',
  about text not null default '',
  avatar_url text,
  skills text[] not null default '{}',
  education jsonb not null default '[]'::jsonb,
  experience jsonb not null default '[]'::jsonb,
  publications jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(user_id) on delete cascade,
  body text not null default '',
  post_type text not null default 'text' check (post_type in ('text','article','event','photo','video','document')),
  media_urls text[] not null default '{}',
  visibility text not null default 'public' check (visibility in ('public','connections','private')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null references public.profiles(user_id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.jobs (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(user_id) on delete cascade,
  title text not null,
  institution text not null default '',
  location text not null default '',
  employment_type text not null default 'Full-time',
  description text not null default '',
  media_url text,
  media_type text,
  status text not null default 'open' check (status in ('open','closed','draft')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.job_applications (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.jobs(id) on delete cascade,
  applicant_id uuid not null references public.profiles(user_id) on delete cascade,
  cover_note text not null default '',
  status text not null default 'submitted' check (status in ('submitted','reviewing','shortlisted','rejected','withdrawn')),
  created_at timestamptz not null default now(),
  unique (job_id, applicant_id)
);

create table if not exists public.connections (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles(user_id) on delete cascade,
  receiver_id uuid not null references public.profiles(user_id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined','blocked')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (requester_id <> receiver_id),
  unique (requester_id, receiver_id)
);

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references public.profiles(user_id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(user_id) on delete cascade,
  body text not null default '',
  attachment_url text,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  title text not null,
  body text not null default '',
  notification_type text not null default 'general',
  related_id uuid,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_posts_author_created on public.posts(author_id, created_at desc);
create index if not exists idx_comments_post_created on public.post_comments(post_id, created_at);
create index if not exists idx_jobs_status_created on public.jobs(status, created_at desc);
create index if not exists idx_applications_job on public.job_applications(job_id, created_at desc);
create index if not exists idx_connections_receiver_status on public.connections(receiver_id, status);
create index if not exists idx_messages_conversation_created on public.messages(conversation_id, created_at);
create index if not exists idx_notifications_user_created on public.notifications(user_id, created_at desc);

-- Automatically create a public profile row when Supabase Auth creates a user.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id, full_name, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'role', 'विद्यार्थी')
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

-- Enable Row Level Security on every client-accessible table.
alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.post_comments enable row level security;
alter table public.post_likes enable row level security;
alter table public.jobs enable row level security;
alter table public.job_applications enable row level security;
alter table public.connections enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.notifications enable row level security;

-- Profiles: authenticated users can view professional profiles; only owner edits.
drop policy if exists "profiles_select_authenticated" on public.profiles;
create policy "profiles_select_authenticated" on public.profiles
for select to authenticated using (true);
drop policy if exists "profiles_insert_self" on public.profiles;
create policy "profiles_insert_self" on public.profiles
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "profiles_update_self" on public.profiles;
create policy "profiles_update_self" on public.profiles
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Posts: authenticated users can read public posts and their own posts.
drop policy if exists "posts_read_visible" on public.posts;
create policy "posts_read_visible" on public.posts
for select to authenticated using (visibility = 'public' or author_id = auth.uid());
drop policy if exists "posts_insert_own" on public.posts;
create policy "posts_insert_own" on public.posts
for insert to authenticated with check (author_id = auth.uid());
drop policy if exists "posts_update_own" on public.posts;
create policy "posts_update_own" on public.posts
for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());
drop policy if exists "posts_delete_own" on public.posts;
create policy "posts_delete_own" on public.posts
for delete to authenticated using (author_id = auth.uid());

-- Comments and likes.
drop policy if exists "comments_read_authenticated" on public.post_comments;
create policy "comments_read_authenticated" on public.post_comments
for select to authenticated using (exists (
  select 1 from public.posts p where p.id = post_comments.post_id
));
drop policy if exists "comments_insert_own" on public.post_comments;
create policy "comments_insert_own" on public.post_comments
for insert to authenticated with check (author_id = auth.uid());
drop policy if exists "comments_delete_own" on public.post_comments;
create policy "comments_delete_own" on public.post_comments
for delete to authenticated using (author_id = auth.uid());
drop policy if exists "likes_read_authenticated" on public.post_likes;
create policy "likes_read_authenticated" on public.post_likes
for select to authenticated using (exists (
  select 1 from public.posts p where p.id = post_likes.post_id
));
drop policy if exists "likes_insert_own" on public.post_likes;
create policy "likes_insert_own" on public.post_likes
for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "likes_delete_own" on public.post_likes;
create policy "likes_delete_own" on public.post_likes
for delete to authenticated using (user_id = auth.uid());

-- Jobs and applications.
drop policy if exists "jobs_read_open_or_owner" on public.jobs;
create policy "jobs_read_open_or_owner" on public.jobs
for select to authenticated using (status = 'open' or owner_id = auth.uid());
drop policy if exists "jobs_insert_own" on public.jobs;
create policy "jobs_insert_own" on public.jobs
for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "jobs_update_own" on public.jobs;
create policy "jobs_update_own" on public.jobs
for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "jobs_delete_own" on public.jobs;
create policy "jobs_delete_own" on public.jobs
for delete to authenticated using (owner_id = auth.uid());
drop policy if exists "applications_read_applicant_or_job_owner" on public.job_applications;
create policy "applications_read_applicant_or_job_owner" on public.job_applications
for select to authenticated using (
  applicant_id = auth.uid() or exists (
    select 1 from public.jobs j where j.id = job_applications.job_id and j.owner_id = auth.uid()
  )
);
drop policy if exists "applications_insert_own" on public.job_applications;
create policy "applications_insert_own" on public.job_applications
for insert to authenticated with check (applicant_id = auth.uid());
drop policy if exists "applications_update_job_owner" on public.job_applications;
create policy "applications_update_job_owner" on public.job_applications
for update to authenticated using (exists (
  select 1 from public.jobs j where j.id = job_applications.job_id and j.owner_id = auth.uid()
)) with check (exists (
  select 1 from public.jobs j where j.id = job_applications.job_id and j.owner_id = auth.uid()
));
drop policy if exists "applications_delete_own" on public.job_applications;
create policy "applications_delete_own" on public.job_applications
for delete to authenticated using (applicant_id = auth.uid());

-- Connections: only participants can view; requester creates; receiver can respond.
drop policy if exists "connections_participants_read" on public.connections;
create policy "connections_participants_read" on public.connections
for select to authenticated using (requester_id = auth.uid() or receiver_id = auth.uid());
drop policy if exists "connections_requester_insert" on public.connections;
create policy "connections_requester_insert" on public.connections
for insert to authenticated with check (requester_id = auth.uid());
drop policy if exists "connections_participants_update" on public.connections;
create policy "connections_participants_update" on public.connections
for update to authenticated using (requester_id = auth.uid() or receiver_id = auth.uid())
with check (requester_id = auth.uid() or receiver_id = auth.uid());
drop policy if exists "connections_participants_delete" on public.connections;
create policy "connections_participants_delete" on public.connections
for delete to authenticated using (requester_id = auth.uid() or receiver_id = auth.uid());

create or replace function public.prevent_connection_participant_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.requester_id <> old.requester_id or new.receiver_id <> old.receiver_id then
    raise exception 'Connection participants cannot be changed';
  end if;
  return new;
end;
$$;
drop trigger if exists prevent_connection_participant_change on public.connections;
create trigger prevent_connection_participant_change
before update on public.connections
for each row execute procedure public.prevent_connection_participant_change();

-- Conversations and messages: only members can read/send.
drop policy if exists "conversations_member_read" on public.conversations;
create policy "conversations_member_read" on public.conversations
for select to authenticated using (
  created_by = auth.uid() or exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = conversations.id and cm.user_id = auth.uid()
  )
);
drop policy if exists "conversations_creator_insert" on public.conversations;
create policy "conversations_creator_insert" on public.conversations
for insert to authenticated with check (created_by = auth.uid());
drop policy if exists "conversation_members_read_self" on public.conversation_members;
create policy "conversation_members_read_self" on public.conversation_members
for select to authenticated using (user_id = auth.uid());
drop policy if exists "conversation_members_insert_self" on public.conversation_members;
create policy "conversation_members_insert_self" on public.conversation_members
for insert to authenticated with check (exists (
  select 1 from public.conversations c
  where c.id = conversation_id and c.created_by = auth.uid()
));
drop policy if exists "messages_member_read" on public.messages;
create policy "messages_member_read" on public.messages
for select to authenticated using (exists (
  select 1 from public.conversation_members cm
  where cm.conversation_id = messages.conversation_id and cm.user_id = auth.uid()
));
drop policy if exists "messages_member_send" on public.messages;
create policy "messages_member_send" on public.messages
for insert to authenticated with check (
  sender_id = auth.uid() and exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = messages.conversation_id and cm.user_id = auth.uid()
  )
);

-- Notifications: private to recipient.
drop policy if exists "notifications_read_own" on public.notifications;
create policy "notifications_read_own" on public.notifications
for select to authenticated using (user_id = auth.uid());
drop policy if exists "notifications_update_own" on public.notifications;
create policy "notifications_update_own" on public.notifications
for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Explicit table grants; RLS still controls which rows are visible or writable.
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.posts to authenticated;
grant select, insert, delete on public.post_comments to authenticated;
grant select, insert, delete on public.post_likes to authenticated;
grant select, insert, update, delete on public.jobs to authenticated;
grant select, insert, update, delete on public.job_applications to authenticated;
grant select, insert, update, delete on public.connections to authenticated;
grant select, insert on public.conversations to authenticated;
grant select, insert on public.conversation_members to authenticated;
grant select, insert on public.messages to authenticated;
grant select, update on public.notifications to authenticated;


-- Storage buckets for profile photos, post media, and private documents.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 5242880, array['image/jpeg','image/png','image/webp']),
  ('post-media', 'post-media', true, 20971520, array['image/jpeg','image/png','image/webp','video/mp4']),
  ('private-documents', 'private-documents', false, 10485760, array['application/pdf'])
on conflict (id) do nothing;

drop policy if exists "avatar_upload_own_folder" on storage.objects;
create policy "avatar_upload_own_folder" on storage.objects
for insert to authenticated with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "avatar_update_own_folder" on storage.objects;
create policy "avatar_update_own_folder" on storage.objects
for update to authenticated using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "avatar_delete_own_folder" on storage.objects;
create policy "avatar_delete_own_folder" on storage.objects
for delete to authenticated using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "post_media_upload_own_folder" on storage.objects;
create policy "post_media_upload_own_folder" on storage.objects
for insert to authenticated with check (bucket_id = 'post-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "post_media_update_own_folder" on storage.objects;
create policy "post_media_update_own_folder" on storage.objects
for update to authenticated using (bucket_id = 'post-media' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'post-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "post_media_delete_own_folder" on storage.objects;
create policy "post_media_delete_own_folder" on storage.objects
for delete to authenticated using (bucket_id = 'post-media' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "private_documents_read_own_folder" on storage.objects;
create policy "private_documents_read_own_folder" on storage.objects
for select to authenticated using (bucket_id = 'private-documents' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "private_documents_upload_own_folder" on storage.objects;
create policy "private_documents_upload_own_folder" on storage.objects
for insert to authenticated with check (bucket_id = 'private-documents' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "private_documents_delete_own_folder" on storage.objects;
create policy "private_documents_delete_own_folder" on storage.objects
for delete to authenticated using (bucket_id = 'private-documents' and (storage.foldername(name))[1] = auth.uid()::text);
