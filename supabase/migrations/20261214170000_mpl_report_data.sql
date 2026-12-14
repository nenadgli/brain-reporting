-- Monthly MPL report data in one call, instead of a copy of scripts/reports/report_data_*.sql per month and client.
-- Returns the same JSON that scripts/reports/build_market.py reads: {market: {lines, res, social, acct, rtb, aw_clicks}}.
-- p_brand: 'ff' (Fashion&Friends RS/HR/ME/SI/AL/BA), 'xyz' (XYZ RS/HR/ME), 'replay' (Replay JV RS).

create or replace function public.mpl_report_data(p_brand text, p_month date)
returns json language sql stable set search_path to 'public' set statement_timeout to '120s' as $$
with m as (select date_trunc('month', p_month)::date d1, (date_trunc('month', p_month) + interval '1 month - 1 day')::date d2),
c as (
  select id, replace(name, 'Fashion&Friends ', '') mk from clients where lower(p_brand) = 'ff' and name ~ '^Fashion&Friends (RS|HR|ME|SI|AL|BA)$'
  union all select id, replace(name, 'XYZ ', '') from clients where lower(p_brand) = 'xyz' and name in ('XYZ RS', 'XYZ HR', 'XYZ ME')
  union all select id, 'RS' from clients where lower(p_brand) = 'replay' and name = 'Replay JV RS'),
ln as (
  select c.mk, json_agg(json_build_object(
    'section', x.section, 'network', x.network, 'label', x.campaign_label, 'start', x.start_date, 'end', x.end_date,
    'type', h.flight_type, 'channel', h.channel, 'reg', h.budget_regular, 'flash', h.budget_flash, 'plan', x.budget_total,
    'spend', x.spend, 'imp', x.impressions, 'clk', x.clicks, 'reach', x.reach, 'tx', x.transactions, 'rev', x.revenue,
    'inst', x.installs, 'n', cardinality(x.matched), 'matched', array_to_string(x.matched, ' | '), 'confirmed', x.map_confirmed, 'note', x.map_note,
    'team_spend', x.team_spend) order by x.start_date nulls last, x.campaign_label) lines
  from c cross join m cross join lateral mpl_report_v2(c.id, m.d1) x join media_plan_history h on h.id = x.line_id
  where x.campaign_label ~ '[A-Za-z]' group by 1),
ga as (
  select c.mk, json_build_object(
    'web', json_build_array(sum(g.transactions), round(sum(g.total_revenue), 2)),
    'meta', json_build_array(sum(g.transactions) filter (where g.source = 'facebook'), round(sum(g.total_revenue) filter (where g.source = 'facebook'), 2)),
    'google', json_build_array(sum(g.transactions) filter (where g.source = 'google' and g.medium = 'cpc'), round(sum(g.total_revenue) filter (where g.source = 'google' and g.medium = 'cpc'), 2)),
    'prog', json_build_array(sum(g.transactions) filter (where g.source ~* 'rtbhouse'), round(sum(g.total_revenue) filter (where g.source ~* 'rtbhouse'), 2)),
    'tiktok', json_build_array(sum(g.transactions) filter (where g.source ~* 'tiktok'), round(sum(g.total_revenue) filter (where g.source ~* 'tiktok'), 2))) res
  from c cross join m join ga4_metrics g on g.client_id = c.id and g.report_date between m.d1 and m.d2 group by 1),
so as (
  select c.mk, json_agg(json_build_array(f.campaign, f.sp) order by f.sp desc) social
  from c join (select client_id, campaign, round(sum(spend), 2) sp from facebook_ads_metrics, m where report_date between m.d1 and m.d2
               and campaign ~ '^Social' group by 1, 2 having sum(spend) > 0) f on f.client_id = c.id group by 1),
ac as (
  select c.mk,
    (select round(sum(spend), 2) from facebook_ads_metrics where client_id = c.id and report_date between m.d1 and m.d2 and campaign !~ '^Social') meta,
    (select round(sum(spend), 2) from google_ads_metrics where client_id = c.id and report_date between m.d1 and m.d2) google
  from c cross join m),
rt as (
  select c.mk, json_object_agg(p.line, json_build_array(p.sp, p.imp, p.clk)) rtb
  from c join (select client_id, line, round(sum(spend), 2) sp, sum(impressions) imp, sum(clicks) clk from programmatic_daily_metrics, m
               where report_date between m.d1 and m.d2 group by 1, 2) p on p.client_id = c.id group by 1),
aw as (
  select c.mk, json_object_agg(f.campaign, f.clk) aw from c join (select client_id, campaign, sum(clicks) clk from facebook_ads_metrics, m
    where report_date between m.d1 and m.d2 and campaign ~ 'Ct:Awareness' group by 1, 2) f on f.client_id = c.id group by 1)
select json_object_agg(c.mk, json_build_object('lines', ln.lines, 'res', ga.res, 'social', coalesce(so.social, '[]'::json),
                                               'acct', json_build_object('meta', ac.meta, 'google', ac.google),
                                               'rtb', coalesce(rt.rtb, '{}'::json), 'aw_clicks', coalesce(aw.aw, '{}'::json)))
from c left join ln using (mk) left join ga using (mk) left join so using (mk) left join ac using (mk) left join rt using (mk) left join aw using (mk);
$$;
revoke all on function public.mpl_report_data(text, date) from public, anon;
grant execute on function public.mpl_report_data(text, date) to authenticated, service_role;

-- The same data for LoftBrain's MCP connector, which calls with the shared sync key (as brain_mpl_sync does).
create or replace function public.mpl_report_data_key(p_key text, p_brand text, p_month date)
returns json language plpgsql stable security definer set search_path to 'public' set statement_timeout to '120s' as $$
begin
  if p_key is null or p_key is distinct from (select decrypted_secret from vault.decrypted_secrets where name = 'brain_sync_key') then
    raise exception 'invalid key';
  end if;
  if lower(p_brand) not in ('ff', 'xyz', 'replay') then raise exception 'unknown brand %', p_brand; end if;
  return public.mpl_report_data(p_brand, p_month);
end $$;
revoke all on function public.mpl_report_data_key(text, text, date) from public;
grant execute on function public.mpl_report_data_key(text, text, date) to anon, authenticated, service_role;
