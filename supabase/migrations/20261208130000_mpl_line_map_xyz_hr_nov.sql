-- XYZ HR, November 2026: MPL lines (read from "XYZ CRO | Media Plan | 2025", tab "MPL Ecomm - Novembar 2026.")
-- mapped to the account's campaigns / ad sets / asset groups. HR ad sets are tagged Mkt:CRO, campaigns Mkt:HR.
-- The plan's stale row "Display Dynamic Prospecting 1.4.-31.3. (330 EUR)" is not in the plan totals and was not imported.
-- MSS in HR runs as "Special prices FW26"; Singles Day ran in both Akcije and Remarketing.
with v(network, label, level, cp, sp) as (values
  ('meta','Loyalty Black Friday - Conversion','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^loyalty_black'),
  ('meta','Black Friday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^black_friday_26\('),
  ('meta','Outlet Black Friday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^outlet_black'),
  ('meta','Black Friday - Traffic (collection)','meta_ad_set','^Collection_?\(Mkt:HR','(?i)^black_friday'),
  ('meta','Outlet Black Friday - Traffic (collection)','meta_ad_set','^Collection_?\(Mkt:HR','(?i)^outlet_black'),
  ('meta','Black Friday - Add to cart','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^black_friday.*atc'),
  ('meta','Cyber Monday - Conversion','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^cyber'),
  ('meta','Outlet Cyber Monday - Conversion','meta_ad_set','^Akcije_?\(Mkt:HR','(?i)^outlet_cyber'),
  ('meta','Universal campaign - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:HR','(?i)^aon_'),
  ('meta','Halloween - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:HR','(?i)^halloween'),
  ('meta','MSS - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:HR','(?i)^(mss|special_prices)'),
  ('meta','Singles Day - Remarketing','meta_ad_set','^(Akcije|Remarketing)_*\(Mkt:HR','(?i)^singles'),
  ('meta','Black Friday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:HR','(?i)^black_friday'),
  ('meta','Cyber Monday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:HR','(?i)^cyber'),
  ('google','Search Category + Brand','campaign','\(Mkt:HR;Ct:(Brand_Defend_Search|Brand_Search|Generic_Search)\)$',null),
  ('google','Display Dynamic Prospecting','campaign','\(Mkt:HR;Ct:Display_Dyn;Ph:Tof\)$',null),
  ('google','Display Dynamic Remarketing','campaign','\(Mkt:HR;Ct:Display_Dyn;Ph:Bof\)$',null),
  ('google','Halloween - Pmax','asset_group','^AOn \(Mkt:HR;Ct:PMax\)$','(?i)^halloween'),
  ('google','MSS - Pmax','asset_group','^AOn \(Mkt:HR;Ct:PMax\)$','(?i)^(mss|special prices)'),
  ('google','Black Friday - Pmax','asset_group','^AOn \(Mkt:HR;Ct:PMax\)$','(?i)^black friday'),
  ('google','Outlet Black Friday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:HR;Ct:PMax\)$','(?i)^outlet bf'),
  ('google','Cyber Monday - Pmax','asset_group','^AOn \(Mkt:HR;Ct:PMax\)$','(?i)^cyber'),
  ('google','Outlet Cyber Monday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:HR;Ct:PMax\)$','(?i)^outlet cm')
)
insert into public.media_plan_line_map (client_id, month, network, campaign_label, plan_start, level, campaign_pattern, sub_pattern, confirmed, note)
select h.client_id, '2026-11-01', h.network, h.campaign_label, h.start_date, v.level, v.cp, v.sp, false, 'XYZ: po nazivima u nalogu (8.12.)'
from v join clients c on c.name = 'XYZ HR'
join media_plan_history h on h.client_id = c.id and h.month = '2026-11-01' and h.network = v.network and h.campaign_label = v.label and h.removed_at is null
on conflict do nothing;
