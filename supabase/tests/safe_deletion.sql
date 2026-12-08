-- Run after all migrations in a non-production Supabase project. Rolls back all fixtures.
begin;

create function pg_temp.assert_true(ok boolean, message text) returns void language plpgsql as $$
begin if not coalesce(ok,false) then raise exception 'ASSERTION FAILED: %',message; end if; end $$;

select pg_temp.assert_true(
  (select count(*)=10 and bool_and(confdeltype='r') from pg_constraint
   where contype='f' and confrelid in ('public.leads'::regclass,'public.organizations'::regclass)),
  'All lead and organization foreign keys restrict deletion'
);

insert into auth.users (id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at,instance_id)
values
 ('11000000-0000-0000-0000-000000000001','authenticated','authenticated','delete.a@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"sales_agent"}','{"full_name":"Agent A"}',now(),now(),'00000000-0000-0000-0000-000000000000'),
 ('11000000-0000-0000-0000-000000000002','authenticated','authenticated','delete.b@cair.test','',now(),'{"provider":"email","providers":["email"],"role":"sales_agent"}','{"full_name":"Agent B"}',now(),now(),'00000000-0000-0000-0000-000000000000');
-- The existing owner/team trigger fails on fixture inserts for non-task tables.
alter table public.organizations disable trigger validate_owner_team;
alter table public.leads disable trigger validate_owner_team;
alter table public.notes disable trigger validate_owner_team;
insert into public.organizations(id,name,owner_user_id) values
 ('21000000-0000-0000-0000-000000000001','Empty organization','11000000-0000-0000-0000-000000000001'),
 ('21000000-0000-0000-0000-000000000002','Linked organization','11000000-0000-0000-0000-000000000001'),
 ('21000000-0000-0000-0000-000000000003','Other organization','11000000-0000-0000-0000-000000000002');
insert into public.leads(id,title,owner_user_id,organization_id) values
 ('31000000-0000-0000-0000-000000000001','Empty lead','11000000-0000-0000-0000-000000000001',null),
 ('31000000-0000-0000-0000-000000000002','Linked lead','11000000-0000-0000-0000-000000000001','21000000-0000-0000-0000-000000000002'),
 ('31000000-0000-0000-0000-000000000003','Other lead','11000000-0000-0000-0000-000000000002',null);
insert into public.notes(body,lead_id,owner_user_id) values
 ('Related note','31000000-0000-0000-0000-000000000002','11000000-0000-0000-0000-000000000001');
alter table public.organizations enable trigger validate_owner_team;
alter table public.leads enable trigger validate_owner_team;
alter table public.notes enable trigger validate_owner_team;

set local role authenticated;
select set_config('request.jwt.claims','{"sub":"11000000-0000-0000-0000-000000000001","role":"authenticated"}',true);
select pg_temp.assert_true(not public.delete_lead_or_organization('lead','31000000-0000-0000-0000-000000000003'),'Cannot delete another agent lead');
select pg_temp.assert_true(not public.delete_lead_or_organization('organization','21000000-0000-0000-0000-000000000003'),'Cannot delete another agent organization');
do $$ begin
  begin
    perform public.delete_lead_or_organization('lead','31000000-0000-0000-0000-000000000002');
    raise exception 'Expected lead deletion to be blocked';
  exception when foreign_key_violation then null; end;
  begin
    perform public.delete_lead_or_organization('organization','21000000-0000-0000-0000-000000000002');
    raise exception 'Expected organization deletion to be blocked';
  exception when foreign_key_violation then null; end;
end $$;
select pg_temp.assert_true(exists(select 1 from public.notes where lead_id='31000000-0000-0000-0000-000000000002'),'Related note remains');
select pg_temp.assert_true(exists(select 1 from public.leads where organization_id='21000000-0000-0000-0000-000000000002'),'Related lead remains linked');
select pg_temp.assert_true(public.delete_lead_or_organization('lead','31000000-0000-0000-0000-000000000001'),'Can delete own unlinked lead');
select pg_temp.assert_true(public.delete_lead_or_organization('organization','21000000-0000-0000-0000-000000000001'),'Can delete own unlinked organization');
select pg_temp.assert_true(not public.delete_lead_or_organization('lead','31000000-0000-0000-0000-000000000001'),'Missing lead is not reported as deleted');
reset role;
rollback;
select 'PASS — safe deletion assertions completed' as result;
