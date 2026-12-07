-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ayasli-ile-kiracilari', 'Ayaşlı ile Kiracıları', 1989, 'Drama', 'drama', 'https://www.youtube.com/watch?v=_uQKSC_BL5E', 'https://www.youtube.com/watch?v=_uQKSC_BL5E', ARRAY[6], 'TRT 1'),
  ('yalniz-efe', 'Yalnız Efe', 1987, 'Drama', 'drama', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/4/2/4', ARRAY[3], 'TRT 1'),
  ('gecenin-oteki-yuzu', 'Gecenin Öteki Yüzü', 1987, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1988/1/1/4', ARRAY[4], 'TRT 1'),
  ('parmak-damgasi', 'Parmak Damgası', 1985, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4', 'https://www.youtube.com/watch?v=sGb1Smkt7Ig', ARRAY[6], 'TRT 1');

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
  ('ayasli-ile-kiracilari', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-mehmet-atak', 'Mehmet Atak', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-tuncer-necmioglu', 'Tuncer Necmioğlu', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'tvmaze-137543', 'Seray Gözler', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'tvmaze-137239', 'Gönen Bozbey', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-nihat-ileri', 'Nihat İleri', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'tvmaze-134334', 'Mahir Günşiray', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-ayberk-colok', 'Ayberk Çölok', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-ali-uyandiran', 'Ali Uyandıran', 'actor', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-tunca-yonder', 'Tunca Yönder', 'director', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-handan-ipekci', 'Handan İpekçi', 'director', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('ayasli-ile-kiracilari', 'publisher-turgut-yasalar', 'Turgut Yasalar', 'writer', NULL, 'https://www.youtube.com/watch?v=_uQKSC_BL5E'),
  ('yalniz-efe', 'publisher-melike-zobu', 'Melike Zobu', 'actor', 'Kezban', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-kadir-akyatcin', 'Kadir Akyatçın', 'actor', 'Recep', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-erdinc-akbas', 'Erdinç Akbaş', 'actor', 'Eseoğlu', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-erol-tezeren', 'Erol Tezeren', 'actor', 'Kolağası Atıf', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-atilla-ergun', 'Atilla Ergün', 'actor', 'Sağır Mehmet', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-erol-amac', 'Erol Amaç', 'actor', 'Yörük Hoca', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-cetin-koroglu', 'Çetin Koroğlu', 'actor', 'Çorbacı Yorgi', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-oguz-bora', 'Oğuz Bora', 'actor', 'Devran Dede', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-umit-yesin', 'Ümit Yesin', 'actor', 'Çavuş Yolahmet', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-cengiz-yilmaz', 'Cengiz Yılmaz', 'actor', 'Kaptan Kosti', 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'tvmaze-134337', 'Mehmet Esen', 'actor', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-kamil-renklidere', 'Kâmil Renklidere', 'director', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-lutfi-o-akad', 'Lütfi Ö. Akad', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('yalniz-efe', 'publisher-mustafa-kutlu', 'Mustafa Kutlu', 'writer', NULL, 'https://www.gastearsivi.com/gazete/tvde7gun/1987-03-30/10'),
  ('gecenin-oteki-yuzu', 'tvmaze-137606', 'Zuhal Olcay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'publisher-haluk-kurdoglu', 'Haluk Kurdoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'publisher-ece-alton', 'Ece Alton', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'tvmaze-57309', 'Haluk Bilginer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('gecenin-oteki-yuzu', 'publisher-okan-uysaler', 'Okan Uysaler', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1987/12/10/4'),
  ('parmak-damgasi', 'tvmaze-310185', 'Aytaç Arman', 'actor', 'Balıkçı Mahmut', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'tvmaze-137606', 'Zuhal Olcay', 'actor', 'Öğretmen Seniha', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-aliye-rona', 'Aliye Rona', 'actor', 'Iraz Ana', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-ihsan-yuce', 'İhsan Yüce', 'actor', 'Topal Rıza', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-sema-aybars-uysaler', 'Sema Aybars Uysaler', 'actor', 'Benli Huriye', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-turgut-ozatay', 'Turgut Özatay', 'actor', 'Şakir Ağa', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-kadir-savun', 'Kadir Savun', 'actor', 'Kahveci Derviş', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-ergun-ucucu', 'Ergun Uçucu', 'actor', 'Kaymakam Kemal', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-giray-altan', 'Giray Altan', 'actor', 'Postacı Hançer', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'tvmaze-127887', 'Kenan Bal', 'actor', 'Recep', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-elcin-sanal', 'Elçin Şanal', 'actor', 'Leman', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-huseyin-kutman', 'Hüseyin Kutman', 'actor', 'Müsteşar Haşmet', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'tvmaze-166067', 'Menderes Samancılar', 'actor', 'Terzi Süleyman', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-aydan-burhan', 'Aydan Burhan', 'actor', 'Melek', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-hasmet-zeybek', 'Haşmet Zeybek', 'actor', 'İmam', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-okan-uysaler', 'Okan Uysaler', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4'),
  ('parmak-damgasi', 'publisher-bulent-oran', 'Bülent Oran', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1985/1/20/4')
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
