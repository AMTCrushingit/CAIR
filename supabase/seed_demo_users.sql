-- Run only after creating the four users in Supabase Dashboard > Authentication > Users.
-- Replace each UUID with the real auth.users ID. The auth trigger creates each profile as Sales Agent;
-- this script assigns the intended roles and a shared demonstration team.

do $$
declare
  agent_id uuid := '00000000-0000-0000-0000-000000000001';
  manager_id uuid := '00000000-0000-0000-0000-000000000002';
  admin_id uuid := '00000000-0000-0000-0000-000000000003';
  super_id uuid := '00000000-0000-0000-0000-000000000004';
  demo_team uuid;
begin
  if agent_id::text like '00000000%' then raise exception 'Replace placeholder user UUIDs first'; end if;
  insert into public.teams(name,manager_user_id) values ('Commercial Team',manager_id) returning id into demo_team;
  update public.profiles set full_name='CAIR Sales Agent',role_id=(select id from public.roles where code='sales_agent'),team_id=demo_team where id=agent_id;
  update public.profiles set full_name='CAIR Manager',role_id=(select id from public.roles where code='manager'),team_id=demo_team where id=manager_id;
  update public.profiles set full_name='CAIR Admin',role_id=(select id from public.roles where code='admin') where id=admin_id;
  update public.profiles set full_name='CAIR Super Admin',role_id=(select id from public.roles where code='super_admin') where id=super_id;
end $$;
