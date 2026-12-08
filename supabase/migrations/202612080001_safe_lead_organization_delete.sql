alter table public.contacts drop constraint contacts_organization_id_fkey, add constraint contacts_organization_id_fkey foreign key (organization_id) references public.organizations(id) on delete restrict;
alter table public.leads drop constraint leads_organization_id_fkey, add constraint leads_organization_id_fkey foreign key (organization_id) references public.organizations(id) on delete restrict;
alter table public.opportunities drop constraint opportunities_organization_id_fkey, add constraint opportunities_organization_id_fkey foreign key (organization_id) references public.organizations(id) on delete restrict;
alter table public.clients drop constraint clients_organization_id_fkey, add constraint clients_organization_id_fkey foreign key (organization_id) references public.organizations(id) on delete restrict;

alter table public.opportunities drop constraint opportunities_lead_id_fkey, add constraint opportunities_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;
alter table public.activities drop constraint activities_lead_id_fkey, add constraint activities_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;
alter table public.tasks drop constraint tasks_lead_id_fkey, add constraint tasks_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;
alter table public.meetings drop constraint meetings_lead_id_fkey, add constraint meetings_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;
alter table public.notes drop constraint notes_lead_id_fkey, add constraint notes_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;
alter table public.lead_tags drop constraint lead_tags_lead_id_fkey, add constraint lead_tags_lead_id_fkey foreign key (lead_id) references public.leads(id) on delete restrict;

create function public.delete_lead_or_organization(p_type text, p_id uuid) returns boolean
language plpgsql security invoker set search_path = public as $$
declare deleted_id uuid;
begin
  if p_type = 'lead' then
    delete from public.leads where id = p_id returning id into deleted_id;
  elsif p_type = 'organization' then
    delete from public.organizations where id = p_id returning id into deleted_id;
  else
    raise exception 'Unsupported record type';
  end if;
  return deleted_id is not null;
end $$;
revoke all on function public.delete_lead_or_organization(text,uuid) from public;
grant execute on function public.delete_lead_or_organization(text,uuid) to authenticated;
