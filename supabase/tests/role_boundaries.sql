-- Run after the Phase 1 migration in a non-production Supabase project.
-- Creates fixtures, asserts RLS under four JWT identities, then rolls back.
begin;

create or replace function pg_temp.assert_true(ok boolean, message text) returns void language plpgsql as $$
begin if not coalesce(ok,false) then raise exception 'ASSERTION FAILED: %',message; end if; end $$;

-- Test identities are inserted directly only for isolated SQL verification.
insert into auth.users (id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at,instance_id)
values
 ('10000000-0000-0000-0000-000000000001','authenticated','authenticated','agent.a@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"sales_agent"}','{"full_name":"Agent A"}',now(),now(),'00000000-0000-0000-0000-000000000000'),
 ('10000000-0000-0000-0000-000000000002','authenticated','authenticated','agent.b@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"sales_agent"}','{"full_name":"Agent B"}',now(),now(),'00000000-0000-0000-0000-000000000000'),
 ('10000000-0000-0000-0000-000000000003','authenticated','authenticated','manager@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"manager"}','{"full_name":"Manager"}',now(),now(),'00000000-0000-0000-0000-000000000000'),
 ('10000000-0000-0000-0000-000000000004','authenticated','authenticated','admin@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"admin"}','{"full_name":"Admin"}',now(),now(),'00000000-0000-0000-0000-000000000000'),
 ('10000000-0000-0000-0000-000000000005','authenticated','authenticated','super@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"super_admin"}','{"full_name":"Super Admin"}',now(),now(),'00000000-0000-0000-0000-000000000000');
insert into public.teams(id,name,manager_user_id) values ('20000000-0000-0000-0000-000000000001','Test Team','10000000-0000-0000-0000-000000000003');
update public.profiles set team_id='20000000-0000-0000-0000-000000000001' where id in ('10000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000003');
insert into public.leads(id,title,owner_user_id,team_id) values
 ('30000000-0000-0000-0000-000000000001','Agent A private lead','10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001'),
 ('30000000-0000-0000-0000-000000000002','Agent B private lead','10000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000001');

set local role authenticated;
select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}',true);
select pg_temp.assert_true((select count(*)=1 from public.leads),'Sales Agent sees only own lead');
select pg_temp.assert_true(not exists(select 1 from public.leads where owner_user_id='10000000-0000-0000-0000-000000000002'),'Sales Agent cannot see peer lead');

select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000003","role":"authenticated"}',true);
select pg_temp.assert_true((select count(*)=2 from public.leads),'Manager sees team leads');
update public.leads set owner_user_id='10000000-0000-0000-0000-000000000001' where id='30000000-0000-0000-0000-000000000002';
select pg_temp.assert_true((select count(*)=2 from public.leads where owner_user_id='10000000-0000-0000-0000-000000000001'),'Manager can reassign within team');

select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000004","role":"authenticated"}',true);
select pg_temp.assert_true((select count(*)=2 from public.leads),'Admin sees all business leads');
select pg_temp.assert_true((select count(*)>=1 from public.settings),'Admin sees business settings');

select set_config('request.jwt.claims','{"sub":"10000000-0000-0000-0000-000000000005","role":"authenticated"}',true);
select pg_temp.assert_true((select count(*)=2 from public.leads),'Super Admin sees all leads');
select pg_temp.assert_true((select count(*)=5 from public.profiles),'Super Admin sees all fixture profiles');

reset role;
rollback;
select 'PASS — four-role RLS boundary assertions completed' as result;
