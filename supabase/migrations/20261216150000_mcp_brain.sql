-- LoftBrain's MCP connector reads PPC AI data through one function, with the shared sync key
-- (the same key as brain_mpl_sync and mpl_report_data_key). Read-only.

create or replace function public.mcp_client_resolve(p_name text)
returns jsonb language plpgsql stable security definer set search_path to 'public' as $$
declare
  n text := regexp_replace(lower(coalesce(p_name, '')), '[^a-z0-9]', '', 'g');
  ids uuid[]; names text[];
begin
  if n = '' then
    return jsonb_build_object('error', 'client is required', 'clients', (select jsonb_agg(name order by name) from clients));
  end if;
  n := regexp_replace(n, '^(ff|fandf)', 'fashionfriends');
  select array_agg(id order by name), array_agg(name order by name) into ids, names
    from clients where regexp_replace(lower(name), '[^a-z0-9]', '', 'g') = n;
  if ids is null then
    select array_agg(id order by name), array_agg(name order by name) into ids, names
      from clients where regexp_replace(lower(name), '[^a-z0-9]', '', 'g') like '%' || n || '%';
  end if;
  if ids is null then
    return jsonb_build_object('error', 'Unknown client: ' || p_name, 'clients', (select jsonb_agg(name order by name) from clients));
  end if;
  if array_length(ids, 1) > 1 then
    return jsonb_build_object('error', 'More than one client matches "' || p_name || '". Name the market.', 'clients', to_jsonb(names));
  end if;
  return jsonb_build_object('id', ids[1], 'name', names[1]);
end $$;
revoke all on function public.mcp_client_resolve(text) from public, anon, authenticated;

create or replace function public.mcp_brain(p_key text, p_tool text, p_args jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path to 'public' set statement_timeout to '60s' as $$
declare
  a jsonb := coalesce(p_args, '{}'::jsonb);
  c jsonb; cid uuid; cname text;
  m date; d date; ce date; cs date; pe date; ps date; n int;
  has_client boolean := nullif(trim(coalesce(a->>'client', '')), '') is not null;
begin
  if p_key is null or p_key is distinct from (select decrypted_secret from vault.decrypted_secrets where name = 'brain_sync_key') then
    raise exception 'invalid key';
  end if;
  -- The report functions below allow the service role or a signed-in agency user; the key check above stands in for that.
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);

  if has_client then
    c := mcp_client_resolve(a->>'client');
    if c ? 'error' then return c; end if;
    cid := (c->>'id')::uuid; cname := c->>'name';
  end if;
  if coalesce(a->>'month', '') ~ '^\d{4}-\d{2}' then m := (left(a->>'month', 7) || '-01')::date;
  else m := date_trunc('month', current_date)::date; end if;

  if p_tool = 'ppc_budget_pacing' then
    return jsonb_build_object(
      'month', to_char(m, 'YYYY-MM'),
      'note', 'spent and projected_total = Google Ads + Meta spend in the account currency. plan_total = Google + Meta lines of the media plan (EUR). Percentages are given only when the account currency is EUR.',
      'clients', (select coalesce(jsonb_agg(to_jsonb(r) order by r.client), '[]'::jsonb) from (
        select s.client_name as client, s.currency, s.data_date, s.days_left, round(s.total, 2) as spent, round(s.projected_total, 2) as projected_total,
               round(p.plan_total, 2) as plan_total,
               case when p.plan_total > 0 and upper(s.currency) = 'EUR' then round(100 * s.total / p.plan_total, 1) end as spent_pct_of_plan,
               case when p.plan_total > 0 and upper(s.currency) = 'EUR' then round(100 * s.projected_total / p.plan_total, 1) end as projected_pct_of_plan,
               round(s.google_regular, 2) as google_regular, round(s.google_app, 2) as google_app,
               round(s.meta_ecomm, 2) as meta_ecomm, round(s.meta_social, 2) as meta_social, round(s.meta_app, 2) as meta_app
        from monthly_spend_report(m) s
        left join (select client_id, sum(budget_total) plan_total from media_plan_lines where month = m and network in ('google', 'meta') group by 1) p using (client_id)
        where cid is null or s.client_id = cid) r),
      'campaigns', case when cid is null then null else (select coalesce(jsonb_agg(to_jsonb(b)), '[]'::jsonb) from (
        select network, campaign, campaign_type, monthly_budget, round(spent_mtd, 2) spent_mtd, round(projected_month, 2) projected_month,
               round(avg_daily_7d, 2) avg_daily_7d, round(roas_30d, 2) platform_roas_30d, round(lost_is_budget_7d, 1) lost_is_budget_7d, status
        from budget_plan(cid, m) order by spent_mtd desc nulls last limit 40) b) end);

  elsif p_tool = 'ppc_media_plan' then
    if cid is null then
      return jsonb_build_object('month', to_char(m, 'YYYY-MM'), 'note', 'Plan totals per client (EUR). Pass client for the lines.',
        'clients', (select coalesce(jsonb_agg(to_jsonb(r) order by r.client), '[]'::jsonb) from (
          select cl.name as client, round(sum(l.budget_total), 2) as plan_total
          from media_plan_lines l join clients cl on cl.id = l.client_id where l.month = m group by cl.name) r),
        'by_network', (select coalesce(jsonb_agg(to_jsonb(r) order by r.client, r.network), '[]'::jsonb) from (
          select cl.name as client, l.network, round(sum(l.budget_total), 2) as plan
          from media_plan_lines l join clients cl on cl.id = l.client_id where l.month = m group by 1, 2) r));
    end if;
    return jsonb_build_object('client', cname, 'month', to_char(m, 'YYYY-MM'), 'currency', 'EUR',
      'plan_total', (select round(sum(budget_total), 2) from media_plan_lines where client_id = cid and month = m),
      'by_network', (select jsonb_object_agg(network, t) from (select network, round(sum(budget_total), 2) t from media_plan_lines where client_id = cid and month = m group by 1) x),
      'lines', (select coalesce(jsonb_agg(to_jsonb(l)), '[]'::jsonb) from (
        select network, flight_type, ad_set_type, campaign_label, start_date, end_date, budget_regular, budget_flash, budget_total
        from media_plan_lines where client_id = cid and month = m order by network, start_date, campaign_label limit 300) l));

  elsif p_tool = 'ppc_morning_review' then
    d := case when coalesce(a->>'date', '') ~ '^\d{4}-\d{2}-\d{2}$' then (a->>'date')::date
              else (select max(run_date) from review_runs where cid is null or client_id = cid) end;
    return jsonb_build_object('run_date', d, 'client', cname,
      'note', 'Findings of the automatic morning review. status novo = not decided yet. impact_eur is an estimate.',
      'runs', (select coalesce(jsonb_agg(to_jsonb(r) order by r.client), '[]'::jsonb) from (
        select cl.name as client, rr.status, rr.data_date, rr.findings, rr.error,
               (select count(*) from review_findings f where f.run_id = rr.id and f.status = 'novo' and f.severity = 'hitno') as open_urgent,
               (select count(*) from review_findings f where f.run_id = rr.id and f.status = 'novo' and f.severity = 'visoko') as open_high,
               (select round(sum(f.impact_eur)) from review_findings f where f.run_id = rr.id and f.status = 'novo') as open_impact_eur
        from review_runs rr join clients cl on cl.id = rr.client_id
        where rr.run_date = d and (cid is null or rr.client_id = cid)) r),
      'findings', (select coalesce(jsonb_agg(to_jsonb(f)), '[]'::jsonb) from (
        select cl.name as client, f.severity, f.check_type, f.status, round(f.impact_eur) as impact_eur, f.title,
               left(f.detail, 500) as detail, left(f.proposal, 500) as proposal
        from review_findings f join clients cl on cl.id = f.client_id
        where f.run_date = d and (cid is null or f.client_id = cid) and (cid is not null or f.status = 'novo')
        order by array_position(array['hitno', 'visoko', 'srednje', 'info'], f.severity), f.impact_eur desc nulls last, f.rank
        limit case when cid is null then 25 else 40 end) f),
      'open_alerts', (select coalesce(jsonb_agg(to_jsonb(u)), '[]'::jsonb) from (
        select cl.name as client, u.alert_date, u.kind, left(u.text, 400) as text, u.taken_by
        from urgent_alerts u left join clients cl on cl.id = u.client_id
        where u.alert_date >= current_date - 7 and u.resolved_at is null and u.false_alarm_by is null and (cid is null or u.client_id = cid)
        order by u.alert_date desc, u.created_at desc limit 40) u));

  elsif p_tool = 'ppc_task_board' then
    if cid is null then
      return jsonb_build_object('note', 'Open change proposals (status predlog) per client. Pass client for the list and this week''s plan.',
        'clients', (select coalesce(jsonb_agg(to_jsonb(r) order by r.open_proposals desc), '[]'::jsonb) from (
          select cl.name as client, count(*) as open_proposals,
                 count(*) filter (where ch.kind = 'negative_keyword') as negative_keywords,
                 count(*) filter (where ch.kind = 'placement_exclusion') as placement_exclusions,
                 count(*) filter (where ch.kind not in ('negative_keyword', 'placement_exclusion')) as other,
                 min(ch.created_at)::date as oldest
          from ppc_changes ch join clients cl on cl.id = ch.client_id where ch.status = 'predlog' group by cl.name) r));
    end if;
    return jsonb_build_object('client', cname,
      'open_proposals', (select count(*) from ppc_changes where client_id = cid and status = 'predlog'),
      'proposals', (select coalesce(jsonb_agg(to_jsonb(p)), '[]'::jsonb) from (
        select kind, network, campaign, ad_group, target, match_type, old_amount, new_amount, left(reason, 300) as reason, created_at::date as created
        from ppc_changes where client_id = cid and status = 'predlog' order by created_at desc limit 60) p),
      'week_plan', week_plan(cid, date_trunc('week', current_date)::date));

  elsif p_tool = 'ppc_director_summary' then
    if cid is null then return jsonb_build_object('error', 'client is required', 'clients', (select jsonb_agg(name order by name) from clients)); end if;
    n := least(greatest(coalesce(nullif(a->>'days', '')::int, 30), 1), 180);
    select least(max_date, current_date - 1) into ce from blended_date_range(cid);
    if ce is null then return jsonb_build_object('error', 'No Google Ads + Meta data for ' || cname); end if;
    if coalesce(a->>'date_to', '') ~ '^\d{4}-\d{2}-\d{2}$' then ce := (a->>'date_to')::date; end if;
    cs := case when coalesce(a->>'date_from', '') ~ '^\d{4}-\d{2}-\d{2}$' then (a->>'date_from')::date else ce - (n - 1) end;
    pe := cs - 1; ps := pe - (ce - cs);
    return jsonb_build_object('client', cname, 'period', jsonb_build_object('from', cs, 'to', ce), 'previous', jsonb_build_object('from', ps, 'to', pe),
      'note', 'channels and top_campaigns: spend and conversions as the ad platforms report them (platform_conversion_value is NOT GA4 revenue). ga4_paid_channels: sessions, purchases and revenue from GA4; use these for ROAS.',
      'channels', (select coalesce(jsonb_agg(jsonb_build_object('channel', channel, 'impressions', impressions, 'clicks', clicks, 'spend', round(spend, 2),
                     'platform_conversions', round(conversions, 1), 'platform_conversion_value', round(conversion_value, 2))), '[]'::jsonb) from blended_channel_summary(cid, cs, ce)),
      'channels_previous', (select coalesce(jsonb_agg(jsonb_build_object('channel', channel, 'impressions', impressions, 'clicks', clicks, 'spend', round(spend, 2),
                     'platform_conversions', round(conversions, 1), 'platform_conversion_value', round(conversion_value, 2))), '[]'::jsonb) from blended_channel_summary(cid, ps, pe)),
      'ga4_paid_channels', (select coalesce(jsonb_agg(jsonb_build_object('channel', channel, 'sessions', sessions, 'users', total_users, 'engaged_sessions', engaged_sessions,
                     'purchases', conversions, 'revenue', round(total_revenue, 2))), '[]'::jsonb) from ga4_paid_channel_verification(cid, cs, ce)),
      'ga4_paid_channels_previous', (select coalesce(jsonb_agg(jsonb_build_object('channel', channel, 'sessions', sessions, 'purchases', conversions,
                     'revenue', round(total_revenue, 2))), '[]'::jsonb) from ga4_paid_channel_verification(cid, ps, pe)),
      'top_campaigns', (select coalesce(jsonb_agg(to_jsonb(t)), '[]'::jsonb) from (
        select channel, campaign, round(spend, 2) spend, clicks, round(conversions, 1) platform_conversions, round(conversion_value, 2) platform_conversion_value
        from blended_campaign_summary(cid, cs, ce) order by spend desc nulls last limit 15) t));
  end if;

  return jsonb_build_object('error', 'unknown tool ' || coalesce(p_tool, ''));
end $$;
revoke all on function public.mcp_brain(text, text, jsonb) from public;
grant execute on function public.mcp_brain(text, text, jsonb) to anon, authenticated, service_role;
