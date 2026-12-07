-- Turkish series verified against the TRT archive and contemporaneous broadcast sources.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('uzayli-zekiye', 'Uzaylı Zekiye', 1988, 'Fantastik', 'fantasy', 'https://setem.org.tr/uyeler/seden-kiziltunc/', 'https://www.youtube.com/watch?v=oCP7kiNZS44', ARRAY[10], 'TRT 1'),
  ('bugunun-saraylisi-1985', 'Bugünün Saraylısı', 1985, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4', 'https://www.youtube.com/watch?v=cmGqvG4XLsU', ARRAY[4], 'TRT 1'),
  ('acimak', 'Acımak', 1985, 'Drama', 'drama', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4', 'https://www.sinemasali.com/acimak-1985/', ARRAY[7], 'TRT 1'),
  ('haci-arif-bey', 'Hacı Arif Bey', 1982, 'Drama', 'drama', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/6/21/4', ARRAY[5], 'TRT 1');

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
  ('uzayli-zekiye', 'publisher-seden-kiziltunc', 'Seden Kızıltunç', 'actor', 'Zekiye', 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-munir-ozkul', 'Münir Özkul', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-ustun-asutay', 'Üstün Asutay', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-dogu-erkan', 'Doğu Erkan', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-atacan-arseven', 'Atacan Arseven', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'tvmaze-216119', 'Suna Selen', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'tvmaze-182060', 'Betül Arım', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-yusuf-atala', 'Yusuf Atala', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-erdogan-sicak', 'Erdoğan Sıcak', 'actor', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-oksal-pekmezoglu', 'Oksal Pekmezoğlu', 'director', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('uzayli-zekiye', 'publisher-seden-kiziltunc', 'Seden Kızıltunç', 'writer', NULL, 'https://setem.org.tr/uyeler/seden-kiziltunc/'),
  ('bugunun-saraylisi-1985', 'publisher-ahmet-mekin', 'Ahmet Mekin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-sema-yunak', 'Sema Yunak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-asuman-arsan', 'Asuman Arsan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-zeynep-tedu', 'Zeynep Tedü', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'tvmaze-433618', 'Halil Ergün', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-metin-serezli', 'Metin Serezli', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-erol-keskin', 'Erol Keskin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-mesut-cakarli', 'Mesut Çakarlı', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-ahmet-sezerel', 'Ahmet Sezerel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-yaman-okay', 'Yaman Okay', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-cem-kurdoglu', 'Cem Kurdoğlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'tvmaze-216119', 'Suna Selen', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-gulsen-tuncer', 'Gülsen Tuncer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-orhan-cagman', 'Orhan Çağman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-dilaver-uyanik', 'Dilaver Uyanık', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-osman-alyanak', 'Osman Alyanak', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-huseyin-kutman', 'Hüseyin Kutman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-ayben-erman', 'Ayben Erman', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-fatos-sezer', 'Fatoş Sezer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-nuri-tug', 'Nuri Tuğ', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-ziya-oztan', 'Ziya Öztan', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-ziya-oztan', 'Ziya Öztan', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-gursen-topses', 'Gürsen Topses', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('bugunun-saraylisi-1985', 'publisher-altug-savasal', 'Altuğ Savaşal', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1986/10/22/4'),
  ('acimak', 'publisher-aysegul-aldinc', 'Ayşegül Aldinç', 'actor', 'Zehra', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-ediz-hun', 'Ediz Hun', 'actor', 'Mürşit', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-berhan-simsek', 'Berhan Şimşek', 'actor', 'Mehmet', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-nazan-ayas', 'Nazan Ayas', 'actor', 'Melehat', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-oktar-durukan', 'Oktar Durukan', 'actor', 'Reşadiyeli Seyyit Ağa', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-hulusi-kentmen', 'Hulusi Kentmen', 'actor', 'Tevfik Hayri', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-muhip-arciman', 'Muhip Arcıman', 'actor', 'Abdüssamet', 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-orhan-aksoy', 'Orhan Aksoy', 'director', NULL, 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('acimak', 'publisher-orhan-aksoy', 'Orhan Aksoy', 'writer', NULL, 'https://dergipark.org.tr/en/download/article-file/2668563#page=4'),
  ('haci-arif-bey', 'publisher-ahmet-ozhan', 'Ahmet Özhan', 'actor', 'Hacı Arif Bey', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'publisher-neda-arneric', 'Neda Arnerić', 'actor', 'Çeşm-i Dilber', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'publisher-yusuf-sezgin', 'Yusuf Sezgin', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'tvmaze-217969', 'Engin Şenkan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'publisher-yucel-cakmakli', 'Yücel Çakmaklı', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'publisher-ayse-sasa', 'Ayşe Şasa', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4'),
  ('haci-arif-bey', 'publisher-bulent-oran', 'Bülent Oran', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/1982/7/1/4')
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
