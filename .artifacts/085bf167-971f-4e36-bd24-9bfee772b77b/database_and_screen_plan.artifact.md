# Hugas Turn - Database Tables & Screen Plan

This document outlines the complete Supabase PostgreSQL database schema (including RLS policies and database constraints/triggers to enforce fairness rules) and the screen plan for **Hugas Turn**.

---

## 1. Database Tables & Schema (Supabase / PostgreSQL)

To enforce fairness rules at the database level rather than just the client app, we use PostgreSQL tables with Row Level Security (RLS), check constraints, and trigger functions.

### A. `families`
Stores family groups identified by a unique family code.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `family_code` (Text, Unique, Not Null) - The code siblings use to join.
- `reminder_time` (Time, default `'20:00:00'`) - Daily reminder time if no wash is logged.
- `created_at` (Timestamptz, default `now()`)

### B. `siblings`
Stores family members (siblings), their age order, away status, and starting totals.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `family_id` (UUID, Foreign Key -> `families(id)` on delete cascade)
- `name` (Text, Not Null) - Editable name.
- `age_order` (Integer, Not Null) - Lower number means older (e.g., 1 = eldest, 2 = second eldest, etc.).
- `starting_total` (Integer, default 0) - Sibling's starting total from the old sheet.
- `is_away` (Boolean, default false) - Quick flag or derived from away periods.
- `user_auth_id` (UUID, Nullable) - Supabase Auth ID linked to this sibling's phone/account.
- `created_at` (Timestamptz, default `now()`)

### C. `away_periods`
Allows siblings to mark dates and times when they are away.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `sibling_id` (UUID, Foreign Key -> `siblings(id)` on delete cascade)
- `start_time` (Timestamptz, Not Null)
- `end_time` (Timestamptz, Not Null)
- `reason` (Text, Nullable)
- `created_at` (Timestamptz, default `now()`)

### D. `washes`
Records dishwashing turns, who washed, who covered (if applicable), and confirmation status.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `family_id` (UUID, Foreign Key -> `families(id)` on delete cascade)
- `washer_id` (UUID, Foreign Key -> `siblings(id)`) - The sibling who actually washed.
- `covered_for_id` (UUID, Nullable, Foreign Key -> `siblings(id)`) - If someone covered for another. (Fairness rule: the one who actually washed gets the point, recorded via `washer_id`).
- `logged_at` (Timestamptz, Not Null) - Exact time the wash was logged (offline-synced timestamp preserved).
- `status` (Text, Not Null, default `'pending'`) - `'pending'`, `'confirmed'`, `'rejected'`
- `confirmed_by_id` (UUID, Nullable, Foreign Key -> `siblings(id)`) - Eldest available sibling who confirmed.
- `confirmed_at` (Timestamptz, Nullable)
- `created_at` (Timestamptz, default `now()`)

### E. `swaps`
Manages wash turn swaps between siblings.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `family_id` (UUID, Foreign Key -> `families(id)` on delete cascade)
- `requester_id` (UUID, Foreign Key -> `siblings(id)`)
- `target_sibling_id` (UUID, Foreign Key -> `siblings(id)`)
- `status` (Text, Not Null, default `'pending'`) - `'pending'`, `'accepted'`, `'rejected'`
- `created_at` (Timestamptz, default `now()`)

### F. `history_logs` and `corrections`
Enforces that no past records can be silently edited. Every correction needs a second sibling's approval and is recorded in history.
- `id` (UUID, Primary Key, default `gen_random_uuid()`)
- `family_id` (UUID, Foreign Key -> `families(id)` on delete cascade)
- `wash_id` (UUID, Nullable, Foreign Key -> `washes(id)`)
- `action_type` (Text, Not Null) - e.g., `'CREATE_WASH'`, `'CONFIRM_WASH'`, `'EDIT_WASH'`, `'SWAP_ACCEPTED'`, `'AWAY_UPDATE'`
- `actor_id` (UUID, Foreign Key -> `siblings(id)`) - Who initiated.
- `approver_id` (UUID, Nullable, Foreign Key -> `siblings(id)`) - Second sibling required for corrections/edits.
- `details` (JSONB, Not Null) - Snapshot of old/new values or description.
- `created_at` (Timestamptz, default `now()`)

---

## 2. Fairness Rules Enforced in Database
1. **Confirmation Rule**: A wash must be confirmed by the eldest available sibling (lowest `age_order` among siblings where `is_away = false` and `id != washer_id`). Enforced via database triggers/functions before status changes to `'confirmed'`.
2. **Swap Acceptance**: Swaps require both siblings to accept (status transitions from `pending` -> `accepted` only when target sibling confirms).
3. **Covering Rule**: If sibling A covers for sibling B, `washer_id` is set to A so A receives the wash count credit.
4. **Correction Approval**: Past washes cannot be updated directly without an approved correction request involving an `approver_id` (second sibling), logging all details to `history_logs`.

---

## 3. Screen Plan

1. **Setup & Join Screen**
   - Enter family code (or create new family).
   - Enter sibling name, age order (eldest = 1), and starting total from old sheet.
2. **Today Screen**
   - Big prominent card showing **Who is Next** (computed based on fewest confirmed washes + tie-breaker: least recently washed).
   - "Done" button (triggers a wash log entry).
   - List of today's washes with timestamps and pending/confirmed status badges.
   - Banner for pending washes waiting for confirmation (visible to the designated eldest confirmer).
3. **Week Screen**
   - Monday to Sunday calendar/grid view showing who washed on each day and at what time.
   - Ability to set away dates and times.
4. **Scoreboard Screen**
   - Total washes per sibling (Weekly breakdown and All-time total including starting totals).
5. **History Screen**
   - Complete audit trail of who did what, when, and every change/correction made with approvers.
