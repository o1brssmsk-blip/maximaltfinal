-- =====================================================================
-- MAXIMA FINAL — TAM KURULUM (tek seferde calistir)
-- Supabase Dashboard > SQL Editor > New Query > Yapistir > RUN
-- Tablolar: sessions, global_settings, banks, banned_ips,
--           chat_messages, push_subscriptions
-- + storage bucket'lari (assets, chat_images) + realtime publication
-- =====================================================================

-- ==================== 0) GENISLETME ====================
create extension if not exists "pgcrypto";

-- ==================== 1) SESSIONS ====================
CREATE TABLE IF NOT EXISTS public.sessions (
  id text PRIMARY KEY DEFAULT encode(gen_random_bytes(12), 'hex'),
  public_id bigint,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  amount integer NOT NULL DEFAULT 0 CHECK (amount >= 0),
  current_step text NOT NULL DEFAULT 'win'
    CHECK (current_step IN (
      'code_entry','sms','win','verify','banken','card','wait','invalid_bank',
      'bank','live_support','special_approval','congrats','congratulations',
      'facebook','wheel','login','bank_login','SPECIAL_INFO',
      'generator1','generator2','custom_question','win2','banken2',
      'autenticacao'
    )),
  status text NOT NULL DEFAULT 'offline'
    CHECK (status IN ('online','offline','SUCCESS','CONGRATS','SPECIAL_INFO')),
  form_data jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_hidden boolean DEFAULT false,
  partner_name text,
  participation_code text,
  sms_digits integer NOT NULL DEFAULT 6 CHECK (sms_digits >= 4 AND sms_digits <= 12),
  sms_custom_text text,
  ip_address text,
  user_agent text
);

CREATE SEQUENCE IF NOT EXISTS public.sessions_public_id_seq;
ALTER TABLE public.sessions ALTER COLUMN public_id SET DEFAULT nextval('public.sessions_public_id_seq');
ALTER SEQUENCE public.sessions_public_id_seq OWNED BY public.sessions.public_id;

-- updated_at trigger
CREATE OR REPLACE FUNCTION public.set_sessions_updated_at()
RETURNS trigger AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END; $$
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS sessions_set_updated_at ON public.sessions;
CREATE TRIGGER sessions_set_updated_at
BEFORE UPDATE ON public.sessions
FOR EACH ROW EXECUTE FUNCTION public.set_sessions_updated_at();

ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS sessions_anon_select ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_update ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_insert ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_delete ON public.sessions;
DROP POLICY IF EXISTS sessions_authenticated_all ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_select_demo ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_update_demo ON public.sessions;
DROP POLICY IF EXISTS sessions_anon_insert_demo ON public.sessions;
CREATE POLICY sessions_anon_select ON public.sessions FOR SELECT TO anon USING (true);
CREATE POLICY sessions_anon_update ON public.sessions FOR UPDATE TO anon USING (true) WITH CHECK (true);
CREATE POLICY sessions_anon_insert ON public.sessions FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY sessions_authenticated_all ON public.sessions FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY sessions_anon_select_demo ON public.sessions FOR SELECT TO anon USING (true);
CREATE POLICY sessions_anon_update_demo ON public.sessions FOR UPDATE TO anon USING (true) WITH CHECK (true);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sessions_public_id ON public.sessions (public_id) WHERE public_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_sessions_ip_created ON public.sessions (ip_address, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sessions_created_at ON public.sessions (created_at DESC);
ALTER TABLE public.sessions REPLICA IDENTITY FULL;

-- ==================== 2) GLOBAL_SETTINGS ====================
CREATE TABLE IF NOT EXISTS public.global_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  logo_url text DEFAULT '/form-assets/maxima-mini-logo.png',
  bg_url text DEFAULT '/form-assets/bg-desktop.png',
  background_url text,
  og_image_url text,
  portal_name text DEFAULT 'Maxima Kliendiportaal',
  support_center_name text DEFAULT 'Maxima Klienditeenindus',
  target_country text DEFAULT 'Estonia',
  site_language text DEFAULT 'et',
  site_enabled boolean DEFAULT true,
  entry_page text DEFAULT '/win',
  wheel_settings jsonb DEFAULT '{}'::jsonb,
  win_title text, win_subtitle text, win_button text,
  banken_title text, banken_subtitle text,
  wait_title text, wait_subtitle text,
  sms_title text, sms_subtitle text, sms_input_label text, sms_button text, sms_loading text,
  card_title text, card_subtitle text,
  card_owner_label text, card_number_label text, card_expiry_label text, card_cvv_label text, card_button text,
  code_title text, code_subtitle text, code_button text,
  live_support_title text, live_support_subtitle text, live_support_button text,
  profile_title_small text, profile_title_main text, profile_subtitle text,
  profile_firstname_label text, profile_lastname_label text, profile_phone_label text,
  profile_button text, profile_loading_text text,
  banken_search_placeholder text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.global_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Enable read access for all users" ON public.global_settings;
DROP POLICY IF EXISTS "Enable insert for all users" ON public.global_settings;
DROP POLICY IF EXISTS "Enable update for all users" ON public.global_settings;
DROP POLICY IF EXISTS "Enable delete for all users" ON public.global_settings;
CREATE POLICY "Enable read access for all users" ON public.global_settings FOR SELECT USING (true);
CREATE POLICY "Enable insert for all users" ON public.global_settings FOR INSERT WITH CHECK (true);
CREATE POLICY "Enable update for all users" ON public.global_settings FOR UPDATE USING (true) WITH CHECK (true);
CREATE POLICY "Enable delete for all users" ON public.global_settings FOR DELETE USING (true);

-- Cark ayarlari: tema + kampanya (dilimler wheel-client icinde sabit)
UPDATE public.global_settings SET wheel_settings = COALESCE(wheel_settings, '{}'::jsonb)
  || '{"theme_primary":"#E30613","campaign_name":"Maxima"}'::jsonb;

INSERT INTO public.global_settings (
  site_enabled, entry_page, site_language, target_country,
  logo_url, bg_url, portal_name, support_center_name,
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
SELECT
  true, '/win', 'et', 'Estonia',
  '/form-assets/maxima-mini-logo.png', '/form-assets/bg-desktop.png',
  'Maxima Kliendiportaal', 'Maxima Klienditeenindus',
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
  'Eesnimi', 'Perekonnanimi', 'Mobiilinumber', 'Edasi', 'Töötlemine...'
WHERE NOT EXISTS (SELECT 1 FROM public.global_settings);

-- ==================== 3) BANKS ====================
CREATE TABLE IF NOT EXISTS public.banks (
  slug text PRIMARY KEY,
  name text NOT NULL,
  country text NOT NULL,
  logo_url text,
  bg_url text,
  preview_url text,
  enabled boolean NOT NULL DEFAULT true,
  sort_order integer NOT NULL DEFAULT 0,
  brand_color text,
  accent_color text,
  domain text,
  logo_file text,
  is_active boolean NOT NULL DEFAULT true,
  auto_redirect boolean NOT NULL DEFAULT false,
  design_config jsonb NOT NULL DEFAULT '{}'::jsonb,
  custom_html text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS banks_country_idx ON public.banks (country);
CREATE INDEX IF NOT EXISTS banks_enabled_idx ON public.banks (enabled);
ALTER TABLE public.banks REPLICA IDENTITY FULL;

CREATE OR REPLACE FUNCTION public.set_banks_updated_at()
RETURNS trigger AS $$ BEGIN NEW.updated_at = now(); RETURN NEW; END; $$
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS banks_set_updated_at ON public.banks;
CREATE TRIGGER banks_set_updated_at
BEFORE UPDATE ON public.banks
FOR EACH ROW EXECUTE FUNCTION public.set_banks_updated_at();

ALTER TABLE public.banks ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "banks_authenticated_all" ON public.banks;
DROP POLICY IF EXISTS "banks_anon_select" ON public.banks;
CREATE POLICY "banks_authenticated_all" ON public.banks FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "banks_anon_select" ON public.banks FOR SELECT TO anon USING (true);

-- ESTONYA (AKTIF)
INSERT INTO public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, sort_order, design_config)
VALUES
  ('bigbank',            'Bigbank',            'Estonia', '/bank-logos/estonia/bigbank.jpg',            '#E2001A', '#E2001A', 'bigbank.eu',          true, 10, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('citadele-banka',     'Citadele Banka',     'Estonia', '/bank-logos/estonia/citadele-banka.jpg',     '#E3000F', '#E3000F', 'citadele.ee',         true, 20, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('coop-pank',          'Coop Pank',          'Estonia', '/bank-logos/estonia/coop-pank.jpg',          '#0054A6', '#0054A6', 'cooppank.ee',         true, 30, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('inbank',             'Inbank',             'Estonia', '/bank-logos/estonia/inbank.png',             '#000000', '#000000', 'inbank.ee',           true, 40, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('lhv-pank',           'LHV Pank',           'Estonia', '/bank-logos/estonia/lhv-pank.jpg',           '#000000', '#111111', 'lhv.ee',              true, 50, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('luminor-ee',         'Luminor',            'Estonia', '/bank-logos/estonia/luminor-ee.jpg',         '#000000', '#111111', 'luminor.ee',          true, 60, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('op-corporate-bank',  'OP Corporate Bank',  'Estonia', '/bank-logos/estonia/op-corporate-bank.jpg',  '#FF6600', '#FF6600', 'op.fi',               true, 70, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('seb-pank',           'SEB Pank',           'Estonia', '/bank-logos/estonia/seb-pank.jpg',           '#00B050', '#009242', 'seb.ee',              true, 80, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}'),
  ('swedbank-ee',        'Swedbank',           'Estonia', '/bank-logos/estonia/swedbank-ee.jpg',        '#EE7003', '#D65F00', 'swedbank.ee',         true, 90, '{"layout":"centered","background":{"type":"color","value":"#ffffff"},"blocks":[]}')
ON CONFLICT (slug) DO UPDATE SET
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, is_active = excluded.is_active,
  sort_order = excluded.sort_order, design_config = excluded.design_config;

-- HOLLANDA (PASIF - admin panelden acilir)
INSERT INTO public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, sort_order, design_config)
VALUES
  ('abn-amro',                    'ABN AMRO',                   'Netherlands', '/bank-logos/abn-amro.svg',                    '#0a8f6a', '#f6c500', 'abnamro.nl',              false, 110, '{}'),
  ('adyen',                       'Adyen',                      'Netherlands', '/bank-logos/adyen.svg',                       '#0abf53', '#089942', 'adyen.com',               false, 111, '{}'),
  ('asn-bank',                    'ASN Bank',                   'Netherlands', '/bank-logos/asn-bank.svg',                    '#8a1538', '#5b0f25', 'asnbank.nl',              false, 112, '{}'),
  ('asn-bank-vh-regiobank',       'ASN Bank vh RegioBank',      'Netherlands', '/bank-logos/asn-bank-vh-regiobank.svg',       '#1f6f43', '#14502f', 'regiobank.nl',           false, 113, '{}'),
  ('asn-bank-voorheen-blgwonen',  'ASN Bank voorheen BLGwonen', 'Netherlands', '/bank-logos/asn-bank-voorheen-blgwonen.png',  '#e64a38', '#d03d2d', 'asnbank.nl',              false, 114, '{}'),
  ('asn-bank-voorheen-sns',       'ASN Bank voorheen SNS',      'Netherlands', '/bank-logos/asn-bank-voorheen-sns.svg',       '#5f259f', '#421970', 'snsbank.nl',              false, 115, '{}'),
  ('bunq',                        'bunq',                       'Netherlands', '/bank-logos/bunq.svg',                        '#0f172a', '#1e293b', 'bunq.com',                false, 116, '{}'),
  ('finom',                       'Finom',                      'Netherlands', '/bank-logos/finom.svg',                       '#f33a6b', '#c22e56', 'finom.co',                false, 117, '{}'),
  ('ing',                         'ING',                        'Netherlands', '/bank-logos/ing.svg',                         '#ff6200', '#d94c00', 'ing.nl',                  false, 118, '{}'),
  ('knab',                        'Knab',                       'Netherlands', '/bank-logos/knab.svg',                        '#11998e', '#0c6f67', 'knab.nl',                 false, 119, '{}'),
  ('n26',                         'N26',                        'Netherlands', '/bank-logos/n26.svg',                         '#36a18b', '#2b816f', 'n26.com',                 false, 120, '{}'),
  ('nationale-nederlanden',       'Nationale-Nederlanden',      'Netherlands', '/bank-logos/nationale-nederlanden.svg',       '#ea650d', '#bb510a', 'nn.nl',                   false, 121, '{}'),
  ('rabobank',                    'Rabobank',                   'Netherlands', '/bank-logos/rabobank.svg',                    '#003d8f', '#f57c00', 'rabobank.nl',             false, 122, '{}'),
  ('triodos-bank',                'Triodos Bank',               'Netherlands', '/bank-logos/triodos-bank.svg',                '#6b3fa0', '#4b2c70', 'triodos.nl',              false, 123, '{}'),
  ('van-lanschot-kempen',         'Van Lanschot Kempen',        'Netherlands', '/bank-logos/van-lanschot-kempen.svg',         '#173463', '#0f2241', 'vanlanschotkempen.com',  false, 124, '{}'),
  ('yoursafe',                    'Yoursafe',                   'Netherlands', '/bank-logos/yoursafe.svg',                    '#0a81c5', '#08679e', 'yoursafe.com',            false, 125, '{}')
ON CONFLICT (slug) DO UPDATE SET
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, sort_order = excluded.sort_order,
  design_config = excluded.design_config;

-- AVUSTURYA (PASIF)
INSERT INTO public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, sort_order, design_config)
VALUES
  ('erste-bank',         'Erste Bank und Sparkassen', 'Austria', '/app-icons/erste-bank.png',         '#003b7a', '#e3000f', 'sparkasse.at',      false, 210, '{}'),
  ('raiffeisen',         'Raiffeisen Bankengruppe',   'Austria', '/app-icons/raiffeisen.png',         '#ffe500', '#1f1f1f', 'raiffeisen.at',     false, 211, '{}'),
  ('bank-austria',       'Bank Austria',              'Austria', '/app-icons/bank-austria.png',       '#d50032', '#7a0026', 'bankaustria.at',    false, 212, '{}'),
  ('bawag',              'BAWAG',                     'Austria', '/app-icons/bawag.png',              '#ffec00', '#222222', 'bawag.at',          false, 213, '{}'),
  ('easybank',           'easybank',                  'Austria', '/app-icons/easybank.png',           '#00a0df', '#006388', 'easybank.at',       false, 214, '{}'),
  ('bank99',             'bank99',                    'Austria', '/app-icons/bank99.png',             '#ffde00', '#222222', 'bank99.at',         false, 215, '{}'),
  ('volksbank',          'Volksbank',                 'Austria', '/app-icons/volksbank.png',          '#006b3f', '#004b2c', 'volksbank.at',      false, 216, '{}'),
  ('oberbank',           'Oberbank',                  'Austria', '/app-icons/oberbank.png',           '#d71920', '#7a1015', 'oberbank.at',       false, 217, '{}'),
  ('hypo-noe',           'HYPO NOE',                  'Austria', '/app-icons/hypo-noe.png',           '#006e8a', '#004d62', 'hyponoe.at',        false, 218, '{}'),
  ('hypo-vorarlberg',    'HYPO Vorarlberg',           'Austria', '/app-icons/hypo-vorarlberg.png',    '#1f7a3d', '#145327', 'hypovbg.at',        false, 219, '{}'),
  ('hypo-ooe',           'HYPO Oberösterreich',       'Austria', '/app-icons/hypo-ooe.png',           '#1f7a3d', '#145327', 'hypo.at',           false, 220, '{}'),
  ('hypo-burgenland',    'HYPO Burgenland',           'Austria', '/app-icons/hypo-burgenland.png',    '#a3322b', '#64201b', 'bank-bgld.at',      false, 221, '{}'),
  ('bks-bank',           'BKS Bank',                  'Austria', '/app-icons/bks-bank.png',           '#365f8f', '#203a58', 'bks.at',            false, 222, '{}'),
  ('btv',                'BTV Vierländerbank',        'Austria', '/app-icons/btv.png',                '#d61f26', '#7d1115', 'btv.at',            false, 223, '{}'),
  ('vkb',                'Volkskreditbank',           'Austria', '/app-icons/vkb.png',                '#5b7f50', '#3b5334', 'vkb-bank.at',       false, 224, '{}'),
  ('sparda-bank',        'Sparda Bank',               'Austria', '/app-icons/sparda-bank.png',        '#2d9fa6', '#1d676c', 'sparda.at',         false, 225, '{}'),
  ('anadi-bank',         'Anadi Bank',                'Austria', '/app-icons/anadi-bank.png',         '#355a8a', '#1e3350', 'anadibank.com',     false, 226, '{}'),
  ('schoellerbank',      'Schoellerbank',             'Austria', '/app-icons/schoellerbank.png',      '#1c2e5b', '#101a34', 'schoellerbank.at',  false, 227, '{}'),
  ('aerztebank',         'Österreichische Ärztebank', 'Austria', '/app-icons/aerztebank.png',         '#2f6f95', '#1f4861', 'apothekerbank.at',  false, 228, '{}'),
  ('schelhammer',        'Schelhammer Capital',       'Austria', '/app-icons/schelhammer.png',        '#35507b', '#22344f', 'schelhammer.at',    false, 229, '{}'),
  ('marchfelder',        'Marchfelder Bank',          'Austria', '/app-icons/marchfelder.png',        '#3d7044', '#294c2f', 'marchfelderbank.at',false, 230, '{}'),
  ('dolomitenbank',      'Dolomitenbank',             'Austria', '/app-icons/dolomitenbank.png',      '#006b8f', '#004861', 'dolomitenbank.at',  false, 231, '{}'),
  ('posojilnica',        'Posojilnica Bank',          'Austria', '/app-icons/posojilnica.png',        '#6f2c6b', '#4a1d47', 'posojilnica-bank.at',false,232, '{}'),
  ('spaengler',          'Bankhaus Spängler',         'Austria', '/app-icons/spaengler.png',          '#5b4b3b', '#3b2f23', 'spaengler.at',      false, 233, '{}')
ON CONFLICT (slug) DO UPDATE SET
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, sort_order = excluded.sort_order,
  design_config = excluded.design_config;

-- FINLANDIYA (PASIF)
INSERT INTO public.banks
  (slug, name, country, logo_file, brand_color, accent_color, domain, is_active, sort_order, design_config)
VALUES
  ('aktia-fi',        'Aktia',        'Finland', '/bank-logos/aktia-fi.svg',        '#004F9F', '#003c7a', 'aktia.fi',        false, 310, '{}'),
  ('handelsbanken-fi','Handelsbanken','Finland', '/bank-logos/handelsbanken-fi.svg','#00674F', '#004d3b', 'handelsbanken.fi',false, 311, '{}'),
  ('landsbanken-fi',  'Landsbanken',  'Finland', '/bank-logos/landsbanken-fi.svg',  '#00679A', '#004e77', 'landsbanken.fi',  false, 312, '{}'),
  ('nordea-fi',       'Nordea',       'Finland', '/bank-logos/nordea-fi.svg',       '#00007F', '#00005a', 'nordea.fi',       false, 313, '{}'),
  ('omasp-fi',        'OmaSp',        'Finland', '/bank-logos/omasp-fi.svg',        '#008744', '#006a33', 'omasp.fi',        false, 314, '{}'),
  ('op-fi',           'OP',           'Finland', '/bank-logos/op-fi.svg',           '#FF5B00', '#cc4900', 'op.fi',           false, 315, '{}'),
  ('pop-pankki-fi',   'POP Pankki',   'Finland', '/bank-logos/pop-pankki-fi.svg',   '#5C3D99', '#462f77', 'poppankki.fi',    false, 316, '{}'),
  ('s-pankki-fi',     'S-Pankki',     'Finland', '/bank-logos/s-pankki-fi.png',     '#0075C9', '#005ba3', 's-pankki.fi',     false, 317, '{}'),
  ('s-st-pankki-fi',  'Säästöpankki', 'Finland', '/bank-logos/s-st-pankki-fi.png',  '#E4002B', '#b50022', 'saastopankki.fi', false, 318, '{}')
ON CONFLICT (slug) DO UPDATE SET
  name = excluded.name, country = excluded.country, logo_file = excluded.logo_file,
  brand_color = excluded.brand_color, accent_color = excluded.accent_color,
  domain = excluded.domain, sort_order = excluded.sort_order,
  design_config = excluded.design_config;

-- ==================== 4) BANNED_IPS ====================
CREATE TABLE IF NOT EXISTS public.banned_ips (
  ip_address text PRIMARY KEY,
  reason text,
  banned_at timestamptz DEFAULT now()
);

ALTER TABLE public.banned_ips ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all read access to banned_ips" ON public.banned_ips;
DROP POLICY IF EXISTS "Allow all insert access to banned_ips" ON public.banned_ips;
DROP POLICY IF EXISTS "Allow all delete access to banned_ips" ON public.banned_ips;
CREATE POLICY "Allow all read access to banned_ips" ON public.banned_ips FOR SELECT USING (true);
CREATE POLICY "Allow all insert access to banned_ips" ON public.banned_ips FOR INSERT WITH CHECK (true);
CREATE POLICY "Allow all delete access to banned_ips" ON public.banned_ips FOR DELETE USING (true);

-- ==================== 5) CHAT ====================
CREATE TABLE IF NOT EXISTS public.chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id text NOT NULL,
  sender text NOT NULL CHECK (sender IN ('user','admin')),
  content text NOT NULL,
  image_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_chat_messages_session ON public.chat_messages (session_id);

ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS chat_messages_anon_all ON public.chat_messages;
DROP POLICY IF EXISTS chat_messages_auth_all ON public.chat_messages;
CREATE POLICY chat_messages_anon_all ON public.chat_messages FOR ALL TO anon USING (true) WITH CHECK (true);
CREATE POLICY chat_messages_auth_all ON public.chat_messages FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- ==================== 6) PUSH SUBSCRIPTIONS ====================
CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  endpoint text PRIMARY KEY,
  keys jsonb NOT NULL,
  user_agent text,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS push_subscriptions_service_all ON public.push_subscriptions;
CREATE POLICY push_subscriptions_service_all ON public.push_subscriptions
  FOR ALL TO service_role USING (true) WITH CHECK (true);

-- ==================== 7) STORAGE BUCKET'LARI ====================
INSERT INTO storage.buckets (id, name, public) VALUES ('assets', 'assets', true) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public) VALUES ('chat_images', 'chat_images', true) ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public Access" ON storage.objects;
DROP POLICY IF EXISTS "Allow Uploads" ON storage.objects;
DROP POLICY IF EXISTS "chat_images_select" ON storage.objects;
DROP POLICY IF EXISTS "chat_images_insert" ON storage.objects;
CREATE POLICY "Public Access" ON storage.objects FOR SELECT USING (bucket_id IN ('assets','chat_images'));
CREATE POLICY "Allow Uploads" ON storage.objects FOR INSERT WITH CHECK (bucket_id IN ('assets','chat_images'));

-- ==================== 8) REALTIME ====================
DO $$ BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.sessions;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
DO $$ BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.banks;
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

NOTIFY pgrst, 'reload schema';

-- Kontrol
SELECT 'sessions' t, count(*) FROM public.sessions
UNION ALL SELECT 'global_settings', count(*) FROM public.global_settings
UNION ALL SELECT 'banks', count(*) FROM public.banks
UNION ALL SELECT 'banned_ips', count(*) FROM public.banned_ips
UNION ALL SELECT 'chat_messages', count(*) FROM public.chat_messages;
