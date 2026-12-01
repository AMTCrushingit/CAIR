-- CAIR Phase 4 — minimum loss reason support
alter table public.opportunities
  add column if not exists loss_reason text;
