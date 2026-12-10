-- Run in Supabase SQL editor; assign founder separately using verified auth user UUID.
create table if not exists public.modaliq_founders (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.modaliq_founders enable row level security;
revoke all on public.modaliq_founders from public, anon, authenticated;
create or replace function public.modaliq_founder_stats() returns jsonb language plpgsql security definer set search_path = '' as $$
begin
 if not exists(select 1 from public.modaliq_founders where user_id=auth.uid()) then raise exception 'Founder access required' using errcode='42501'; end if;
 return jsonb_build_object('accounts',(select count(*) from auth.users),'backups',(select count(*) from public.study_progress),'premium',(select count(*) from public.memberships where tier='premium'));
end $$;
revoke all on function public.modaliq_founder_stats() from public, anon;
grant execute on function public.modaliq_founder_stats() to authenticated;
-- Atomic compare-and-swap: never overwrite a newer cloud snapshot.
create or replace function public.modaliq_sync(p_snapshot jsonb,p_expected timestamptz) returns timestamptz language plpgsql security invoker set search_path='' as $$
declare stamp timestamptz;
begin
 if auth.uid() is null then raise exception 'Sign in required'; end if;
 if jsonb_typeof(p_snapshot) <> 'object' or octet_length(p_snapshot::text)>2000000 then raise exception 'Invalid snapshot'; end if;
 if p_expected is null then
 insert into public.study_progress(user_id,snapshot,updated_at) values(auth.uid(),p_snapshot,clock_timestamp()) on conflict(user_id) do nothing returning updated_at into stamp;
 else
 update public.study_progress set snapshot=p_snapshot,updated_at=clock_timestamp() where user_id=auth.uid() and updated_at=p_expected returning updated_at into stamp;
 end if;
 if stamp is null then raise exception 'Cloud changed; review backup before continuing'; end if;
 return stamp;
end $$;
revoke all on function public.modaliq_sync(jsonb,timestamptz) from public, anon;
grant execute on function public.modaliq_sync(jsonb,timestamptz) to authenticated;