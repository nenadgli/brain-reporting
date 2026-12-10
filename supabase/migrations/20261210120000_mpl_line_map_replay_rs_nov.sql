-- Replay JV RS, November 2026: MPL lines (read from "Replay JV RS - Media Plan.xlsx", tab "MPL - nov 2026.")
-- mapped to the account's campaigns / ad sets / asset groups by name.
with v(network, label, level, cp, sp) as (values
  ('meta','Univerzalna - Conversion','campaign','^Universal\(Mkt:RS;Ct:Conversions;Ph:Tof\)$',null),
  ('meta','MSS FW26 - Conversion','meta_ad_set','^ADV_\(Mkt:RS','(?i)^mss'),
  ('meta','Singles day - Conversion','meta_ad_set','^ADV_\(Mkt:RS','(?i)^singles'),
  ('meta','Black Friday - Conversion','meta_ad_set','^ADV_\(Mkt:RS','(?i)bf26'),
  ('meta','Black Friday - Traffic','meta_ad_set','^Collection\(Mkt:RS','(?i)bf26'),
  ('meta','Cyber Monday - Conversion','meta_ad_set','^ADV_\(Mkt:RS','(?i)cm26'),
  ('meta','Halloween - Conversion','meta_ad_set','^ADV_\(Mkt:RS','(?i)^h[ae]lloween'),
  ('meta','Universal - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)^universal'),
  ('meta','MSS FW26 - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)^mss'),
  ('meta','Singles day - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)^singles'),
  ('meta','Black Friday - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)bf26'),
  ('meta','Cyber Monday - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)cm26'),
  ('meta','Halloween - Remarketing','meta_ad_set','^Remarketinga?\(Mkt:RS','(?i)^h[ae]lloween'),
  ('meta','App Install','campaign','^App_promotion',null),
  ('google','Search Brand&Categories','campaign','\(Mkt:RS;Ct:(Brand_Defend_Search|Brand_Search|Generic_Search)\)$',null),
  ('google','Display Dynamic Prospecting','campaign','\(Mkt:RS;Ct:Display_Dyn;Ph:Tof\)$',null),
  ('google','Display Dynamic Remarketing','campaign','\(Mkt:RS;Ct:Display_Dyn;Ph:Bof\)$',null),
  ('google','MSS FW26 - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^mss'),
  ('google','Singles day - Pmax','asset_group','^Short Sales \(Mkt:RS;Ct:PMax\)$','(?i)^singles'),
  ('google','Black Friday - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)bf26'),
  ('google','Cyber Monday - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^cyber'),
  ('google','Halloween - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^halloween'),
  ('google','App Install','campaign','^Replay App \(Mkt:RS;Ct:AppInstalls',null)
)
insert into public.media_plan_line_map (client_id, month, network, campaign_label, plan_start, level, campaign_pattern, sub_pattern, confirmed, note)
select h.client_id, '2026-11-01', h.network, h.campaign_label, h.start_date, v.level, v.cp, v.sp, false, 'Replay RS: po nazivima u nalogu (10.12.)'
from v join clients c on c.name = 'Replay JV RS'
join media_plan_history h on h.client_id = c.id and h.month = '2026-11-01' and h.network = v.network and h.campaign_label = v.label and h.removed_at is null
on conflict do nothing;
