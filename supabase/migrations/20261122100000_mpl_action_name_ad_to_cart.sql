-- mpl_action_name: also strip "Ad to cart" (HR MPL spelling), so "Black Friday warm up - Ad to cart" -> "Black Friday warm up".
create or replace function public.mpl_action_name(p_label text)
returns text language sql immutable as $$
  select btrim(regexp_replace(
    regexp_replace(p_label, '\s*-*\s*(conversion|remarketing|traffic|add? to cart|atc|awareness|pmax|deman gen|demand gen|yt|youtube|video)\s*$', '', 'i'),
    '[\s-]+$', ''))
$$;
