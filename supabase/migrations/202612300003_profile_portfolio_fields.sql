-- V34.1.3: Persist optional professional portfolio sections.
alter table public.profiles
  add column if not exists languages text not null default '',
  add column if not exists certificates jsonb not null default '[]'::jsonb,
  add column if not exists video_portfolio jsonb not null default '[]'::jsonb,
  add column if not exists research_interests jsonb not null default '[]'::jsonb,
  add column if not exists achievements jsonb not null default '[]'::jsonb;
