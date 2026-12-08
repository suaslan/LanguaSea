# Legacy PostgreSQL migration plan

This plan targets the existing legacy schema. It does not authorize or perform a
live database operation. The JSON manifest is the machine-readable allowlist:
`migration-manifest.json`.

## Inventory

| File | Tables / columns / constraints / indexes | Data effects and dependencies |
|---|---|---|
| `20261207_add_onboarding_profile_fields.sql` | Adds `user_profiles.self_assessed_level` and `onboarding_completed` if absent; conditionally adds the CEFR check constraint. No index or table creation. | No explicit backfill. Requires `user_profiles`; applying the non-null `false` default affects how existing rows read the new completion flag. |
| `20261207_add_writing_module.sql` | `CREATE TABLE IF NOT EXISTS` for `writing_tasks`, `writing_submissions`, `writing_feedback`; creates task level and unique level/title indexes, submission user/updated and task indexes; enables RLS on the three tables. | Inserts 18 tasks using modern columns and a 420-word C2 maximum. Assumes the modern schema and its unique level/title index. Not compatible with the legacy Writing tables. |
| `20261207_backfill_completed_onboarding.sql` | No schema change. | Updates existing `user_profiles` rows where goals and daily minutes are present. Separate data-change approval is required; do not include in an automatic deployment sequence. |
| `20261208_add_ai_privacy_preference.sql` | Adds nullable `user_profiles.allow_ai_writing_evaluation` if absent; no default, table, index, or constraint. | No row update or implicit consent. Requires `user_profiles`. API remains disabled until migration verification and explicit feature-flag activation. |
| `20261208_add_free_writing_tasks.sql` | Adds `writing_tasks.is_free_write` if absent. | Inserts six modern-shape tasks; C2 is capped at 420. `ON CONFLICT (level, title)` requires the unique index from the incompatible Writing migration. Not safe for the legacy table or the 400-word product limit. |
| `20261208_add_vocabulary_module.sql` | Creates `user_vocabulary_due_idx` on `(user_id, next_review_at)` and `vocabulary_reviews_user_idx` on `(user_id, reviewed_at)` if absent; enables RLS on both existing tables. | No seed or row update. Requires both legacy tables and columns. Review existing RLS policies and the backend DB role before applying. |
| `20261208_add_writing_legacy_compatibility.sql` | Adds `writing_tasks.is_free_write`; creates `writing_submissions_v2` and a separate `writing_feedback` referencing the v2 table; adds v2 user/updated and task indexes; enables RLS on both v2 tables. | Seeds six free-writing tasks with a 400-word C2 cap using an existence check. Requires legacy `writing_tasks` columns, `auth.users`, and the existing user identity relationship. Does not backfill or rewrite legacy submissions. |
| `20261208_add_writing_score_dimensions.sql` | Adds nullable score columns and range checks to `writing_feedback` if the columns are absent. | No seed. Depends on a compatible `writing_feedback` table; redundant when the legacy-compatibility migration created the complete v2 feedback table. |

`CREATE TABLE IF NOT EXISTS` and `ADD COLUMN IF NOT EXISTS` do not validate that
an already-existing object has the expected definition. Metadata preflight is
required even for repeatable scripts.

## Conflicts and dependencies

- **Legacy versus v2 Writing:** `20261207_add_writing_module.sql` expects
  `description`, `minimum_words`, `maximum_words`, and modern submission fields.
  The live tables use legacy task fields and `writing_submissions.body`.
  Applying the old migration to those tables will not adapt them; later indexes
  or inserts can fail. The compatibility migration preserves legacy submissions
  and writes new submissions separately.
- **Feedback dimensions:** the compatibility migration creates all score
  dimensions on its new `writing_feedback` table with 0–100 constraints. The
  score-dimensions migration is redundant and may act on a different,
  legacy-linked feedback table if the old Writing migration ran first.
- **Free-writing limit:** `20261208_add_free_writing_tasks.sql` seeds 420-word
  C2 tasks and depends on a unique index created by the excluded Writing
  migration. The compatibility migration seeds 400-word tasks and is the only
  free-writing task migration in the safe sequence.
- **Vocabulary:** the vocabulary migration adds indexes over existing legacy
  tables; it neither creates a second word pool nor translates old SRS states.
  Enabling RLS is a security-policy change and must be checked against existing
  policies and the API's database role.
- **AI consent:** the nullable consent column has no default, so old and new
  profiles are not opted in. API reads/writes of this column and AI evaluation
  are guarded by `AI_WRITING_CONSENT_ENABLED`, which defaults to false.
- **Onboarding backfill:** this is a row update, not schema preparation. Keep it
  out of the DDL rollout unless separately approved and validated.

## Proposed sequence for a live legacy database

1. Back up the database and record the current migration history.
2. Perform a metadata-only preflight for the prerequisite tables, columns,
   constraints, indexes, RLS state/policies, and `auth.users` relationship.
3. If onboarding fields are missing, apply
   `20261207_add_onboarding_profile_fields.sql`.
4. Apply `20261208_add_writing_legacy_compatibility.sql` after validating the
   legacy Writing columns and the `auth.users` foreign-key target.
5. Apply `20261208_add_vocabulary_module.sql` only after validating both legacy
   Vocabulary tables, index columns, RLS policies, and backend role behavior.
6. Apply `20261208_add_ai_privacy_preference.sql` while the API feature flag
   remains false.
7. Verify schema metadata and synthetic/production-safe health checks. Only
   after explicit rollout approval, set `AI_WRITING_CONSENT_ENABLED=true`.
   Existing NULL values continue to deny evaluation until each user opts in.

The onboarding backfill is a separate, optional data migration and is not part
of this order. The four files listed as excluded in the JSON manifest must not
be run as part of this legacy rollout. Do not execute the migration directory
as a batch.

## AI consent behavior

- The API exposes `PUT /profiles/me/ai-writing-consent`, scoped to the
  authenticated user. It rejects changes with 503 while the feature flag is
  false; when enabled it persists both opt-in and withdrawal.
- The Writing evaluation endpoint fails closed: it returns 503 while consent
  storage is disabled and 403 when the stored value is false or NULL. No AI
  provider call is made in either case.
- Flutter presents an explicit consent explanation before enabling the switch,
  allows withdrawal, and blocks Writing submission/evaluation while the server
  reports the feature unavailable or consent is not true. A separate
  per-submission disclosure remains.
- The deployed/live API does not support persistent consent until the nullable
  column is applied and the feature flag is explicitly enabled.

## Synthetic validation

The migration harness uses an ephemeral in-memory PostgreSQL-compatible
PGlite database with synthetic legacy tables and rows. It must not be pointed at
any network database. Backend API tests use fake databases for owner-scoped
consent and evaluation behavior; they do not replace production migration
approval or a staging rollout.

Run the schema harness from the repository root with
`npm --prefix backend/tests/postgres ci` followed by
`npm --prefix backend/tests/postgres test`. Run the API behavior checks with
`cd backend && python -m pytest -q -p no:cacheprovider`.

## Separate approvals required before production

1. **Schema deployment approval:** approve the exact safe-sequence files,
   backup, maintenance window, metadata preflight, and rollback/recovery plan.
   This approval is not requested or implied by this report.
2. **AI consent rollout approval:** after schema deployment and verification,
   separately approve setting `AI_WRITING_CONSENT_ENABLED=true` and exposing
   the persistent opt-in UI/API. Do not infer this approval from schema
   deployment approval.
3. **Onboarding data-backfill approval:** required only if the optional
   `20261207_backfill_completed_onboarding.sql` is later proposed. It is not
   included in the safe sequence.
