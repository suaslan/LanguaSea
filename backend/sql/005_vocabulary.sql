begin;

create table vocabulary_items (
  id bigint generated always as identity primary key,
  word text not null,
  meaning_tr text not null,
  part_of_speech text not null check (part_of_speech in (
    'noun', 'verb', 'adjective', 'adverb', 'phrase', 'preposition', 'conjunction'
  )),
  pronunciation text,
  example text not null,
  level text not null check (level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  context text not null default 'general'
    check (context in ('daily', 'business', 'academic', 'general')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (word, part_of_speech)
);

create table user_vocabulary (
  user_id uuid not null references auth.users (id) on delete cascade,
  item_id bigint not null references vocabulary_items (id) on delete cascade,
  status text not null default 'new'
    check (status in ('new', 'learning', 'strengthened', 'review_needed')),
  step smallint not null default 0 check (step >= 0),
  next_review_at timestamptz not null default now(),
  last_reviewed_at timestamptz,
  correct_count integer not null default 0 check (correct_count >= 0),
  wrong_count integer not null default 0 check (wrong_count >= 0),
  added_by_user boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (user_id, item_id)
);

create index user_vocabulary_due_idx on user_vocabulary (user_id, next_review_at);

create table vocabulary_reviews (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  item_id bigint not null references vocabulary_items (id) on delete cascade,
  result text not null check (result in ('easy', 'hard', 'forgot')),
  step_before smallint not null,
  step_after smallint not null,
  response_time_ms integer check (response_time_ms >= 0),
  reviewed_at timestamptz not null default now()
);

create index vocabulary_reviews_user_idx on vocabulary_reviews (user_id, reviewed_at);

alter table vocabulary_items enable row level security;
alter table user_vocabulary enable row level security;
alter table vocabulary_reviews enable row level security;

commit;
