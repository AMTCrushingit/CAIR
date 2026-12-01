-- CAIR Phase 1 — fresh Supabase/PostgreSQL foundation
create extension if not exists pgcrypto;

create type public.lead_status as enum ('new','qualified','contacted','meeting','opportunity','disqualified');
create type public.opportunity_status as enum ('open','won','lost');
create type public.task_status as enum ('open','in_progress','completed','cancelled');
create type public.activity_type as enum ('call','email','message','note','status_change','other');
create type public.setting_scope as enum ('application','organization');

create table public.roles (
  id smallint generated always as identity primary key,
  code text not null unique check (code in ('sales_agent','manager','admin','super_admin')),
  name text not null unique,
  rank smallint not null unique check (rank between 10 and 40)
);
insert into public.roles (code,name,rank) values
 ('sales_agent','Sales Agent',10),('manager','Manager',20),('admin','Admin',30),('super_admin','Super Admin',40);

create table public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  manager_user_id uuid,
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role_id smallint not null references public.roles(id),
  team_id uuid references public.teams(id) on delete set null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.teams add constraint teams_manager_fk foreign key (manager_user_id) references public.profiles(id) on delete set null;

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  website text,
  phone text,
  owner_user_id uuid not null references public.profiles(id),
  team_id uuid references public.teams(id),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.lead_sources (
  id uuid primary key default gen_random_uuid(), name text not null unique, is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.pipeline_stages (
  id uuid primary key default gen_random_uuid(), name text not null unique, position smallint not null unique,
  probability smallint not null default 0 check (probability between 0 and 100), is_closed boolean not null default false,
  is_won boolean not null default false check (not is_won or is_closed), created_at timestamptz not null default now()
);
create table public.products_services (
  id uuid primary key default gen_random_uuid(), name text not null unique, description text,
  unit_price numeric(14,2) check (unit_price is null or unit_price >= 0), is_active boolean not null default true,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.contacts (
  id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete set null,
  first_name text not null, last_name text not null, email text, phone text, job_title text,
  owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.leads (
  id uuid primary key default gen_random_uuid(), contact_id uuid references public.contacts(id) on delete set null,
  organization_id uuid references public.organizations(id) on delete set null, source_id uuid references public.lead_sources(id) on delete set null,
  title text not null, status public.lead_status not null default 'new', owner_user_id uuid not null references public.profiles(id),
  team_id uuid references public.teams(id), qualified_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.opportunities (
  id uuid primary key default gen_random_uuid(), lead_id uuid references public.leads(id) on delete set null,
  contact_id uuid references public.contacts(id) on delete set null, organization_id uuid references public.organizations(id) on delete set null,
  stage_id uuid not null references public.pipeline_stages(id), name text not null,
  amount numeric(14,2) not null default 0 check (amount >= 0), currency char(3) not null default 'USD',
  status public.opportunity_status not null default 'open', expected_close_date date,
  owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id),
  closed_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.clients (
  id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete set null,
  primary_contact_id uuid references public.contacts(id) on delete set null, source_opportunity_id uuid unique references public.opportunities(id) on delete set null,
  name text not null, owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id),
  active boolean not null default true, client_since date not null default current_date,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.activities (
  id uuid primary key default gen_random_uuid(), activity_type public.activity_type not null, subject text not null, details text,
  lead_id uuid references public.leads(id) on delete cascade, contact_id uuid references public.contacts(id) on delete cascade,
  opportunity_id uuid references public.opportunities(id) on delete cascade, client_id uuid references public.clients(id) on delete cascade,
  owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id), occurred_at timestamptz not null default now(),
  created_at timestamptz not null default now(), check (num_nonnulls(lead_id,contact_id,opportunity_id,client_id) >= 1)
);
create table public.tasks (
  id uuid primary key default gen_random_uuid(), title text not null, description text, status public.task_status not null default 'open', due_at timestamptz,
  assigned_to uuid not null references public.profiles(id), created_by uuid not null references public.profiles(id), team_id uuid references public.teams(id),
  lead_id uuid references public.leads(id) on delete cascade, opportunity_id uuid references public.opportunities(id) on delete cascade,
  client_id uuid references public.clients(id) on delete cascade, completed_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.meetings (
  id uuid primary key default gen_random_uuid(), title text not null, starts_at timestamptz not null, ends_at timestamptz not null,
  location text, outcome text, owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id),
  lead_id uuid references public.leads(id) on delete cascade, opportunity_id uuid references public.opportunities(id) on delete cascade,
  client_id uuid references public.clients(id) on delete cascade, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check (ends_at > starts_at)
);
create table public.revenue (
  id uuid primary key default gen_random_uuid(), client_id uuid not null references public.clients(id), opportunity_id uuid references public.opportunities(id) on delete set null,
  product_service_id uuid references public.products_services(id) on delete set null, amount numeric(14,2) not null check (amount >= 0),
  currency char(3) not null default 'USD', recognized_on date not null, owner_user_id uuid not null references public.profiles(id),
  team_id uuid references public.teams(id), created_at timestamptz not null default now()
);
create table public.notes (
  id uuid primary key default gen_random_uuid(), body text not null, is_private boolean not null default true,
  lead_id uuid references public.leads(id) on delete cascade, contact_id uuid references public.contacts(id) on delete cascade,
  opportunity_id uuid references public.opportunities(id) on delete cascade, client_id uuid references public.clients(id) on delete cascade,
  owner_user_id uuid not null references public.profiles(id), team_id uuid references public.teams(id), created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check (num_nonnulls(lead_id,contact_id,opportunity_id,client_id) = 1)
);
create table public.tags (id uuid primary key default gen_random_uuid(), name text not null unique, color text check (color is null or color ~ '^#[0-9A-Fa-f]{6}$'));
create table public.lead_tags (lead_id uuid references public.leads(id) on delete cascade, tag_id uuid references public.tags(id) on delete cascade, primary key (lead_id,tag_id));
create table public.contact_tags (contact_id uuid references public.contacts(id) on delete cascade, tag_id uuid references public.tags(id) on delete cascade, primary key (contact_id,tag_id));
create table public.opportunity_tags (opportunity_id uuid references public.opportunities(id) on delete cascade, tag_id uuid references public.tags(id) on delete cascade, primary key (opportunity_id,tag_id));
create table public.client_tags (client_id uuid references public.clients(id) on delete cascade, tag_id uuid references public.tags(id) on delete cascade, primary key (client_id,tag_id));
create table public.settings (
  id uuid primary key default gen_random_uuid(), scope public.setting_scope not null default 'organization', key text not null, value jsonb not null default '{}'::jsonb,
  updated_by uuid references public.profiles(id) on delete set null, updated_at timestamptz not null default now(), unique(scope,key)
);
create table public.audit_events (
  id bigint generated always as identity primary key, actor_user_id uuid references public.profiles(id) on delete set null,
  action text not null, entity_type text not null, entity_id uuid, metadata jsonb not null default '{}'::jsonb, occurred_at timestamptz not null default now()
);

create index on public.profiles(team_id); create index on public.leads(owner_user_id); create index on public.leads(team_id);
create index on public.contacts(owner_user_id); create index on public.opportunities(owner_user_id); create index on public.clients(owner_user_id);
create index on public.activities(owner_user_id); create index on public.tasks(assigned_to); create index on public.meetings(owner_user_id);
create index on public.revenue(owner_user_id); create index on public.audit_events(actor_user_id,occurred_at desc);

create or replace function public.current_role_code() returns text language sql stable security definer set search_path=public as $$
 select r.code from public.profiles p join public.roles r on r.id=p.role_id where p.id=auth.uid() and p.is_active
$$;
create or replace function public.current_team_id() returns uuid language sql stable security definer set search_path=public as $$
 select team_id from public.profiles where id=auth.uid() and is_active
$$;
create or replace function public.can_access_record(record_owner uuid, record_team uuid) returns boolean language sql stable security definer set search_path=public as $$
 select case public.current_role_code()
   when 'super_admin' then true when 'admin' then true
   when 'manager' then record_team is not null and record_team=public.current_team_id()
   when 'sales_agent' then record_owner=auth.uid() else false end
$$;
create or replace function public.can_manage_record(record_owner uuid, record_team uuid) returns boolean language sql stable security definer set search_path=public as $$
 select public.can_access_record(record_owner,record_team)
$$;
revoke all on function public.current_role_code() from public; revoke all on function public.current_team_id() from public;
revoke all on function public.can_access_record(uuid,uuid) from public; revoke all on function public.can_manage_record(uuid,uuid) from public;
grant execute on function public.current_role_code(), public.current_team_id(), public.can_access_record(uuid,uuid), public.can_manage_record(uuid,uuid) to authenticated;

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare requested_role text; selected_role_id smallint;
begin
 requested_role := coalesce(new.raw_app_meta_data->>'role','sales_agent');
 if requested_role not in ('sales_agent','manager','admin','super_admin') then requested_role := 'sales_agent'; end if;
 select id into selected_role_id from public.roles where code=requested_role;
 insert into public.profiles(id,full_name,role_id) values(new.id,coalesce(nullif(new.raw_user_meta_data->>'full_name',''),split_part(new.email,'@',1)),selected_role_id);
 return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create or replace function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end $$;
do $$ declare t text; begin foreach t in array array['profiles','organizations','contacts','leads','opportunities','clients','products_services','tasks','meetings','notes'] loop execute format('create trigger set_updated_at before update on public.%I for each row execute function public.set_updated_at()',t); end loop; end $$;

-- Keep owner/team assignments internally consistent so a manager cannot relabel another team's owner as their own team.
create or replace function public.validate_owner_team() returns trigger language plpgsql set search_path=public as $$
declare actual_team uuid; owner_id uuid;
begin
 owner_id := case when tg_table_name='tasks' then new.assigned_to else new.owner_user_id end;
 select team_id into actual_team from public.profiles where id=owner_id and is_active;
 if owner_id is null or not found then raise exception 'Record owner must be an active profile'; end if;
 if new.team_id is distinct from actual_team then raise exception 'Record team must match owner team'; end if;
 return new;
end $$;
do $$ declare t text; begin foreach t in array array['organizations','contacts','leads','opportunities','clients','activities','tasks','meetings','revenue','notes'] loop execute format('create trigger validate_owner_team before insert or update on public.%I for each row execute function public.validate_owner_team()',t); end loop; end $$;

-- RLS: deny by default, then grant explicit role-aware policies.
do $$ declare t text; begin foreach t in array array['roles','teams','profiles','organizations','lead_sources','pipeline_stages','products_services','contacts','leads','opportunities','clients','activities','tasks','meetings','revenue','notes','tags','lead_tags','contact_tags','opportunity_tags','client_tags','settings','audit_events'] loop execute format('alter table public.%I enable row level security',t); end loop; end $$;

create policy roles_read on public.roles for select to authenticated using (true);
create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.current_role_code() in ('admin','super_admin') or (public.current_role_code()='manager' and team_id=public.current_team_id()));
create policy profiles_super_write on public.profiles for all to authenticated using (public.current_role_code()='super_admin') with check (public.current_role_code()='super_admin');
create policy teams_read on public.teams for select to authenticated using (public.current_role_code() in ('admin','super_admin') or id=public.current_team_id());
create policy teams_super_write on public.teams for all to authenticated using (public.current_role_code()='super_admin') with check (public.current_role_code()='super_admin');

-- Commercial owner/team tables.
do $$ declare t text; begin foreach t in array array['organizations','contacts','leads','opportunities','clients','activities','meetings','revenue','notes'] loop
 execute format('create policy %I on public.%I for select to authenticated using (public.can_access_record(owner_user_id,team_id))',t||'_read',t);
 execute format('create policy %I on public.%I for insert to authenticated with check (public.can_manage_record(owner_user_id,team_id))',t||'_insert',t);
 execute format('create policy %I on public.%I for update to authenticated using (public.can_manage_record(owner_user_id,team_id)) with check (public.can_manage_record(owner_user_id,team_id))',t||'_update',t);
 execute format('create policy %I on public.%I for delete to authenticated using (public.can_manage_record(owner_user_id,team_id))',t||'_delete',t);
 end loop; end $$;
create policy tasks_read on public.tasks for select to authenticated using (public.can_access_record(assigned_to,team_id) or created_by=auth.uid());
create policy tasks_insert on public.tasks for insert to authenticated with check (public.can_manage_record(assigned_to,team_id) and created_by=auth.uid());
create policy tasks_update on public.tasks for update to authenticated using (public.can_manage_record(assigned_to,team_id) or created_by=auth.uid()) with check (public.can_manage_record(assigned_to,team_id));
create policy tasks_delete on public.tasks for delete to authenticated using (public.can_manage_record(assigned_to,team_id) or created_by=auth.uid());

-- Shared reference/configuration data.
do $$ declare t text; begin foreach t in array array['lead_sources','pipeline_stages','products_services','tags'] loop
 execute format('create policy %I on public.%I for select to authenticated using (true)',t||'_read',t);
 execute format('create policy %I on public.%I for all to authenticated using (public.current_role_code() in (''admin'',''super_admin'')) with check (public.current_role_code() in (''admin'',''super_admin''))',t||'_admin_write',t);
 end loop; end $$;
create policy settings_read on public.settings for select to authenticated using (public.current_role_code() in ('admin','super_admin'));
create policy settings_write on public.settings for all to authenticated using (public.current_role_code() in ('admin','super_admin')) with check (public.current_role_code() in ('admin','super_admin'));
create policy audit_read on public.audit_events for select to authenticated using (public.current_role_code()='super_admin' or (public.current_role_code()='admin' and entity_type <> 'security'));
create policy audit_insert on public.audit_events for insert to authenticated with check (actor_user_id=auth.uid());

-- Tag junction visibility follows the related commercial record; writes require access.
create policy lead_tags_access on public.lead_tags for all to authenticated using (exists(select 1 from public.leads x where x.id=lead_id and public.can_access_record(x.owner_user_id,x.team_id))) with check (exists(select 1 from public.leads x where x.id=lead_id and public.can_manage_record(x.owner_user_id,x.team_id)));
create policy contact_tags_access on public.contact_tags for all to authenticated using (exists(select 1 from public.contacts x where x.id=contact_id and public.can_access_record(x.owner_user_id,x.team_id))) with check (exists(select 1 from public.contacts x where x.id=contact_id and public.can_manage_record(x.owner_user_id,x.team_id)));
create policy opportunity_tags_access on public.opportunity_tags for all to authenticated using (exists(select 1 from public.opportunities x where x.id=opportunity_id and public.can_access_record(x.owner_user_id,x.team_id))) with check (exists(select 1 from public.opportunities x where x.id=opportunity_id and public.can_manage_record(x.owner_user_id,x.team_id)));
create policy client_tags_access on public.client_tags for all to authenticated using (exists(select 1 from public.clients x where x.id=client_id and public.can_access_record(x.owner_user_id,x.team_id))) with check (exists(select 1 from public.clients x where x.id=client_id and public.can_manage_record(x.owner_user_id,x.team_id)));

grant usage on schema public to authenticated;
grant select,insert,update,delete on all tables in schema public to authenticated;
grant usage,select on all sequences in schema public to authenticated;

insert into public.pipeline_stages(name,position,probability,is_closed,is_won) values
 ('Qualified',10,20,false,false),('Contacted',20,30,false,false),('Meeting',30,45,false,false),('Opportunity',40,60,false,false),('Proposal',50,75,false,false),('Won',60,100,true,true),('Lost',70,0,true,false);
insert into public.lead_sources(name) values ('Referral'),('Website'),('Outbound'),('Event'),('Other');
insert into public.settings(scope,key,value) values ('application','brand','{"product":"CAIR","company":"Hewli Systems"}'::jsonb);
