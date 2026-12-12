alter table questions
  add column if not exists purpose text not null default 'placement'
    check (purpose in ('placement', 'practice'));

create table if not exists practice_responses (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  question_id bigint not null references questions (id) on delete cascade,
  selected_option smallint check (selected_option between 0 and 3),
  is_correct boolean not null,
  response_time_ms integer check (response_time_ms >= 0),
  created_at timestamptz not null default now()
);

create index if not exists practice_responses_user_idx on practice_responses (user_id, created_at);

-- README 10.1: tablolarda RLS açık (backend kendi rolüyle bağlanır; Flutter doğrudan erişmez)
alter table practice_responses enable row level security;
