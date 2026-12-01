from pathlib import Path
import re, sys
root=Path(__file__).parent
sql=(root/'supabase/migrations/202612010001_cair_phase1.sql').read_text()
app=(root/'js/app.js').read_text()
html=(root/'index.html').read_text()
css=(root/'assets/styles.css').read_text()
required_tables=['roles','teams','profiles','organizations','lead_sources','pipeline_stages','products_services','contacts','leads','opportunities','clients','activities','tasks','meetings','revenue','notes','tags','settings','audit_events']
missing=[t for t in required_tables if not re.search(rf'create table public\.{t}\s*\(',sql,re.I)]
checks={
 'required tables':not missing,
 'four seeded roles':all(x in sql for x in ["'sales_agent'","'manager'","'admin'","'super_admin'"]),
 'RLS enabled':all(f"alter table public.%I enable row level security" in sql for _ in [0]),
 'role access helper':'can_access_record' in sql and 'current_role_code' in sql,
 'auth trigger':'on_auth_user_created' in sql,
 'light theme':':root{' in css,
 'dark theme':'html[data-theme=dark]' in css,
 'responsive CSS':'@media(max-width:900px)' in css and '@media(max-width:580px)' in css,
 'all navigation':all(x in app for x in ['dashboard','leads','contacts','opportunities','pipeline','activities','clients','reports','team','settings']),
 'super admin gate':"'super_admin'" in app,
 'accessible live status':'aria-live="polite"' in html,
 'no service key':not any(re.search(p,(root/f).read_text(),re.I) for f in ['index.html','js/app.js','js/config.js'] for p in [r'service[_-]?role\s*[:=]\s*[A-Za-z0-9]']),
}
for name,ok in checks.items(): print(f"{'PASS' if ok else 'FAIL'}: {name}")
if missing: print('Missing:', ', '.join(missing))
sys.exit(0 if all(checks.values()) else 1)
