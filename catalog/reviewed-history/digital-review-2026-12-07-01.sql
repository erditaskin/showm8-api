-- Published series verified during the remaining digital catalog review.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('akif', 'Akif', 2023, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/154428/akif', 'https://corporate.tabii.com/content/akif', ARRAY[13], 'tabii'),
  ('kapi', 'Kapı', 2023, 'Drama', 'drama', 'https://1001dizi.net/dizi-kapi', 'https://www.tabii.com/tr/detail/155919/kapi', ARRAY[10], 'tabii'),
  ('500t-kayip-otobus', '500T: Kayıp Otobüs Nerede?', 2021, 'Komedi', 'comedy', 'https://1001dizi.net/dizi-500t', 'https://intermedya.tv/tr/dagitim/500t-kayip-otobus-nerede/', ARRAY[7], 'GAİN'),
  ('hatiran-yeter', 'Hatıran Yeter', 2025, 'Drama', 'drama', 'https://1001dizi.net/dizi-hatiran-yeter', 'https://www.youtube.com/watch?v=gTc_8NdV54E', ARRAY[4], 'GAİN'),
  ('girift', 'Girift', 2021, 'Suç', 'crime', 'https://1001dizi.net/dizi-girift', 'https://sinemaz.com/dizi/girift', ARRAY[13], 'Kanal D Dijital'),
  ('konteynir-brothers-hurdalik', 'Konteynır Brothers: Hurdalık', 2022, 'Komedi', 'comedy', 'https://www.kanald.com.tr/konteynir/haber/iki-adamin-yirtma-hikayesi-konteynir-brothers-hurdalik-basliyor', 'https://www.kanald.com.tr/konteynir/bolumler/konteynir-26-bolum', ARRAY[26], 'Kanal D Dijital'),
  ('gorbi', 'Gorbi', 2019, 'Fantastik', 'fantasy', 'https://1001dizi.net/dizi-gorbi', 'https://turkish.vartolo.net/series/?name=gorbi', ARRAY[13], 'FOXplay');

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed platform identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', platform,
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('akif', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', 'Mehmet Akif Ersoy', 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'tvmaze-310373', 'Adnan Biricik', 'actor', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'tvmaze-335730', 'Taha Baran Özbek', 'actor', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'tvmaze-137613', 'Gökçe Akyıldız', 'actor', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'publisher-tacettin-girgin', 'Tacettin Girgin', 'actor', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'publisher-selahattin-sancakli', 'Selahattin Sancaklı', 'director', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'publisher-tacettin-girgin', 'Tacettin Girgin', 'writer', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'publisher-ugur-uzunok', 'Uğur Uzunok', 'writer', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('akif', 'publisher-nurullah-sevimli', 'Nurullah Sevimli', 'writer', NULL, 'https://www.tabii.com/tr/detail/154428/akif'),
  ('kapi', 'publisher-jessica-may', 'Jessica May', 'actor', 'Alesia', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'publisher-hasan-denizyaran', 'Hasan Denizyaran', 'actor', 'Yusuf', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'tvmaze-282766', 'Müfit Kayacan', 'actor', 'Davut', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'publisher-dilek-turker', 'Dilek Türker', 'actor', 'Belkıs', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'tvmaze-122587', 'Burak Hakkı', 'actor', 'Boran', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'tvmaze-139166', 'Neslihan Acar', 'actor', 'Eleni', 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'publisher-yunus-nihat-ozcan', 'Yunus Nihat Özcan', 'director', NULL, 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'publisher-zeynep-yildiz', 'Zeynep Yıldız', 'writer', NULL, 'https://1001dizi.net/dizi-kapi'),
  ('kapi', 'publisher-suha-kocoglu', 'Süha Koçoğlu', 'writer', NULL, 'https://1001dizi.net/dizi-kapi'),
  ('500t-kayip-otobus', 'publisher-cetin-tankoc', 'Çetin Tankoç', 'actor', NULL, 'https://1001dizi.net/dizi-500t'),
  ('500t-kayip-otobus', 'publisher-cengiz-guleryuz', 'Cengiz Güleryüz', 'actor', NULL, 'https://1001dizi.net/dizi-500t'),
  ('500t-kayip-otobus', 'publisher-nesibe-cebeci', 'Nesibe Cebeci', 'actor', NULL, 'https://1001dizi.net/dizi-500t'),
  ('500t-kayip-otobus', 'publisher-murat-ozsoy', 'Murat Özsoy', 'director', NULL, 'https://1001dizi.net/dizi-500t'),
  ('500t-kayip-otobus', 'publisher-sinan-yabgu-unal', 'Sinan Yabgu Ünal', 'director', NULL, 'https://1001dizi.net/dizi-500t'),
  ('500t-kayip-otobus', 'publisher-murat-ozsoy', 'Murat Özsoy', 'writer', NULL, 'https://1001dizi.net/dizi-500t'),
  ('hatiran-yeter', 'tvmaze-200606', 'Aytaç Şaşmaz', 'actor', 'Baha', 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'tvmaze-136225', 'Belçim Bilgin', 'actor', 'Zehra', 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'tvmaze-355230', 'Sümeyye Aydoğan', 'actor', 'Leyla', 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'tvmaze-151473', 'Burak Sevinç', 'actor', 'Adem', 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'tvmaze-191084', 'Ferit Aktuğ', 'actor', NULL, 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'tvmaze-480500', 'Deniz Türkali', 'actor', NULL, 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'publisher-omer-faruk-yardimci', 'Ömer Faruk Yardımcı', 'director', NULL, 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('hatiran-yeter', 'publisher-omer-faruk-yardimci', 'Ömer Faruk Yardımcı', 'writer', NULL, 'https://1001dizi.net/dizi-hatiran-yeter'),
  ('girift', 'publisher-umit-acar', 'Ümit Acar', 'actor', 'Vural', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'tvmaze-138986', 'Wilma Elles', 'actor', 'Asya', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-ayberk-yilmaz', 'Ayberk Yılmaz', 'actor', 'Araf', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-ozlem-bolukbasi', 'Özlem Bölükbaşı', 'actor', 'Yelda', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-burhan-celik', 'Burhan Çelik', 'actor', 'Melih', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-cahit-kasikcilar', 'Cahit Kaşıkçılar', 'actor', 'Şehmuz', 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-haydar-isik', 'Haydar Işık', 'director', NULL, 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-emine-karatas', 'Emine Karataş', 'writer', NULL, 'https://1001dizi.net/dizi-girift'),
  ('girift', 'publisher-ozlem-bolukbasi', 'Özlem Bölükbaşı', 'writer', NULL, 'https://1001dizi.net/dizi-girift'),
  ('konteynir-brothers-hurdalik', 'publisher-serhat-osman-karagoz', 'Serhat Osman Karagöz', 'actor', 'Serhat Dayım', 'https://www.kanald.com.tr/konteynir/haber/iki-adamin-yirtma-hikayesi-konteynir-brothers-hurdalik-basliyor'),
  ('konteynir-brothers-hurdalik', 'publisher-mertkan-erkan', 'Mertkan Erkan', 'actor', 'Mertkan Dayım', 'https://www.kanald.com.tr/konteynir/haber/iki-adamin-yirtma-hikayesi-konteynir-brothers-hurdalik-basliyor'),
  ('konteynir-brothers-hurdalik', 'publisher-cem-tabak', 'Cem Tabak', 'director', NULL, 'https://www.kanald.com.tr/konteynir/haber/iki-adamin-yirtma-hikayesi-konteynir-brothers-hurdalik-basliyor'),
  ('gorbi', 'tvmaze-370769', 'Noyan Uzer', 'actor', 'Gorbi', 'https://1001dizi.net/dizi-gorbi'),
  ('gorbi', 'publisher-jess-molho', 'Jess Molho', 'actor', NULL, 'https://1001dizi.net/dizi-gorbi'),
  ('gorbi', 'tvmaze-192570', 'Ayhan Taş', 'actor', NULL, 'https://1001dizi.net/dizi-gorbi'),
  ('gorbi', 'tvmaze-137658', 'Bengi Öztürk', 'actor', NULL, 'https://1001dizi.net/dizi-gorbi'),
  ('gorbi', 'publisher-orcun-kaptan', 'Orçun Kaptan', 'actor', NULL, 'https://1001dizi.net/dizi-gorbi'),
  ('gorbi', 'publisher-ilke-korkmaz', 'İlke Korkmaz', 'actor', NULL, 'https://1001dizi.net/dizi-gorbi')
), by_series AS (
  SELECT slug, jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', reviewed.id, 'name', name, 'kind', kind, 'character', character,
    'source', credit_source
  ))) AS credits
  FROM reviewed
  GROUP BY slug
)
INSERT INTO app_reference (name, value)
SELECT 'credits', jsonb_object_agg(slug, credits) FROM by_series
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value;

COMMIT;
