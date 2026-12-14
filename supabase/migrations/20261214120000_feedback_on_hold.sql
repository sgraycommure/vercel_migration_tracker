begin;

create or replace function tooling_tracker_private.normalize_feedback_status()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.kind = 'feedback' then
    new.status := case lower(trim(coalesce(
      case when new.feedback_sheet_tab is not null then new.feedback_sheet_status end, new.status)))
      when 'on hold' then 'On Hold'
      when 'on-hold' then 'On Hold'
      when 'reviewed - not proceeding' then 'Reviewed - Not Proceeding'
      when 'reviewed – not proceeding' then 'Reviewed - Not Proceeding'
      when 'no change' then 'Reviewed - Not Proceeding'
      when 'no code changes' then 'Reviewed - Not Proceeding'
      when 'done' then 'Resolved'
      when 'resolved' then 'Resolved'
      when 'closed' then 'Resolved'
      when 'complete' then 'Resolved'
      when 'completed' then 'Resolved'
      else 'Pending'
    end;
  end if;
  return new;
end;
$$;

alter table public.vercel_migration_tracker drop constraint tracker_status;
alter table public.vercel_migration_tracker add constraint tracker_status check (
  (kind in ('tool','feature','metric') and status in ('Implemented','Needs verification','Data gap','Removed','Planned')) or
  (kind = 'feedback' and status in ('Pending','On Hold','Reviewed - Not Proceeding','Resolved')) or
  (kind = 'plan' and status in ('Backlog','Planned','In progress','Ready for testing','Shipped')) or
  (kind = 'test' and status in ('Started','Passed','Failed','Blocked')) or
  (kind = 'launch' and status in ('Open','Complete')) or
  (kind = 'qa' and status in ('Open','Passed','Failed','Blocked'))
);

commit;
