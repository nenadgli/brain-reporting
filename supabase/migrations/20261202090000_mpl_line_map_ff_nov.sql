-- F&F, November 2026 line maps (MPL line -> campaigns / ad sets / asset groups), for the November MPL & REPORT.
-- 1. A line whose label was mapped and confirmed in October keeps October's mapping.
-- 2. Otherwise by line type, the same rules as the campaign proposals: Meta conversion / add to cart / remarketing / traffic =
--    ad sets named after the promo in ADV_Akcije / Remarketing / Collection; Meta awareness = the promo's awareness campaign;
--    Google PMax = asset groups, Demand Gen = ad groups, YouTube = video campaigns named after the promo.
--    The promo key is the action's first word, case-insensitive; Black Friday also matches BF26; warm-up lines take only "warm" names and the main
--    promo lines exclude them. Rule-made rows are confirmed = false (assumption until the PPC team checks the report).
with mk as (
  select id as client_id, upper(substring(name from '([A-Z]{2})$')) as mk,
         case upper(substring(name from '([A-Z]{2})$')) when 'BA' then '(BA|BiH)' when 'SI' then '(SI|SLO)' else upper(substring(name from '([A-Z]{2})$')) end as mkre
  from clients where name ~ '^Fashion&Friends (RS|HR|ME|SI|AL|BA)$'
),
nov as (
  select h.client_id, mk.mk, mk.mkre, h.network, h.campaign_label, h.start_date, h.channel, mpl_action_name(h.campaign_label) as act,
    case when h.network = 'meta' then
           case when h.campaign_label ~* 'add? to cart|\matc\M' then 'add_to_cart' when h.campaign_label ~* 'remarketing' then 'remarketing'
                when h.campaign_label ~* 'traffic' then 'traffic' when h.campaign_label ~* 'awareness' then 'awareness'
                when h.campaign_label ~* 'conversion' then 'conversion' else 'other' end
         else case when h.campaign_label ~* '\m(yt|youtube|video)\M' then 'video' when h.channel ~* 'pmax' or h.campaign_label ~* 'pmax' then 'pmax'
                   when h.channel ~* 'demand' or h.campaign_label ~* 'dema?n gen' then 'demand_gen' else 'other' end end as k
  from media_plan_history h join mk on mk.client_id = h.client_id
  where h.month = '2026-11-01' and h.removed_at is null and h.network in ('meta', 'google')
),
keyed as (
  select n.*,
    -- promo key: the action's first word (ad sets are named Singles26, Singles_day_26, ...); "Black Friday" also as BF26
    '(?i)' || case when n.act ~* 'black\s*friday' then '(black.?friday|bf.?26)'
                   else (select w from regexp_split_to_table(lower(regexp_replace(regexp_replace(n.act, '\m(warm\s*up|akcija|kampanja|campaign)\M', '', 'gi'), '[^[:alnum:]% ]+', ' ', 'g')), '\s+') with ordinality t(w, o) where w <> '' order by o limit 1) end
      || case when n.act ~* 'warm' then '.*warm' else '(?!.*warm)' end as key
  from nov n
),
prev as (  -- October rows by normalized label
  select m.*, lower(regexp_replace(m.campaign_label, '[^[:alnum:]]', '', 'g')) as nl,
         row_number() over (partition by m.client_id, m.network, lower(regexp_replace(m.campaign_label, '[^[:alnum:]]', '', 'g')) order by m.plan_start desc) as rn
  from media_plan_line_map m where m.month = '2026-10-01'
)
insert into public.media_plan_line_map (client_id, month, network, campaign_label, plan_start, level, campaign_pattern, sub_pattern, confirmed, note)
select k.client_id, '2026-11-01', k.network, k.campaign_label, k.start_date,
  coalesce(p.level, r.level), coalesce(p.campaign_pattern, r.campaign_pattern), case when p.level is not null then p.sub_pattern else r.sub_pattern end,
  coalesce(p.confirmed, false),
  case when p.level is not null then 'kao u oktobru' else 'pravilo po tipu linije (' || k.k || '), ključ akcije ' || k.key end
from keyed k
left join prev p on p.client_id = k.client_id and p.network = k.network and p.rn = 1 and p.confirmed
  and p.nl = lower(regexp_replace(k.campaign_label, '[^[:alnum:]]', '', 'g'))
  -- an October promo line copied only when it is the same promo (Halloween, MSS run across both months)
left join lateral (select * from (values
    ('meta', 'conversion', 'meta_ad_set', '^ADV_Akcije_?\(Mkt:' || k.mkre, k.key || '(?!.*ATC)'),
    ('meta', 'add_to_cart', 'meta_ad_set', '^ADV_Akcije_?\(Mkt:' || k.mkre, k.key || '.*ATC'),
    ('meta', 'remarketing', 'meta_ad_set', '^(RH_Remarketing_?|Remarketinga?)\(Mkt:' || k.mkre, k.key),
    ('meta', 'traffic', 'meta_ad_set', '^Collection_?\(Mkt:' || k.mkre, k.key),
    ('meta', 'awareness', 'campaign', k.key || '.*\(Mkt:' || k.mkre || ';Ct:Awareness', null),
    ('google', 'pmax', 'asset_group', '\(Mkt:' || k.mkre || ';Ct:PMax\)$', k.key),
    ('google', 'demand_gen', 'google_ad_group', '\(Mkt:' || k.mkre || ';Ct:DemandGen', k.key),
    ('google', 'video', 'campaign', k.key || '.*\(Mkt:' || k.mkre || ';Ct:Video', null)
  ) v(network, k, level, campaign_pattern, sub_pattern) where v.network = k.network and v.k = k.k) r on true
where coalesce(p.level, r.level) is not null
on conflict do nothing;
