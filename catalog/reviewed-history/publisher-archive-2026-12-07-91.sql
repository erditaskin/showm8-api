-- Erler Film and SESAM confirm episode totals. Böyle mi Olacaktı season boundaries: https://newikis.com/tr/B%C3%B6yle_mi_Olacakt%C4%B1
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('boyle-mi-olacakti', 'Böyle mi Olacaktı', 1997, 'Drama', 'drama', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti', 'https://www.youtube.com/watch?v=Dc3BD2lmuCk', ARRAY[22,28,33,26,38,20], 'atv'),
  ('tatli-bela-fadime', 'Tatlı Bela Fadime', 2007, 'Komedi', 'comedy', 'https://sineevren.com/film/20263-tatli-bela-fadime', 'https://sesam.org.tr/uyeler/erler-film/', ARRAY[36], 'Star TV');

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
       (number + COALESCE((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('boyle-mi-olacakti', 'publisher-berna-lacin', 'Berna Laçin', 'actor', 'Pervin Tuna', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-356765', 'Hande Ataizi', 'actor', 'Gül Tanrıyar', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-214668', 'Açelya Akkoyun', 'actor', 'Ayşe Akman', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-98146', 'Atilla Saral', 'actor', 'Murat Akman', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-181223', 'Kerem Alışık', 'actor', 'Kadir Arıkan', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-yasar-alptekin', 'Yaşar Alptekin', 'actor', 'Yusuf Tuna', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-hakan-ural', 'Hakan Ural', 'actor', 'Ahmet Tanrıyar', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-sebnem-ozinal', 'Şebnem Özinal', 'actor', 'Şebnem Emre', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-137249', 'Ceyda Düvenci', 'actor', 'Gül Tanrıyar', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-ismet-ozhan', 'İsmet Özhan', 'actor', 'Ahmet Tanrıyar', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-funda-barin', 'Funda Barın', 'actor', 'Pınar Tuna', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-faruk-peker', 'Faruk Peker', 'actor', 'Vedat Caner', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-tanju-gursu', 'Tanju Gürsu', 'actor', 'Arif', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-411038', 'Selda Alkor', 'actor', 'Süreyya Şahinkaya', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-137543', 'Seray Gözler', 'actor', 'Ayşe Akman', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-meral-orhonsay', 'Meral Orhonsay', 'actor', 'Şükran', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-pinar-derya-aslan', 'Pınar Derya Aslan', 'actor', 'Duygu Tuna', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-cem-bosnali', 'Cem Bosnalı', 'actor', 'Hakan', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-ozgul-kavruk', 'Özgül Kavruk', 'actor', 'Zuhal Yalçıner', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-141152', 'Aliye Uzunatağan', 'actor', 'Zehra Adalı', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-192239', 'Ertuğrul Postoğlu', 'actor', 'Sacit', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-fatos-sezer', 'Fatoş Sezer', 'actor', 'Zehra Adalı', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-138421', 'Gürkan Uygun', 'actor', 'Serkan', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-nedim-dogan', 'Nedim Doğan', 'actor', 'Şevket', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'tvmaze-136945', 'Halit Ergenç', 'actor', 'Halit', 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-umit-efekan', 'Ümit Efekan', 'director', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-temel-gursu', 'Temel Gürsu', 'director', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-sahin-gok', 'Şahin Gök', 'director', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-erdogan-tunas', 'Erdoğan Tünaş', 'writer', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-ali-akdeniz', 'Ali Akdeniz', 'writer', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-goktug-kara', 'Göktuğ Kara', 'writer', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-vilmer-ozcinar', 'Vilmer Özçınar', 'writer', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('boyle-mi-olacakti', 'publisher-safa-onal', 'Safa Önal', 'writer', NULL, 'https://www.sinematurk.com/film/7487-boyle-mi-olacakti'),
  ('tatli-bela-fadime', 'tvmaze-137622', 'Nehir Erdoğan', 'actor', 'Fadime', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-128790', 'Berk Oktay', 'actor', 'Levent', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-444619', 'Füsun Demirel', 'actor', 'Nazife', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-142225', 'Cezmi Baskın', 'actor', 'Reis', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-sema-aybars', 'Sema Aybars', 'actor', 'Kadife', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-138442', 'Arif Erkin', 'actor', 'Temel', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-136514', 'Ali İpin', 'actor', 'Hulusi', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-yesim-gul-aksar', 'Yeşim Gül Akşar', 'actor', 'Müzeyyen', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-170614', 'Bülent Alkış', 'actor', 'Vedat', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-furkan-engin', 'Furkan Engin', 'actor', 'Gökhan', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-nazli-ceren-argon', 'Nazlı Ceren Argon', 'actor', 'Yasemin', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-nazli-tosunoglu', 'Nazlı Tosunoğlu', 'actor', 'Fitnat', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-193446', 'Gözde Okur', 'actor', 'Merve', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-gaffur-uzuner', 'Gaffur Uzuner', 'actor', 'Oflu İmam', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-emrah-elciboga', 'Emrah Elçiboğa', 'actor', 'Hasan', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-nurseli-tiriskan', 'Nurseli Tırışkan', 'actor', 'Tanya', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-cem-bosnali', 'Cem Bosnalı', 'actor', 'Yiğit', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'tvmaze-98168', 'Onur Büyüktopçu', 'actor', 'Özgür', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-ozlem-tunca', 'Özlem Tunca', 'actor', 'Helime', 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-cankat-ergin', 'Cankat Ergin', 'director', NULL, 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-guliz-kucur', 'Güliz Kucur', 'writer', NULL, 'https://sineevren.com/film/20263-tatli-bela-fadime'),
  ('tatli-bela-fadime', 'publisher-suna-dolek', 'Suna Dölek', 'writer', NULL, 'https://sineevren.com/film/20263-tatli-bela-fadime')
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
