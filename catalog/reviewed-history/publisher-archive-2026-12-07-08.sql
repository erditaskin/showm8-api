-- Turkish series verified against the Kanal D broadcast archive.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('esir-kalpler', 'Esir Kalpler', 2006, 'Drama', 'drama', 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760', 'https://www.youtube.com/watch?v=CJGU94eHrpM', ARRAY[4], 'Kanal D'),
  ('adi-ask-olsun', 'Adı Aşk Olsun', 2004, 'Drama', 'drama', 'https://www.sinematurk.com/film/8547-adi-ask-olsun', 'https://www.kanald.com.tr/adi-ask-olsun', ARRAY[4], 'Kanal D'),
  ('ask-meydan-savasi', 'Aşk Meydan Savaşı', 2002, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi', 'https://www.kanald.com.tr/ask-meydan-savasi/bolumler/ask-meydan-savasi-ilk-bolum', ARRAY[23], 'Kanal D'),
  ('iki-arada', 'İki Arada', 2002, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8131-iki-arada', 'https://www.youtube.com/watch?v=5Monyn1GafM', ARRAY[18], 'Kanal D'),
  ('bos-gezen-ve-kalfasi', 'Boş Gezen ve Kalfası', 1995, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17', 'https://eurod.kanald.com.tr/bos-gezen-ve-kalfasi/bolumler/bos-gezen-ve-kalfasi-son-bolum', ARRAY[8], 'Kanal D');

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
  ('esir-kalpler', 'publisher-savas-dincel', 'Savaş Dinçel', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'tvmaze-127886', 'Serhat Tutumluer', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'tvmaze-137850', 'Zeynep Beşerler', 'actor', 'Zuhal Akerman', 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'tvmaze-137996', 'Lale Mansur', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'tvmaze-152405', 'Ayda Aksel', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'tvmaze-128788', 'Tolgahan Sayışman', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'publisher-betul-alganatay', 'Betül Alganatay', 'actor', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('esir-kalpler', 'publisher-deniz-sertbarut', 'Deniz Sertbarut', 'writer', NULL, 'https://www.diziler.com/haber/esir-kalpler-izleyici-karsisina-cikmaya-hazirlaniyor-760'),
  ('adi-ask-olsun', 'tvmaze-158231', 'Fikret Kuşkan', 'actor', 'Çınar', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'tvmaze-110856', 'Mine Tugay', 'actor', 'Eda', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'tvmaze-152405', 'Ayda Aksel', 'actor', 'Gülden', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-kazim-aksar', 'Kazım Akşar', 'actor', 'Ergun', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-erkan-tasdogen', 'Erkan Taşdöğen', 'actor', 'Gürsel', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-kamil-guler', 'Kamil Güler', 'actor', 'İbrahim Sezgin', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-nesrin-akdag', 'Nesrin Akdağ', 'actor', 'Feryal Uysal', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-sibel-yorukoglu', 'Sibel Yörükoğlu', 'actor', 'Nuray', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-ismail-yildiz', 'İsmail Yıldız', 'actor', 'Serkan', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-yasemin-balik', 'Yasemin Balık', 'actor', 'Yeliz', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-oguz-tunc', 'Oğuz Tunç', 'actor', 'Tunç Demirkan', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-zeyno-ustunisik', 'Zeyno Üstünışık', 'actor', 'Figen', 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-cem-surucu', 'Cem Sürücü', 'director', NULL, 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('adi-ask-olsun', 'publisher-husnu-ozcetin', 'Hüsnü Özçetin', 'writer', NULL, 'https://www.sinematurk.com/film/8547-adi-ask-olsun'),
  ('ask-meydan-savasi', 'tvmaze-192520', 'Cem Davran', 'actor', 'Rıza', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-181337', 'Derya Alabora', 'actor', 'Mine', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-fusun-erbulak', 'Füsun Erbulak', 'actor', 'Hüma', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-serra-yilmaz', 'Serra Yılmaz', 'actor', 'Ayşe', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-136303', 'Ali Erkazan', 'actor', 'Hasan', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-137849', 'Gökçe Yanardağ', 'actor', 'Nazan', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-444619', 'Füsun Demirel', 'actor', 'Sema', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-emrah-elciboga', 'Emrah Elçiboğa', 'actor', 'Zafer', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-201863', 'Hasibe Eren', 'actor', 'İclal', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', 'Şükran', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-ercan-yazgan', 'Ercan Yazgan', 'actor', 'Ekrem', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-tanju-tuncel', 'Tanju Tuncel', 'actor', 'Hatice Nine', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'tvmaze-134861', 'Yasemin Çonka', 'actor', 'Nazlı', 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'pilot-serdar-akar', 'Serdar Akar', 'director', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'wikidata-q6035157', 'Ömür Atay', 'director', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-yalcin-yelence', 'Yalçın Yelence', 'director', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-ilker-arslan', 'İlker Arslan', 'writer', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-cuneyt-bolak', 'Cüneyt Bolak', 'writer', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('ask-meydan-savasi', 'publisher-ayhan-sonyurek', 'Ayhan Sonyürek', 'writer', NULL, 'https://www.sinematurk.com/film/8197-ask-meydan-savasi'),
  ('iki-arada', 'tvmaze-214668', 'Açelya Akkoyun', 'actor', 'Derya', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'tvmaze-190300', 'Gül Onat', 'actor', 'Nadide', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'tvmaze-255774', 'Nail Kırmızıgül', 'actor', 'Ender', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-yosi-mizrahi', 'Yosi Mizrahi', 'actor', 'Cezmi', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-baris-kucukguler', 'Barış Küçükgüler', 'actor', 'Mert', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-doga-bekleriz', 'Doğa Bekleriz', 'actor', 'Duygu', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-hakan-altuntas', 'Hakan Altuntaş', 'actor', 'Barboros', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-ahmet-cevik', 'Ahmet Çevik', 'actor', 'Fetret', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-gizem-guven', 'Gizem Güven', 'actor', 'Özge', 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'wikidata-q31189612', 'Ersoy Güler', 'director', NULL, 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('iki-arada', 'publisher-mustafa-ugur-yagcioglu', 'Mustafa Uğur Yağcıoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/8131-iki-arada'),
  ('bos-gezen-ve-kalfasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'actor', 'Boşaltın', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'tvmaze-134853', 'Rasim Öztekin', 'actor', 'Kalfa Şakirt', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', 'Ercüment', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'publisher-derya-baykal', 'Derya Baykal', 'actor', 'Çiçekçi', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'tvmaze-305171', 'Levent Ünsal', 'actor', 'Satılmış', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'publisher-erkan-ucuncu', 'Erkan Üçüncü', 'actor', 'Taksici', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'publisher-suna-pekuysal', 'Suna Pekuysal', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17'),
  ('bos-gezen-ve-kalfasi', 'publisher-ferhan-sensoy', 'Ferhan Şensoy', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1995/09/11/17')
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
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value || app_reference.value
WHERE NOT (app_reference.value ?& ARRAY(SELECT slug FROM by_series));

COMMIT;
