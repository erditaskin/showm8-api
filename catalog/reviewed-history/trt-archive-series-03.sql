\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yorgun-savasci-trt', 'Yorgun Savaşçı', 1993, 'Tarih', 'history', 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12', 'https://nek.istanbul.edu.tr/ekos/TEZ/60593.pdf#page=98', ARRAY[8]),
  ('cahide', 'Cahide', 1989, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/milliyet2/1989-02-26/15', 'https://www.youtube.com/watch?v=2EmNw2UG8AE', ARRAY[5]),
  ('donemec', 'Dönemeç', 1988, 'Drama', 'drama', 'https://oaji.net/articles/2022/9763-1665601893.pdf#page=3', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46', ARRAY[4]),
  ('perihan-abla', 'Perihan Abla', 1986, 'Komedi', 'comedy', 'https://www.youtube.com/watch?v=72tBQF4Y2PA', 'https://yakopedia.yakhub.com.tr/wiki/Perihan_Abla', ARRAY[36,38]),
  ('uc-istanbul', 'Üç İstanbul', 1984, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1995/2/4/17', 'https://www.gastearsivi.com/gazete/hey/1984-03-19/22', ARRAY[11]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed TRT identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'status', 'ended',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yorgun-savasci-trt', 'tvmaze-137501', 'Can Gürzap', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-meral-orhonsay', 'Meral Orhonsay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-cuneyt-gokcer', 'Cüneyt Gökçer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-erkal-yucel', 'Erkal Yücel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-erol-keskin', 'Erol Keskin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-halit-refig', 'Halit Refiğ', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('yorgun-savasci-trt', 'publisher-halit-refig', 'Halit Refiğ', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1997/11/5/12'),
  ('cahide', 'publisher-hale-soygazi', 'Hale Soygazi', 'actor', 'Cahide', 'https://www.youtube.com/watch?v=2EmNw2UG8AE'),
  ('cahide', 'publisher-rutkay-aziz', 'Rutkay Aziz', 'actor', NULL, 'https://www.youtube.com/watch?v=2EmNw2UG8AE'),
  ('cahide', 'tvmaze-142225', 'Cezmi Baskın', 'actor', NULL, 'https://www.youtube.com/watch?v=2EmNw2UG8AE'),
  ('cahide', 'tvmaze-166067', 'Menderes Samancılar', 'actor', NULL, 'https://www.youtube.com/watch?v=2EmNw2UG8AE'),
  ('cahide', 'publisher-ziya-oztan', 'Ziya Öztan', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/9/4/5'),
  ('cahide', 'publisher-ziya-oztan', 'Ziya Öztan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/9/4/5'),
  ('cahide', 'publisher-zeynep-avci', 'Zeynep Avcı', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1988/9/4/5'),
  ('donemec', 'tvmaze-133856', 'Çetin Tekindor', 'actor', 'Şerif', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-nilgun-akcaoglu', 'Nilgün Akçaoğlu', 'actor', 'Handan', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'tvmaze-310370', 'İstemi Betil', 'actor', 'Celal', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-ozkan-carda', 'Özkan Carda', 'actor', 'Orhan', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-haluk-kurtoglu', 'Haluk Kurtoğlu', 'actor', 'Dr. Cevdet', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-sumer-tilmac', 'Sümer Tilmaç', 'actor', 'Şükrü', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'tvmaze-310371', 'Baykal Saran', 'actor', 'Müfettiş', 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-tuncay-ozturk', 'Tuncay Öztürk', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('donemec', 'publisher-tarik-bugra', 'Tarık Buğra', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1988-10-03/46'),
  ('perihan-abla', 'publisher-perran-kutman', 'Perran Kutman', 'actor', 'Perihan Abla', 'https://yakopedia.yakhub.com.tr/wiki/Perihan_Abla'),
  ('perihan-abla', 'publisher-sevket-altug', 'Şevket Altuğ', 'actor', 'Şakir Uysal', 'https://yakopedia.yakhub.com.tr/wiki/Perihan_Abla'),
  ('perihan-abla', 'publisher-ersun-kazancel', 'Ersun Kazançel', 'actor', NULL, 'https://yakopedia.yakhub.com.tr/wiki/Perihan_Abla'),
  ('perihan-abla', 'publisher-yalcin-yelence', 'Yalçın Yelence', 'director', NULL, 'https://www.aydin.edu.tr/tr-tr/arastirma/universite-yayinlari/Documents/T%C3%BCrkiye%E2%80%99de%20Dizi%20Sekt%C3%B6r%C3%BC%20ve%20D%C4%B1%C5%9F%20Sat%C4%B1m%20Olanaklar%C4%B1%20MEDYAPIM%20%C3%96RNE%C4%9E%C4%B0.pdf#page=51'),
  ('perihan-abla', 'publisher-kandemir-konduk', 'Kandemir Konduk', 'writer', NULL, 'https://www.aydin.edu.tr/tr-tr/arastirma/universite-yayinlari/Documents/T%C3%BCrkiye%E2%80%99de%20Dizi%20Sekt%C3%B6r%C3%BC%20ve%20D%C4%B1%C5%9F%20Sat%C4%B1m%20Olanaklar%C4%B1%20MEDYAPIM%20%C3%96RNE%C4%9E%C4%B0.pdf#page=51'),
  ('perihan-abla', 'publisher-fatih-yildiz', 'Fatih Yıldız', 'writer', NULL, 'https://www.aydin.edu.tr/tr-tr/arastirma/universite-yayinlari/Documents/T%C3%BCrkiye%E2%80%99de%20Dizi%20Sekt%C3%B6r%C3%BC%20ve%20D%C4%B1%C5%9F%20Sat%C4%B1m%20Olanaklar%C4%B1%20MEDYAPIM%20%C3%96RNE%C4%9E%C4%B0.pdf#page=51'),
  ('uc-istanbul', 'tvmaze-454032', 'Burçin Oraloğlu', 'actor', 'Adnan', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-nilgun-akcaoglu', 'Nilgün Akçaoğlu', 'actor', 'Süheyla', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'tvmaze-152405', 'Ayda Aksel', 'actor', 'Belkıs', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-erol-keskin', 'Erol Keskin', 'actor', 'Mehmet Raif', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-yalcin-boratap', 'Yalçın Boratap', 'actor', 'Hidayet', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-savas-dincel', 'Savaş Dinçel', 'actor', 'Moiz', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-neriman-koksal', 'Neriman Köksal', 'actor', 'Cemalifer', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'tvmaze-150537', 'Celile Toyon', 'actor', 'Macide', 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-feyzi-tuna', 'Feyzi Tuna', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5'),
  ('uc-istanbul', 'publisher-bulent-oran', 'Bülent Oran', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1983/4/9/5')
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
