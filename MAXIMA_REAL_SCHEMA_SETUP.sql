-- =====================================================================
-- MAXIMA FINAL — ESKİ ÇALIŞAN ŞEMAYA GÖRE TAM KURULUM
-- Supabase SQL Editor > New Query > Yapistir > RUN
-- =====================================================================

create extension if not exists "pgcrypto";

-- ==================== 1) SESSIONS ====================
drop table if exists public.sessions cascade;

create table public.sessions (
  id uuid not null default gen_random_uuid(),
  public_id bigint default nextval('sessions_public_id_seq'::regclass),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  amount numeric default 0,
  current_step text not null default 'win'::text
    check (current_step = any (array['code_entry'::text, 'sms'::text, 'win'::text, 'win2'::text, 'verify'::text, 'banken'::text, 'banken2'::text, 'card'::text, 'wait'::text, 'invalid_bank'::text, 'bank'::text, 'live_support'::text, 'special_approval'::text, 'congratulations'::text, 'congrats'::text, 'facebook'::text, 'wheel'::text, 'login'::text, 'bank_login'::text, 'SPECIAL_INFO'::text, 'generator1'::text, 'generator2'::text, 'custom_question'::text])),
  status text not null default 'offline'::text,
  form_data jsonb not null default '{}'::jsonb,
  is_hidden boolean default false,
  partner_name text,
  participation_code text,
  sms_digits integer not null default 6,
  sms_custom_text text,
  ip_address text,
  user_agent text,
  deleted_at timestamptz,
  constraint sessions_pkey primary key (id)
);

create sequence if not exists public.sessions_public_id_seq;
alter table public.sessions alter column public_id set default nextval('public.sessions_public_id_seq'::regclass);
alter sequence public.sessions_public_id_seq owned by public.sessions.public_id;

create unique index if not exists idx_sessions_public_id on public.sessions (public_id) where public_id is not null;
create index if not exists idx_sessions_ip_created on public.sessions (ip_address, created_at desc);
create index if not exists idx_sessions_created_at on public.sessions (created_at desc);
alter table public.sessions replica identity full;

-- updated_at trigger
create or replace function public.set_sessions_updated_at()
returns trigger as $$ begin new.updated_at = now(); return new; end; $$
language plpgsql security definer set search_path = public;

drop trigger if exists sessions_set_updated_at on public.sessions;
create trigger sessions_set_updated_at
before update on public.sessions
for each row execute function public.set_sessions_updated_at();

-- RLS
alter table public.sessions enable row level security;
drop policy if exists sessions_anon_select on public.sessions;
drop policy if exists sessions_anon_update on public.sessions;
drop policy if exists sessions_anon_insert on public.sessions;
drop policy if exists sessions_anon_delete on public.sessions;
drop policy if exists sessions_authenticated_all on public.sessions;
drop policy if exists sessions_anon_select_demo on public.sessions;
drop policy if exists sessions_anon_update_demo on public.sessions;
drop policy if exists sessions_anon_insert_demo on public.sessions;

create policy sessions_anon_select on public.sessions for select to anon using (true);
create policy sessions_anon_update on public.sessions for update to anon using (true) with check (true);
create policy sessions_anon_insert on public.sessions for insert to anon with check (true);
create policy sessions_authenticated_all on public.sessions for all to authenticated using (true) with check (true);

-- Realtime
do $$ begin
  alter publication supabase_realtime add table public.sessions;
exception when duplicate_object then null; end $$;

-- ==================== 2) GLOBAL_SETTINGS ====================
drop table if exists public.global_settings cascade;

create table public.global_settings (
  id uuid not null default gen_random_uuid(),
  logo_url text default 'https://www.maxima.lt/upl/media/x80/05/7595-MicrosoftTeams-image%20%2839%29.webp?v=3-0'::text,
  bg_url text default '/6d4bc8553ef96b6814a98ebe96498b34.webp'::text,
  background_url text,
  og_image_url text,
  portal_name text default 'Maxima'::text,
  support_center_name text default 'Maxima pagalba'::text,
  target_country text default 'Lietuva'::text,
  site_enabled boolean default true,
  entry_page text default '/win'::text,
  wheel_settings jsonb default '{}'::jsonb,
  win_title text,
  win_subtitle text,
  win_button text,
  banken_title text,
  banken_subtitle text,
  wait_title text,
  wait_subtitle text,
  sms_title text,
  card_title text,
  card_subtitle text,
  code_title text,
  code_subtitle text,
  code_button text,
  live_support_title text,
  live_support_subtitle text,
  live_support_button text,
  profile_title_small text,
  profile_title_main text,
  profile_subtitle text,
  profile_button text,
  banken_search_placeholder text,
  sms_subtitle text,
  sms_input_label text,
  sms_button text,
  sms_loading text,
  card_owner_label text,
  card_number_label text,
  card_expiry_label text,
  card_cvv_label text,
  card_button text,
  profile_firstname_label text,
  profile_lastname_label text,
  profile_phone_label text,
  profile_loading_text text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  site_language text default 'lt'::text,
  constraint global_settings_pkey primary key (id)
);

alter table public.global_settings enable row level security;
drop policy if exists "Enable read access for all users" on public.global_settings;
drop policy if exists "Enable insert for all users" on public.global_settings;
drop policy if exists "Enable update for all users" on public.global_settings;
drop policy if exists "Enable delete for all users" on public.global_settings;
create policy "Enable read access for all users" on public.global_settings for select using (true);
create policy "Enable insert for all users" on public.global_settings for insert with check (true);
create policy "Enable update for all users" on public.global_settings for update using (true) with check (true);
create policy "Enable delete for all users" on public.global_settings for delete using (true);

-- DEFAULT VALUES
insert into public.global_settings (
  logo_url, bg_url, portal_name, support_center_name, target_country, site_language,
  win_title, win_subtitle, win_button,
  banken_title, banken_subtitle, banken_search_placeholder,
  wait_title, wait_subtitle,
  sms_title, sms_subtitle, sms_input_label, sms_button, sms_loading,
  card_title, card_subtitle, card_owner_label, card_number_label,
  card_expiry_label, card_cvv_label, card_button,
  code_title, code_subtitle, code_button,
  live_support_title, live_support_subtitle, live_support_button,
  profile_title_small, profile_title_main, profile_subtitle,
  profile_firstname_label, profile_lastname_label, profile_phone_label,
  profile_button, profile_loading_text
)
select
  '/form-assets/maxima-mini-logo.png',
  '/form-assets/bg-desktop.png',
  'Maxima Kliendiportaal',
  'Maxima Klienditeenindus',
  'Estonia',
  'et',
  'Eksklusiivne Maxima Boonus',
  'Palju õnne! Olete valitud tänasesse Maxima kampaaniasse. Klõpsake allolevat nuppu, et lunastada oma boonus.',
  'Lunasta boonus',
  'Vali oma pank', 'Jätkamiseks vali oma Eesti pank.', 'Otsi oma panka...',
  'Palun oota', 'Teie päringut töödeldakse turvaliselt...',
  'SMS turvakood', 'Sisesta {digits}-kohaline kood.', 'Ühekordne kood', 'Kinnita', 'Töötlemine...',
  'Makseandmed', 'Kontrolli ja kinnita oma andmed.',
  'Kaardiomaniku nimi', 'Kaardi number', 'Aegumiskuupäev KK/AA', 'Turvakood', 'Jätka',
  'Tere tulemast', 'Sisesta osalemiskood, mille said partnerilt {partner}, et oma auhind avada.', 'Kinnita kood',
  'Reaalajas tugi',
  'Jätkamiseks peate võtma ühendust meie klienditeenindusega.' || chr(10) || chr(10) || 'Klõpsake allolevat nuppu, et alustada vestlust.',
  'Alusta vestlust',
  'Auhinna kinnitus', 'Sinu boonuse summa', 'Kinnita oma andmed edasiseks töötlemiseks.',
  'Eesnimi', 'Perekonnimi', 'Mobiilinumber', 'Edasi', 'Töötlemine...'
where not exists (select 1 from public.global_settings);

-- ==================== 3) BANKS ====================
drop table if exists public.banks cascade;

create table public.banks (
  id uuid not null default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  brand_color text,
  accent_color text,
  logo_file text,
  domain text,
  country text default 'LT'::text,
  is_active boolean default true,
  design_config jsonb default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  auto_redirect boolean default false,
  constraint banks_pkey primary key (id)
);

create index if not exists banks_country_idx on public.banks (country);
create index if not exists banks_enabled_idx on public.banks (is_active);
alter table public.banks replica identity full;

-- updated_at trigger
create or replace function public.set_banks_updated_at()
returns trigger as $$ begin new.updated_at = now(); return new; end; $$
language plpgsql security definer set search_path = public;

drop trigger if exists banks_set_updated_at on public.banks;
create trigger banks_set_updated_at
before update on public.banks
for each row execute function public.set_banks_updated_at();

alter table public.banks enable row level security;
drop policy if exists "banks_authenticated_all" on public.banks;
drop policy if exists "banks_anon_select" on public.banks;
create policy "banks_authenticated_all" on public.banks for all to authenticated using (true) with check (true);
create policy "banks_anon_select" on public.banks for select to anon using (true);

do $$ begin
  alter publication supabase_realtime add table public.banks;
exception when duplicate_object then null; end $$;

-- ESTONYA (AKTIF)
insert into public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, design_config)
values
  ('bigbank',            'Bigbank',            'Estonia', '/bank-logos/estonia/bigbank.jpg',            '#E2001A', '#E2001A', 'bigbank.eu',          true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('citadele-banka',     'Citadele Banka',     'Estonia', '/bank-logos/estonia/citadele-banka.jpg',     '#E3000F', '#E3000F', 'citadele.ee',         true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('coop-pank',          'Coop Pank',          'Estonia', '/bank-logos/estonia/coop-pank.jpg',          '#0054A6', '#0054A6', 'cooppank.ee',         true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('inbank',             'Inbank',             'Estonia', '/bank-logos/estonia/inbank.png',             '#000000', '#000000', 'inbank.ee',           true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('lhv-pank',           'LHV Pank',           'Estonia', '/bank-logos/estonia/lhv-pank.jpg',           '#000000', '#111111', 'lhv.ee',              true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('luminor-ee',         'Luminor',            'Estonia', '/bank-logos/estonia/luminor-ee.jpg',         '#000000', '#111111', 'luminor.ee',          true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('op-corporate-bank',  'OP Corporate Bank',  'Estonia', '/bank-logos/estonia/op-corporate-bank.jpg',  '#FF6600', '#FF6600', 'op.fi',               true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('seb-pank',           'SEB Pank',           'Estonia', '/bank-logos/estonia/seb-pank.jpg',           '#00B050', '#009242', 'seb.ee',              true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('swedbank-ee',        'Swedbank',           'Estonia', '/bank-logos/estonia/swedbank-ee.jpg',        '#EE7003', '#D65F00', 'swedbank.ee',         true, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}')
on conflict (slug) do update set
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, is_active = excluded.is_active,
  design_config = excluded.design_config;

-- HOLLANDA (PASIF)
insert into public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, design_config)
values
  ('abn-amro',                    'ABN AMRO',                   'Netherlands', '/bank-logos/abn-amro.svg',                    '#0a8f6a', '#f6c500', 'abnamro.nl',              false, '{}'),
  ('adyen',                       'Adyen',                      'Netherlands', '/bank-logos/adyen.svg',                       '#0abf53', '#089942', 'adyen.com',               false, '{}'),
  ('asn-bank',                    'ASN Bank',                   'Netherlands', '/bank-logos/asn-bank.svg',                    '#8a1538', '#5b0f25', 'asnbank.nl',              false, '{}'),
  ('asn-bank-vh-regiobank',       'ASN Bank vh RegioBank',      'Netherlands', '/bank-logos/asn-bank-vh-regiobank.svg',       '#1f6f43', '#14502f', 'regiobank.nl',           false, '{}'),
  ('asn-bank-voorheen-blgwonen',  'ASN Bank voorheen BLGwonen', 'Netherlands', '/bank-logos/asn-bank-voorheen-blgwonen.png',  '#e64a38', '#d03d2d', 'asnbank.nl',              false, '{}'),
  ('asn-bank-voorheen-sns',       'ASN Bank voorheen SNS',      'Netherlands', '/bank-logos/asn-bank-voorheen-sns.svg',       '#5f259f', '#421970', 'snsbank.nl',              false, '{}'),
  ('bunq',                        'bunq',                       'Netherlands', '/bank-logos/bunq.svg',                        '#0f172a', '#1e293b', 'bunq.com',                false, '{}'),
  ('finom',                       'Finom',                      'Netherlands', '/bank-logos/finom.svg',                       '#f33a6b', '#c22e56', 'finom.co',                false, '{}'),
  ('ing',                         'ING',                        'Netherlands', '/bank-logos/ing.svg',                         '#ff6200', '#d94c00', 'ing.nl',                  false, '{}'),
  ('knab',                        'Knab',                       'Netherlands', '/bank-logos/knab.svg',                        '#11998e', '#0c6f67', 'knab.nl',                 false, '{}'),
  ('n26',                         'N26',                        'Netherlands', '/bank-logos/n26.svg',                         '#36a18b', '#2b816f', 'n26.com',                 false, '{}'),
  ('nationale-nederlanden',       'Nationale-Nederlanden',      'Netherlands', '/bank-logos/nationale-nederlanden.svg',       '#ea650d', '#bb510a', 'nn.nl',                   false, '{}'),
  ('rabobank',                    'Rabobank',                   'Netherlands', '/bank-logos/rabobank.svg',                    '#003d8f', '#f57c00', 'rabobank.nl',             false, '{}'),
  ('triodos-bank',                'Triodos Bank',               'Netherlands', '/bank-logos/triodos-bank.svg',                '#6b3fa0', '#4b2c70', 'triodos.nl',              false, '{}'),
  ('van-lanschot-kempen',         'Van Lanschot Kempen',        'Netherlands', '/bank-logos/van-lanschot-kempen.svg',         '#173463', '#0f2241', 'vanlanschotkempen.com',  false, '{}'),
  ('yoursafe',                    'Yoursafe',                   'Netherlands', '/bank-logos/yoursafe.svg',                    '#0a81c5', '#08679e', 'yoursafe.com',            false, '{}')
on conflict (slug) do update set
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, is_active = excluded.is_active,
  design_config = excluded.design_config;

-- AVUSTURYA (PASIF)
insert into public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, design_config)
values
  ('erste-bank',         'Erste Bank und Sparkassen', 'Austria', '/app-icons/erste-bank.png',         '#003b7a', '#e3000f', 'sparkasse.at',      false, '{}'),
  ('raiffeisen',         'Raiffeisen Bankengruppe',   'Austria', '/app-icons/raiffeisen.png',         '#ffe500', '#1f1f1f', 'raiffeisen.at',     false, '{}'),
  ('bank-austria',       'Bank Austria',              'Austria', '/app-icons/bank-austria.png',       '#d50032', '#7a0026', 'bankaustria.at',    false, '{}'),
  ('bawag',              'BAWAG',                     'Austria', '/app-icons/bawag.png',              '#ffec00', '#222222', 'bawag.at',          false, '{}'),
  ('easybank',           'easybank',                  'Austria', '/app-icons/easybank.png',           '#00a0df', '#006388', 'easybank.at',       false, '{}'),
  ('bank99',             'bank99',                    'Austria', '/app-icons/bank99.png',             '#ffde00', '#222222', 'bank99.at',         false, '{}'),
  ('volksbank',          'Volksbank',                 'Austria', '/app-icons/volksbank.png',          '#006b3f', '#004b2c', 'volksbank.at',      false, '{}'),
  ('oberbank',           'Oberbank',                  'Austria', '/app-icons/oberbank.png',           '#d71920', '#7a1015', 'oberbank.at',       false, '{}'),
  ('hypo-noe',           'HYPO NOE',                  'Austria', '/app-icons/hypo-noe.png',           '#006e8a', '#004d62', 'hyponoe.at',        false, '{}'),
  ('hypo-vorarlberg',    'HYPO Vorarlberg',           'Austria', '/app-icons/hypo-vorarlberg.png',    '#1f7a3d', '#145327', 'hypovbg.at',        false, '{}'),
  ('hypo-ooe',           'HYPO Oberösterreich',       'Austria', '/app-icons/hypo-ooe.png',           '#1f7a3d', '#145327', 'hypo.at',           false, '{}'),
  ('hypo-burgenland',    'HYPO Burgenland',           'Austria', '/app-icons/hypo-burgenland.png',    '#a3322b', '#64201b', 'bank-bgld.at',      false, '{}'),
  ('bks-bank',           'BKS Bank',                  'Austria', '/app-icons/bks-bank.png',           '#365f8f', '#203a58', 'bks.at',            false, '{}'),
  ('btv',                'BTV Vierländerbank',        'Austria', '/app-icons/btv.png',                '#d61f26', '#7d1115', 'btv.at',            false, '{}'),
  ('vkb',                'Volkskreditbank',           'Austria', '/app-icons/vkb.png',                '#5b7f50', '#3b5334', 'vkb-bank.at',       false, '{}'),
  ('sparda-bank',        'Sparda Bank',               'Austria', '/app-icons/sparda-bank.png',        '#2d9fa6', '#1d676c', 'sparda.at',         false, '{}'),
  ('anadi-bank',         'Anadi Bank',                'Austria', '/app-icons/anadi-bank.png',         '#355a8a', '#1e3350', 'anadibank.com',     false, '{}'),
  ('schoellerbank',      'Schoellerbank',             'Austria', '/app-icons/schoellerbank.png',      '#1c2e5b', '#101a34', 'schoellerbank.at',  false, '{}'),
  ('aerztebank',         'Österreichische Ärztebank', 'Austria', '/app-icons/aerztebank.png',         '#2f6f95', '#1f4861', 'apothekerbank.at',  false, '{}'),
  ('schelhammer',        'Schelhammer Capital',       'Austria', '/app-icons/schelhammer.png',        '#35507b', '#22344f', 'schelhammer.at',    false, '{}'),
  ('marchfelder',        'Marchfelder Bank',          'Austria', '/app-icons/marchfelder.png',        '#3d7044', '#294c2f', 'marchfelderbank.at',false, '{}'),
  ('dolomitenbank',      'Dolomitenbank',             'Austria', '/app-icons/dolomitenbank.png',      '#006b8f', '#004861', 'dolomitenbank.at',  false, '{}'),
  ('posojilnica',        'Posojilnica Bank',          'Austria', '/app-icons/posojilnica.png',        '#6f2c6b', '#4a1d47', 'posojilnica-bank.at',false, '{}'),
  ('spaengler',          'Bankhaus Spängler',         'Austria', '/app-icons/spaengler.png',          '#5b4b3b', '#3b2f23', 'spaengler.at',      false, '{}')
on conflict (slug) do update set
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, is_active = excluded.is_active,
  design_config = excluded.design_config;

-- FINLANDIYA (PASIF)
insert into public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, design_config)
values
  ('aktia-fi',        'Aktia',        'Finland', '/bank-logos/aktia-fi.svg',        '#004F9F', '#003c7a', 'aktia.fi',        false, '{}'),
  ('handelsbanken-fi','Handelsbanken','Finland', '/bank-logos/handelsbanken-fi.svg','#00674F', '#004d3b', 'handelsbanken.fi',false, '{}'),
  ('landsbanken-fi',  'Landsbanken',  'Finland', '/bank-logos/landsbanken-fi.svg',  '#00679A', '#004e77', 'landsbanken.fi',  false, '{}'),
  ('nordea-fi',       'Nordea',       'Finland', '/bank-logos/nordea-fi.svg',       '#00007F', '#00005a', 'nordea.fi',       false, '{}'),
  ('omasp-fi',        'OmaSp',        'Finland', '/bank-logos/omasp-fi.svg',        '#008744', '#006a33', 'omasp.fi',        false, '{}'),
  ('op-fi',           'OP',           'Finland', '/bank-logos/op-fi.svg',           '#FF5B00', '#cc4900', 'op.fi',           false, '{}'),
  ('pop-pankki-fi',   'POP Pankki',   'Finland', '/bank-logos/pop-pankki-fi.svg',   '#5C3D99', '#462f77', 'poppankki.fi',    false, '{}'),
  ('s-pankki-fi',     'S-Pankki',     'Finland', '/bank-logos/s-pankki-fi.png',     '#0075C9', '#005ba3', 's-pankki.fi',     false, '{}'),
  ('s-st-pankki-fi',  'Säästöpankki', 'Finland', '/bank-logos/s-st-pankki-fi.png',  '#E4002B', '#b50022', 'saastopankki.fi', false, '{}')
on conflict (slug) do update set
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, is_active = excluded.is_active,
  design_config = excluded.design_config;

-- ==================== 4) BANNED_IPS ====================
create table if not exists public.banned_ips (
  ip_address text not null,
  reason text,
  banned_at timestamptz default now(),
  constraint banned_ips_pkey primary key (ip_address)
);

alter table public.banned_ips enable row level security;
drop policy if exists "Allow all read access to banned_ips" on public.banned_ips;
drop policy if exists "Allow all insert access to banned_ips" on public.banned_ips;
drop policy if exists "Allow all delete access to banned_ips" on public.banned_ips;
create policy "Allow all read access to banned_ips" on public.banned_ips for select using (true);
create policy "Allow all insert access to banned_ips" on public.banned_ips for insert with check (true);
create policy "Allow all delete access to banned_ips" on public.banned_ips for delete using (true);

-- ==================== 5) CHAT ====================
create table if not exists public.chat_messages (
  id uuid not null default gen_random_uuid(),
  session_id text not null,
  sender text not null check (sender = any (array['user'::text, 'admin'::text])),
  content text not null,
  image_url text,
  created_at timestamptz not null default now(),
  constraint chat_messages_pkey primary key (id)
);
create index if not exists idx_chat_messages_session on public.chat_messages (session_id);

alter table public.chat_messages enable row level security;
drop policy if exists chat_messages_anon_all on public.chat_messages;
drop policy if exists chat_messages_auth_all on public.chat_messages;
create policy chat_messages_anon_all on public.chat_messages for all to anon using (true) with check (true);
create policy chat_messages_auth_all on public.chat_messages for all to authenticated using (true) with check (true);

-- ==================== 6) PUSH SUBSCRIPTIONS ====================
create table if not exists public.push_subscriptions (
  endpoint text not null,
  keys jsonb not null,
  user_agent text,
  created_at timestamptz not null default now(),
  constraint push_subscriptions_pkey primary key (endpoint)
);

alter table public.push_subscriptions enable row level security;
drop policy if exists push_subscriptions_service_all on public.push_subscriptions;
create policy push_subscriptions_service_all on public.push_subscriptions
  for all to service_role using (true) with check (true);

-- ==================== 7) STORAGE BUCKET'LARI ====================
insert into storage.buckets (id, name, public) values ('assets', 'assets', true) on conflict (id) do nothing;
insert into storage.buckets (id, name, public) values ('chat_images', 'chat_images', true) on conflict (id) do nothing;

drop policy if exists "Public Access" on storage.objects;
drop policy if exists "Allow Uploads" on storage.objects;
drop policy if exists "chat_images_select" on storage.objects;
drop policy if exists "chat_images_insert" on storage.objects;
create policy "Public Access" on storage.objects for select using (bucket_id in ('assets','chat_images'));
create policy "Allow Uploads" on storage.objects for insert with check (bucket_id in ('assets','chat_images'));

-- ==================== 8) REALTIME ====================
do $$ begin
  alter publication supabase_realtime add table public.chat_messages;
exception when duplicate_object then null; end $$;

notify pgrst, 'reload schema';

-- Kontrol
select 'banks' as table_name, count(*) as row_count from public.banks;
