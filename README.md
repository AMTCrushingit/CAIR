# CAIR — Phase 1 Foundation

Customer Acquisition, Intelligence & Relationships by Hewli Systems.

This is a **fresh build**. It does not copy, migrate, patch, refactor or depend on CAIR V1. Phase 1 intentionally stops at the technical and visual foundation.

## What is included
- Static HTML/CSS/JavaScript application shell
- Polished login, responsive sidebar, page placeholders and persistent light/dark themes
- Supabase email/password authentication integration
- PostgreSQL schema for the requested CAIR domains
- Four roles and database-level Row Level Security
- Transaction-safe four-role boundary test script
- GitHub-ready ignore/configuration files and static-host deployment compatibility

No SQLite, `better-sqlite3`, custom Node backend, multi-tenancy, billing, bulk messaging, or full functional CRM modules are included.

## Architecture
See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md). The browser uses only a Supabase project URL and anon key. Authorization is enforced in PostgreSQL with RLS.

## Configure Supabase
1. Create a hosted Supabase project.
2. Open **SQL Editor** and run the files in `supabase/migrations/` in filename order. Apply `202612080001_safe_lead_organization_delete.sql` before deploying the lead and organization delete actions.
3. In **Authentication > URL Configuration**, set the hosted site URL and permitted redirect URLs.
4. Keep public sign-up disabled. Create four test users in **Authentication > Users**.
5. Copy `supabase/seed_demo_users.sql`, replace its placeholder UUIDs with the new user IDs, and run it once.
6. Copy `js/config.example.js` over `js/config.js`; add the project URL and **anon** key.
7. Never use the service-role key in this repository or browser code.

## Verify role boundaries
Run `supabase/tests/role_boundaries.sql` in a non-production project's SQL Editor. It rolls back its fixture data. A genuine successful run ends with:

`PASS — four-role RLS boundary assertions completed`

This test has not been represented as passed until it is actually executed against your hosted project.

Run `supabase/tests/safe_deletion.sql` after all migrations to verify deletion permissions and protection of related records. Lead and organization deletion is blocked while any records reference them; no RLS policies are changed by the deletion migration.

## View without Node or local database software
The UI is a static site. From this directory, any basic static server works; no Node dependency is required. For example, if Python is available:

```bash
python3 -m http.server 8080
```

Open `http://localhost:8080`. Authentication requires Supabase configuration.

## Private GitHub repository
Create a new private repository, then from this directory:

```bash
git init
git add .
git commit -m "Create CAIR Phase 1 foundation"
git branch -M main
git remote add origin git@github.com:YOUR_ORG/cair.git
git push -u origin main
```

## Browser deployment
This folder can be deployed directly to Cloudflare Pages, Netlify, GitHub Pages (subject to your private-repository plan), or another static host. Publish the repository root. Configure `js/config.js` during deployment and add the resulting URL to Supabase Auth URL Configuration.

## Phase 1 boundary
Navigation entries are intentionally page shells. Leads, Contacts, Opportunities, Pipeline, Activities, Clients, Reports, Team and Settings are not implemented as functional modules in this phase.
