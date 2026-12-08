-- Use the existing vocabulary_items pool and legacy SRS tables; do not seed
-- or create a parallel vocabulary catalog.
create index if not exists user_vocabulary_due_idx
  on user_vocabulary (user_id, next_review_at);

create index if not exists vocabulary_reviews_user_idx
  on vocabulary_reviews (user_id, reviewed_at);

alter table user_vocabulary enable row level security;
alter table vocabulary_reviews enable row level security;
