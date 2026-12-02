-- F&F November line maps, fixes after checking the matched ad sets / groups against the accounts (2.12.):
-- * "Outlet" Black Friday lines (and BF & CM Outlet): no ad set or asset group of their own in any account; their spend is in
--   the main Black Friday ad sets / groups, so they get no units (a campaign pattern that matches nothing) and a note, and nothing is counted twice.
-- * Cyber Monday ad sets / groups are also named CM26.
-- * RS Black Friday Demand Gen: warm-up line = the Short Sales "Black Friday - Awareness" ad group; "(exc Visitors)" = the
--   BF26_exc_past_visitors campaign; the main line = the other BF ad groups.
-- * HR: MSS ran as Special_Prices; the BF awareness line (19.-25.) is the warm-up campaign; the BF warm-up "Ad to cart" line is
--   BF26_ATC; "Black Friday - Display Remarketing" has no BF unit of its own.
update media_plan_line_map m set level = 'campaign', campaign_pattern = '^$', sub_pattern = null, confirmed = false,
  note = 'Nema posebnog ad seta / asset grupe za outlet: trošak je u glavnoj Black Friday liniji (plan ove linije se poredi zajedno sa njom).'
where m.month = '2026-11-01' and m.campaign_label ~* 'outlet' and m.campaign_label ~* 'black|friday|\mcm\M|cyber';

update media_plan_line_map m set campaign_pattern = replace(campaign_pattern, '(?i)cyber', '(?i)(cyber|cm.?26)'),
  sub_pattern = replace(sub_pattern, '(?i)cyber', '(?i)(cyber|cm.?26)')
where m.month = '2026-11-01' and (m.campaign_pattern like '(?i)cyber%' or m.sub_pattern like '(?i)cyber%');

update media_plan_line_map m set sub_pattern = '(?i)(black.?friday|bf.?26)(?!.*(warm|awareness|exc))'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends RS' and m.month = '2026-11-01' and m.level = 'google_ad_group'
  and m.campaign_label ~* '^black friday - deman gen$';
update media_plan_line_map m set sub_pattern = '(?i)(black.?friday|bf.?26).*(awareness|warm)'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends RS' and m.month = '2026-11-01' and m.campaign_label ~* 'warm up - deman gen';
update media_plan_line_map m set campaign_pattern = '^BF26_exc_past_visitors \(Mkt:RS;Ct:DemandGen', sub_pattern = '(?i)exc'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends RS' and m.month = '2026-11-01' and m.campaign_label ~* 'exc visitors';

update media_plan_line_map m set sub_pattern = '(?i)(mss|special.?prices)'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends HR' and m.month = '2026-11-01' and m.campaign_label ~* '^MSS';
update media_plan_line_map m set campaign_pattern = '(?i)(black.?friday|bf.?26).*\(Mkt:HR;Ct:Awareness'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends HR' and m.month = '2026-11-01' and m.campaign_label ~* '^black friday - awareness';
update media_plan_line_map m set sub_pattern = '(?i)(black.?friday|bf.?26).*ATC'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends HR' and m.month = '2026-11-01' and m.campaign_label ~* 'warm up - ad to cart';
update media_plan_line_map m set level = 'campaign', campaign_pattern = '^$', sub_pattern = null, confirmed = false,
  note = 'Nema posebne BF display remarketing kampanje / grupe; display remarketing je u liniji Dynamic Display Remarketing.'
from clients c where c.id = m.client_id and c.name = 'Fashion&Friends HR' and m.month = '2026-11-01' and m.campaign_label ~* 'black friday - display remarketing';
