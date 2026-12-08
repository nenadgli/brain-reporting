-- XYZ RS and ME, November 2026: MPL lines (read from "XYZ <MKT> | Media Plan | 2025 / 26", tab "MPL Ecomm - Novembar 2026.")
-- mapped to the accounts' campaigns / ad sets / asset groups. XYZ runs outlet promos as their own ad sets and a separate
-- "Outlet Black Friday 26" PMax campaign, so the outlet lines have their own spend (unlike F&F).
with v(mk, network, label, level, cp, sp) as (values
  -- RS Meta
  ('RS','meta','Universal campaign - Prospecting','campaign','^Univerzalna_ ?\(Mkt:RS',null),
  ('RS','meta','MSS - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^mss'),
  ('RS','meta','Black Friday - Add to cart','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^black_friday.*atc'),
  ('RS','meta','Loyalty Black Friday - Conversion','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^loyalty_black'),
  ('RS','meta','Black Friday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^black_friday_26\('),
  ('RS','meta','Outlet Black Friday - Conversion (Collection)','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^outlet_black'),
  ('RS','meta','Black Friday - Traffic (collection)','meta_ad_set','^Collection_?\(Mkt:RS','(?i)^black_friday'),
  ('RS','meta','Outlet Black Friday - Traffic (collection)','meta_ad_set','^Collection_?\(Mkt:RS','(?i)^outlet_black'),
  ('RS','meta','Cyber Monday - Conversion','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^cyber'),
  ('RS','meta','Outlet Cyber Monday - Conversion','meta_ad_set','^Akcije_?\(Mkt:RS','(?i)^outlet_cyber'),
  ('RS','meta','Universal campaign - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:RS','(?i)^aon_'),
  ('RS','meta','Halloween - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:RS','(?i)^halloween'),
  ('RS','meta','MSS - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:RS','(?i)^mss'),
  ('RS','meta','Black Friday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:RS','(?i)^black_friday'),
  ('RS','meta','Cyber Monday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:RS','(?i)^cyber'),
  -- RS Google
  ('RS','google','Search Category + Brand','campaign','\(Mkt:RS;Ct:(Brand_Defend_Search|Brand_Search|Generic_Search)\)$',null),
  ('RS','google','Display Dynamic Prospecting','campaign','\(Mkt:RS;Ct:Display_Dyn;Ph:Tof\)$',null),
  ('RS','google','Display Dynamic Remarketing','campaign','\(Mkt:RS;Ct:Display_Dyn;Ph:Bof\)$',null),
  ('RS','google','Halloween - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^halloween'),
  ('RS','google','MSS - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^mss'),
  ('RS','google','Black Friday - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^black friday'),
  ('RS','google','Outlet Black Friday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:RS;Ct:PMax\)$','(?i)^outlet bf'),
  ('RS','google','Cyber Monday - Pmax','asset_group','^AOn \(Mkt:RS;Ct:PMax\)$','(?i)^cyber'),
  ('RS','google','Outlet Cyber Monday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:RS;Ct:PMax\)$','(?i)^outlet cm'),
  -- ME Meta
  ('ME','meta','Loyalty Black Friday - Conversion','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^loyalty_black'),
  ('ME','meta','Black Friday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^black_friday_26\('),
  ('ME','meta','Outlet Black Friday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^outlet_black'),
  ('ME','meta','Black Friday - Traffic (collection)','meta_ad_set','^Collection_?\(Mkt:ME','(?i)^black_friday'),
  ('ME','meta','Black Friday - Add to cart','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^black_friday.*atc'),
  ('ME','meta','Cyber Monday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^cyber'),
  ('ME','meta','Outlet Cyber Monday - Conversion (collection)','meta_ad_set','^Akcije_?\(Mkt:ME','(?i)^outlet_cyber'),
  ('ME','meta','Universal campaign - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^aon_'),
  ('ME','meta','Halloween - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^halloween'),
  ('ME','meta','MSS - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^(mss|me.usezonski)'),
  ('ME','meta','Singles Day - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^singles'),
  ('ME','meta','Black Friday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^black_friday'),
  ('ME','meta','Cyber Monday - Remarketing','meta_ad_set','^Remarketing_*\(Mkt:ME','(?i)^cyber'),
  -- ME Google
  ('ME','google','Search Category + Brand','campaign','\(Mkt:ME;Ct:(Brand_Defend_Search|Brand_Search|Generic_Search)\)$',null),
  ('ME','google','Display Dynamic Prospecting','campaign','\(Mkt:ME;Ct:Display_Dyn;Ph:Tof\)$',null),
  ('ME','google','Display Dynamic Remarketing','campaign','\(Mkt:ME;Ct:Display_Dyn;Ph:Bof\)$',null),
  ('ME','google','Halloween - Pmax','asset_group','^AOn \(Mkt:ME;Ct:PMax\)$','(?i)^halloween'),
  ('ME','google','MSS - Pmax','asset_group','^AOn \(Mkt:ME;Ct:PMax\)$','(?i)^(mss|me.usezonski)'),
  ('ME','google','Black Friday - Pmax','asset_group','^AOn \(Mkt:ME;Ct:PMax\)$','(?i)^black friday'),
  ('ME','google','Outlet Black Friday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:ME;Ct:PMax\)$','(?i)^outlet bf'),
  ('ME','google','Cyber Monday - Pmax','asset_group','^AOn \(Mkt:ME;Ct:PMax\)$','(?i)^cyber'),
  ('ME','google','Outlet Cyber Monday - Pmax','asset_group','^Outlet Black Friday 26 \(Mkt:ME;Ct:PMax\)$','(?i)^outlet cm')
)
insert into public.media_plan_line_map (client_id, month, network, campaign_label, plan_start, level, campaign_pattern, sub_pattern, confirmed, note)
select h.client_id, '2026-11-01', h.network, h.campaign_label, h.start_date, v.level, v.cp, v.sp, false, 'XYZ: po nazivima u nalogu (8.12.)'
from v join clients c on c.name = 'XYZ ' || v.mk
join media_plan_history h on h.client_id = c.id and h.month = '2026-11-01' and h.network = v.network and h.campaign_label = v.label and h.removed_at is null
on conflict do nothing;
