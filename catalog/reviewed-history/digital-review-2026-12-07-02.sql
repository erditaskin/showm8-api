-- Karma records the six first-season and eight second-season episodes; a seventh first-season listing remains disputed.
-- İlk Göktürk records the two episodes dated through 7 December.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('duses', 'Düşes', 2026, 'Komedi', 'comedy', 'https://1001dizi.net/dizi-duses', 'https://dizitakvimi.com.tr/duses', ARRAY[60], 'TikTok / Instagram'),
  ('nkbi', 'NKBİ: Ne Ki Benden İstediğin', 2026, 'Drama', 'drama', 'https://1001dizi.net/dizi-nkbi', 'https://www.snobmagazin.com/nkbi-rekor-izlenme-ile-sezon-finali-yapti', ARRAY[60], 'TikTok'),
  ('yeni-nesil-aile', 'Yeni Nesil Aile', 2025, 'Komedi', 'comedy', 'https://1001dizi.net/dizi-yeni-nesil-aile', 'https://bitecontents.com/dikey-dizi-neden-buyuyor/', ARRAY[58], 'İki Dakika Creative House'),
  ('karma', 'Karma', 2025, 'Komedi', 'comedy', 'https://1001dizi.net/dizi-karma', 'https://dizitakvimi.com.tr/karma', ARRAY[6,8], 'Exxen'),
  ('surlar', 'Surlar', 2026, 'Drama', 'drama', 'https://1001dizi.net/dizi-castle-walls', 'https://www.primevideo.com/detail/0OKGPBFLS3EBD67XGHHYC74XPJ', ARRAY[2], 'Prime Video'),
  ('ilk-gokturk', 'İlk Göktürk: Önsöz', 2026, 'Drama', 'drama', 'https://www.youtube.com/watch?v=ZDgWKSfpWS0', 'https://dizitakvimi.com.tr/ilk-gokturk', ARRAY[2], 'HBO Max');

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

INSERT INTO catalog_identity_links (alias, person_id, source) VALUES
  ('tvmaze-312432', 'tvmaze-126319', 'https://www.nowtv.com.tr/cagdas-onur-ozturk-kimdir'),
  ('wikidata-q130703473', 'tvmaze-170617', 'https://www.beyazperde.com/sanatcilar/sanatci-594284/filmografi/')
ON CONFLICT (alias) DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('karma', 'tvmaze-126319', 'Çağdaş Onur Öztürk', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('ilk-gokturk', 'tvmaze-170617', 'Volkan Keskin', 'actor', NULL, 'https://www.aa.com.tr/tr/kultur/ilk-gokturk-2026nin-ilkbaharinda-izleyicinin-begenisine-sunulacak/3743692'),
  ('duses', 'tvmaze-199602', 'Pelin Karahan', 'actor', 'Yurdagül', 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-137253', 'Seçkin Özdemir', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-218146', 'Gökberk Demirci', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-137623', 'Erdal Özyağcılar', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-137229', 'Nurseli İdiz', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-98161', 'Nergis Kumbasar', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-186337', 'Melisa Doğu', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'tvmaze-389461', 'Yeşim Salkım', 'actor', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'wikidata-q117863065', 'Mustafa Kotan', 'director', NULL, 'https://1001dizi.net/dizi-duses'),
  ('duses', 'publisher-ece-yosmaoglu', 'Ece Yosmaoğlu', 'writer', NULL, 'https://1001dizi.net/dizi-duses'),
  ('nkbi', 'tvmaze-193602', 'Ülkü Hilal Çiftçi', 'actor', 'Aylin', 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'tvmaze-163938', 'Çağan Efe Ak', 'actor', 'Ege', 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'tvmaze-98152', 'Neslihan Yeldan', 'actor', 'Zehra', 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'tvmaze-190883', 'İpek Tuzcuoğlu', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-nehir-topal', 'Nehir Topal', 'actor', 'Gözde', 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-simal-emur', 'Şimal Emür', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-tara-yasemin-kaptanoglu', 'Tara Yasemin Kaptanoğlu', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-mina-havutcu', 'Mina Havutcu', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'tvmaze-382441', 'İzzet Yüksek', 'actor', 'Acar', 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-mehmet-ali-tuysuz', 'Mehmet Ali Tüysüz', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-atakan-karakas', 'Atakan Karakaş', 'actor', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'wikidata-q117863065', 'Mustafa Kotan', 'director', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('nkbi', 'publisher-ece-yosmaoglu', 'Ece Yosmaoğlu', 'writer', NULL, 'https://1001dizi.net/dizi-nkbi'),
  ('yeni-nesil-aile', 'tvmaze-137227', 'Eda Ece', 'actor', 'Nazlı', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'tvmaze-135388', 'Sumru Yavrucuk', 'actor', 'Asuman', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'tvmaze-193553', 'İbrahim Selim', 'actor', 'Tufan', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'tvmaze-329381', 'Yasemin Yazıcı', 'actor', 'Seda', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'publisher-selcuk-borak', 'Selçuk Borak', 'actor', 'Kemal', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'publisher-gurur-aydogan', 'Gurur Aydoğan', 'actor', 'Serhat', 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'wikidata-q117863065', 'Mustafa Kotan', 'director', NULL, 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('yeni-nesil-aile', 'publisher-ece-yosmaoglu', 'Ece Yosmaoğlu', 'writer', NULL, 'https://1001dizi.net/dizi-yeni-nesil-aile'),
  ('karma', 'tvmaze-136222', 'Anıl Çelik', 'actor', 'Erman', 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-153667', 'Serkan Dağlı', 'actor', 'Ozan', 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-137347', 'Aslı Bekiroğlu', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-111974', 'Açelya Topaloğlu', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-202300', 'Özgür Meriç', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-137235', 'Altan Erkekli', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-386439', 'Onur Buldu', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-136759', 'Nursel Köse', 'actor', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-434107', 'Selin Türkmen', 'actor', 'Cansu', 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-154444', 'Öznur Serçeler', 'actor', 'İpek', 'https://1001dizi.net/dizi-karma'),
  ('karma', 'publisher-omer-baykul', 'Ömer Baykul', 'director', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'tvmaze-153667', 'Serkan Dağlı', 'writer', NULL, 'https://1001dizi.net/dizi-karma'),
  ('karma', 'publisher-muammer-tali', 'Muammer Tali', 'writer', NULL, 'https://1001dizi.net/dizi-karma'),
  ('surlar', 'tvmaze-154196', 'Şener Savaş', 'actor', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('surlar', 'publisher-kaan-kiran', 'Kaan Kıran', 'actor', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('surlar', 'publisher-bulut-buldu', 'Bulut Buldu', 'actor', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('surlar', 'publisher-sinan-devrik', 'Sinan Devrik', 'actor', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('surlar', 'pilot-kerem-deren', 'Kerem Deren', 'writer', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('surlar', 'publisher-cisil-hazal-tenim', 'Çisil Hazal Tenim', 'writer', NULL, 'https://1001dizi.net/dizi-castle-walls'),
  ('ilk-gokturk', 'publisher-arif-diren', 'Arif Diren', 'actor', NULL, 'https://www.youtube.com/watch?v=ZDgWKSfpWS0'),
  ('ilk-gokturk', 'tvmaze-165444', 'Esra Kılıç', 'actor', NULL, 'https://www.youtube.com/watch?v=ZDgWKSfpWS0'),
  ('ilk-gokturk', 'tvmaze-172966', 'Murat Serezli', 'actor', NULL, 'https://www.youtube.com/watch?v=ZDgWKSfpWS0'),
  ('ilk-gokturk', 'wikidata-q6089787', 'Alper Çağlar', 'director', NULL, 'https://www.youtube.com/watch?v=ZDgWKSfpWS0'),
  ('ilk-gokturk', 'wikidata-q6089787', 'Alper Çağlar', 'writer', NULL, 'https://www.youtube.com/watch?v=ZDgWKSfpWS0')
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

-- The existing provider entry represents the same production. Keep its stable slug
-- and the existing episode key while filling out the Prime Video series edition.
UPDATE shows
SET metadata = metadata || jsonb_build_object('status', 'ended', 'genre', 'drama',
  'platform', 'Prime Video', 'episodeSourceUrl', 'https://www.primevideo.com/-/tr/detail/0JL9YIKUDC0U60WE8HH3Q4BUTY')
WHERE slug = 'mustafa-kemal-ataturk' AND metadata->>'providerId' = '68873'
  AND metadata->>'episodeSourceUrl' IS DISTINCT FROM 'https://www.primevideo.com/-/tr/detail/0JL9YIKUDC0U60WE8HH3Q4BUTY';

INSERT INTO episodes (show_slug, season, number, title)
SELECT s.slug, 1, number, number || '. Bölüm'
FROM shows s CROSS JOIN generate_series(2, 6) AS number
WHERE s.slug = 'mustafa-kemal-ataturk' AND s.metadata->>'providerId' = '68873'
ON CONFLICT DO NOTHING;

WITH verified(id, name, kind, character) AS (
VALUES
  ('tvmaze-137248', 'Aras Bulut İynemli', 'actor', 'Mustafa Kemal Atatürk'),
  ('tvmaze-121978', 'Songül Öden', 'actor', 'Zübeyde Hanım'),
  ('tvmaze-136609', 'Esra Bilgiç', 'actor', 'Madam Corinne'),
  ('tvmaze-136950', 'Mehmet Günsür', 'actor', 'Ali Rıza Efendi'),
  ('tvmaze-101026', 'Sarp Akkaya', 'actor', 'Enver Paşa'),
  ('wikidata-q1973576', 'Necati Şahin', 'writer', NULL)
)
UPDATE app_reference ar
SET value = jsonb_set(ar.value, '{mustafa-kemal-ataturk}', ar.value->'mustafa-kemal-ataturk' || (
  SELECT coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
    'id', verified.id, 'name', verified.name, 'kind', verified.kind, 'character', verified.character,
    'source', 'https://www.primevideo.com/-/tr/detail/0JL9YIKUDC0U60WE8HH3Q4BUTY'
  ))), '[]'::jsonb)
  FROM verified
  WHERE NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(ar.value->'mustafa-kemal-ataturk') c
    WHERE catalog_canonical_person(c->>'id') = catalog_canonical_person(verified.id)
      AND c->>'kind' = verified.kind
  )
))
WHERE ar.name = 'credits' AND ar.value ? 'mustafa-kemal-ataturk';

COMMIT;
