-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('bahar-dallari', 'Bahar Dalları', 2009, 'Drama', 'drama', 'https://www.youtube.com/watch?v=O3_E7lKJdoE', 'https://www.youtube.com/watch?v=O3_E7lKJdoE', ARRAY[30], 'TRT 1'),
  ('ramazan-guzeldir', 'Ramazan Güzeldir', 2009, 'Komedi', 'comedy', 'https://www.tabii.com/tr/watch/11745', 'https://www.youtube.com/watch?v=4o2HtH3wSbI', ARRAY[30], 'TRT 1'),
  ('ah-kalbim-2009', 'Ah Kalbim', 2009, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/25664-ah-kalbim', 'https://www.youtube.com/watch?v=eU-OxHdSDq8', ARRAY[26], 'TRT 1'),
  ('zeytin-dali', 'Zeytin Dalı', 2005, 'Drama', 'drama', 'https://www.youtube.com/watch?v=t-W_XOks2xU', 'https://www.youtube.com/watch?v=jRyTOAiMxq4', ARRAY[27], 'TRT 1');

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
  ('bahar-dallari', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', 'Güzide', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-137235', 'Altan Erkekli', 'actor', 'Ekber', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-138792', 'Özlem Conker', 'actor', 'Ece', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-182063', 'Levent Özdilek', 'actor', 'Yavuz', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-nurcan-eren', 'Nurcan Eren', 'actor', 'Bilge', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-148326', 'Gözde Kansu', 'actor', 'Emine', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-137240', 'Başak Daşman', 'actor', 'Seda', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-gulden-dudarik', 'Gülden Dudarık', 'actor', 'Sırma', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-464865', 'Ümit Olcay', 'actor', 'Altan', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-480044', 'Tarık Ündüz', 'actor', 'Özkan', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-135995', 'Fatih Ayhan', 'actor', 'Ayvaz', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-burak-onal', 'Burak Önal', 'actor', 'Sadri', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'tvmaze-172967', 'Yıldız Çağrı Atiksoy', 'actor', 'Bahar', 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-hakan-gurtop', 'Hakan Gürtop', 'director', NULL, 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-gokhan-zincir', 'Gökhan Zincir', 'writer', NULL, 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-deniz-yesilgun', 'Deniz Yeşilgün', 'writer', NULL, 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('bahar-dallari', 'publisher-atilla-unsal', 'Atilla Ünsal', 'writer', NULL, 'https://www.youtube.com/watch?v=O3_E7lKJdoE'),
  ('ramazan-guzeldir', 'tvmaze-206068', 'Erdal Tosun', 'actor', 'Selim', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'publisher-selahattin-tasdogen', 'Selahattin Taşdöğen', 'actor', 'Arif Hoca', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'tvmaze-134823', 'Murat Cemcir', 'actor', 'Tankut', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'tvmaze-236058', 'Tuncay Beyazıt', 'actor', 'Hayri', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'tvmaze-206074', 'Şinasi Yurtsever', 'actor', 'Hilmi', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'tvmaze-134860', 'İlker Ayrık', 'actor', 'Davulcu', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'publisher-muge-oruckaptan', 'Müge Oruçkaptan', 'actor', 'Nurten', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'publisher-ozan-bilen', 'Ozan Bilen', 'actor', 'Yücel', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'publisher-ufuk-karali', 'Ufuk Karali', 'actor', 'Nihat', 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'wikidata-q6052251', 'Selçuk Aydemir', 'director', NULL, 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'wikidata-q6068775', 'Burak Aksak', 'director', NULL, 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'wikidata-q6068775', 'Burak Aksak', 'writer', NULL, 'https://www.tabii.com/tr/watch/11745'),
  ('ramazan-guzeldir', 'wikidata-q6052251', 'Selçuk Aydemir', 'writer', NULL, 'https://www.tabii.com/tr/watch/11745'),
  ('ah-kalbim-2009', 'tvmaze-136985', 'Emre Kınay', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-209332', 'Tamer Karadağlı', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-320746', 'Fadik Sevin Atasoy', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-139010', 'Sezin Akbaşoğulları', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-zihni-goktay', 'Zihni Göktay', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-193603', 'Defne Yalnız', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-tulug-cizgen', 'Tuluğ Çizgen', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-201868', 'Ecem Uzun', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'tvmaze-189183', 'Can Sipahi', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-arzu-balkan', 'Arzu Balkan', 'actor', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-almila-uluer', 'Almila Uluer', 'actor', 'Merve', 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-ebru-yalcin', 'Ebru Yalçın', 'director', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-mustafa-ugur-yagcioglu', 'Mustafa Uğur Yağcıoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-metin-ustundag', 'Metin Üstündağ', 'writer', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('ah-kalbim-2009', 'publisher-firat-dogu-parlak', 'Fırat Doğu Parlak', 'writer', NULL, 'https://www.sinematurk.com/film/25664-ah-kalbim'),
  ('zeytin-dali', 'publisher-tanju-korel', 'Tanju Korel', 'actor', 'Fazlı', 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'tvmaze-136610', 'Hülya Darcan', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-altan-gunbay', 'Altan Günbay', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'tvmaze-137382', 'Mehmet Akif Alakurt', 'actor', 'Kenan', 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'tvmaze-133855', 'Bergüzar Korel', 'actor', 'İklim', 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-onur-san', 'Onur Şan', 'actor', 'Toprak', 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-ruchan-caliskur', 'Rüçhan Çalışkur', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-hanife-sahin', 'Hanife Şahin', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-devrim-atmaca', 'Devrim Atmaca', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-bulent-bilgic', 'Bülent Bilgiç', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'tvmaze-480502', 'Asuman Çakır', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-semih-sayginer', 'Semih Saygıner', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'tvmaze-458557', 'Sevtap Çapan', 'actor', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-hakan-gurtop', 'Hakan Gürtop', 'director', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-atilla-engin', 'Atilla Engin', 'writer', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU'),
  ('zeytin-dali', 'publisher-erdogan-avci', 'Erdoğan Avcı', 'writer', NULL, 'https://www.youtube.com/watch?v=t-W_XOks2xU')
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
