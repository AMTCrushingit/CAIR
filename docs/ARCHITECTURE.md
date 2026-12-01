# CAIR Phase 1 Architecture

## Scope
A fresh foundation for one organization. No code or database dependency from CAIR V1 is used.

## Runtime
- Static HTML, CSS and browser JavaScript
- Supabase JavaScript client loaded from the official CDN
- Supabase Auth for email/password sessions
- Hosted PostgreSQL for application data
- PostgreSQL Row Level Security as the authorization boundary
- Static hosting compatible with GitHub Pages, Cloudflare Pages, Netlify or Supabase-compatible hosting

## Security model
`auth.users` is extended by `public.profiles`. A profile references one of four seeded roles and optionally one team. Commercial records carry `owner_user_id` and `team_id`.

Access resolution is centralized in stable database helper functions:
- Sales Agent: owned records only
- Manager: records owned by users in the manager's team
- Admin: all business records and business settings
- Super Admin: unrestricted application access, including role/profile administration

The browser may hide navigation for usability, but it is never the authorization boundary.

## Data domains
Identity: roles, teams, profiles. Commercial: organizations, contacts, leads, opportunities, clients. Execution: activities, tasks, meetings, notes. Configuration: products/services, pipeline stages, lead sources, settings. Intelligence: revenue, tags and junction tables, audit events.

## Deployment configuration
Only the project URL and anon key belong in browser configuration. The service-role key must never be committed or exposed to the browser. Production deployments should inject or generate `js/config.js` at deployment time.
