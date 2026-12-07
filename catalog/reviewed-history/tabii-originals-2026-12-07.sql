-- First seasons listed on the tabii title pages on 7 December 2026.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[]
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('tozkoparan-iskender-kaos', 'Tozkoparan İskender: Kaos', 2026, 'Fantastik', 'fantasy', 'https://www.tabii.com/tr/detail/585941', 'https://www.tabii.com/tr/detail/585941', ARRAY[10]),
  ('imam-gazali-huccetul-islam', 'İmam Gazâlî: Hüccet’ül-İslam', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/618164', 'https://www.tabii.com/tr/detail/618164', ARRAY[10]),
  ('temiz-para', 'Temiz Para', 2026, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/637523', 'https://www.tabii.com/tr/detail/637523', ARRAY[10]),
  ('leyla-hali', 'Leyla Hâli', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/646210', 'https://www.tabii.com/tr/detail/646210', ARRAY[10]),
  ('muhabir', 'Muhabir', 2026, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/649089', 'https://www.tabii.com/tr/detail/649089', ARRAY[10]),
  ('benim-adim-aylamaz', 'Benim Adım Aylamaz', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/651692', 'https://www.tabii.com/tr/detail/651692', ARRAY[10]),
  ('sumud', 'Sumud', 2026, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/655124', 'https://www.tabii.com/tr/detail/655124', ARRAY[10]);

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM reviewed_series p JOIN shows s ON s.slug = p.slug OR s.metadata->>'sourceUrl' = p.source OR (s.title = p.title AND s.year = p.year)
    WHERE s.slug <> p.slug OR s.year <> p.year OR s.metadata->>'sourceUrl' IS DISTINCT FROM p.source
  ) THEN
    RAISE EXCEPTION 'Existing series conflicts with the reviewed tabii identity';
  END IF;
END;
$$;

INSERT INTO shows (slug, title, year, genre, rating, poster, color, featured_season, featured_episode, metadata)
SELECT slug, title, year, genre, '—', 'https://s8-media.erdapi.com/catalog/placeholders/show.webp',
       '#292d3d', 1, 1, jsonb_build_object('country', 'tr', 'language', 'tr', 'platform', 'tabii',
         'genre', genre_id, 'sourceUrl', source, 'episodeSourceUrl', episode_source)
FROM reviewed_series ON CONFLICT (slug) DO NOTHING;

INSERT INTO seasons (show_slug, number)
SELECT slug, season FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
ON CONFLICT DO NOTHING;

INSERT INTO episodes (show_slug, season, number, title)
SELECT slug, season, number,
       CASE WHEN slug = 'benim-adim-aylamaz' THEN (ARRAY['Ters Yüz', 'Karanlıkta Bir Tohum', 'Her Tohum Önce Karanlığı Sever', 'Fasulyeyi Herkes Ayıklar', 'Kırık Aynalar', 'Kuyudaki Yusuf', 'Aşk Tohumu', 'Kendini Affetmeyen, Başkasını da Affedemez', 'Yaşam, Tohumun Ölümünde Gizlidir', 'Benim Adım Aylamaz'])[number] ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('tozkoparan-iskender-kaos', 'tvmaze-163938', 'Çağan Efe Ak', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-tuana-naz-tiryaki', 'Tuana Naz Tiryaki', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-yagiz-kilinc', 'Yağız Kılınç', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-180136', 'Leya Kırşan', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-deniz-erayvaz', 'Deniz Erayvaz', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-berat-efe-parlar', 'Berat Efe Parlar', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-sevval-aldirmaz', 'Şevval Aldırmaz', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-189183', 'Can Sipahi', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-403449', 'Kaan Turgut', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-482624', 'Bensu Uğur', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-seda-yilmaz', 'Seda Yılmaz', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-309615', 'Burak Alkaş', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-181335', 'Durul Bazan', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'tvmaze-139617', 'Yusuf Gökhan Atalay', 'actor', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-sevki-es', 'Şevki Es', 'director', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-arzu-yurtseven', 'Arzu Yurtseven', 'writer', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('tozkoparan-iskender-kaos', 'publisher-emrah-omer-kara', 'Emrah Ömer Kara', 'writer', NULL, 'https://www.tabii.com/tr/detail/585941'),
  ('imam-gazali-huccetul-islam', 'tvmaze-137500', 'Taner Ölmez', 'actor', 'İmam Gazâlî', 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'publisher-devrim-evin', 'Devrim Evin', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-152903', 'Özge Özberk', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-150642', 'Caner Şahin', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-136997', 'Kanbolat Görkem Arslan', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-399914', 'Ekremcan Arslandağ', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'publisher-gokhan-mumcu', 'Gökhan Mumcu', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-335706', 'Berrin Arısoy', 'actor', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'tvmaze-190319', 'Yurdaer Okur', 'actor', 'İmam Cüveynî', 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'publisher-sedat-inci', 'Sedat İnci', 'director', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('imam-gazali-huccetul-islam', 'publisher-emre-konuk', 'Emre Konuk', 'writer', NULL, 'https://www.tabii.com/tr/detail/618164'),
  ('temiz-para', 'publisher-umit-beste-kargin', 'Ümit Beste Kargın', 'actor', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'publisher-safa-sari', 'Safa Sarı', 'actor', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'tvmaze-181665', 'Saygın Soysal', 'actor', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'tvmaze-137356', 'Damla Sönmez', 'actor', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'pilot-hakan-algul', 'Hakan Algül', 'director', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'publisher-yasar-arak', 'Yaşar Arak', 'writer', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'publisher-omer-mufid-pinar', 'Ömer Müfid Pınar', 'writer', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('temiz-para', 'publisher-resul-ertas', 'Resul Ertaş', 'writer', NULL, 'https://www.tabii.com/tr/detail/637523'),
  ('leyla-hali', 'tvmaze-152096', 'Melis Sezen', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'tvmaze-342380', 'Ali Gözüşirin', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'tvmaze-348148', 'Onur Durmaz', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'tvmaze-150966', 'Elçin Afacan', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'tvmaze-137342', 'Müge Bayramoğlu', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'tvmaze-187640', 'Sanem Çelik', 'actor', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'wikidata-q117955501', 'Ender Mıhlar', 'director', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'publisher-korcan-derinsu', 'Korcan Derinsu', 'writer', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'publisher-asli-ceren-bozatli', 'Aslı Ceren Bozatlı', 'writer', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'publisher-cisel-bilgen-ceylan', 'Çisel Bilgen Ceylan', 'writer', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('leyla-hali', 'wikidata-q107368556', 'Ali Demirel', 'writer', NULL, 'https://www.tabii.com/tr/detail/646210'),
  ('muhabir', 'tvmaze-340352', 'Ahmet Kürşat Öçalan', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-mekin-sezer', 'Mekin Sezer', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'tvmaze-139168', 'Cem Özer', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'tvmaze-146646', 'Yılmaz Bayraktar', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-ilgaz-kaya', 'Ilgaz Kaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-berna-caglar', 'Berna Çağlar', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'tvmaze-98611', 'Hakan Boyav', 'actor', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-emrah-agus', 'Emrah Aguş', 'director', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-emrah-agus', 'Emrah Aguş', 'writer', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('muhabir', 'publisher-tuna-yuksel', 'Tuna Yüksel', 'writer', NULL, 'https://www.tabii.com/tr/detail/649089'),
  ('benim-adim-aylamaz', 'tvmaze-92256', 'Yağmur Tanrısevsin', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'tvmaze-426802', 'Orkuncan İzan', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'tvmaze-244729', 'Ceyda Ateş', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'tvmaze-136954', 'Filiz Ahmet', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-ziba-radoncik', 'Ziba Radoncik', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'tvmaze-502030', 'Sinem Dağ', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-funda-ibrahim', 'Funda İbrahim', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-erman-saban', 'Erman Saban', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-igor-angelov', 'Igor Angelov', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-semsi-inkaya', 'Şemsi İnkaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'tvmaze-209336', 'Suzan Kardeş', 'actor', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'wikidata-q117863065', 'Mustafa Kotan', 'director', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-sema-ali-erol', 'Sema Ali Erol', 'writer', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-turkuler-ozgul', 'Türküler Özgül', 'writer', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('benim-adim-aylamaz', 'publisher-mahir-erol', 'Mahir Erol', 'writer', NULL, 'https://www.tabii.com/tr/detail/651692'),
  ('sumud', 'tvmaze-380477', 'Şifanur Gül', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-201874', 'Emre Kıvılcım', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-122587', 'Burak Hakkı', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-138676', 'Ülkü Duru', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-209871', 'Cihan Şimşek', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-enes-kulahci', 'Enes Külahçı', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-138422', 'Ayça Varlıer', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-emir-cicek', 'Emir Çiçek', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-aras-efe-babacan', 'Aras Efe Babacan', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-teoman-gelmez', 'Teoman Gelmez', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'tvmaze-435288', 'Sude Oduncu', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-hilal-celik', 'Hilal Çelik', 'actor', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'wikidata-q124416280', 'Doğan Ümit Karaca', 'director', NULL, 'https://www.tabii.com/tr/detail/655124'),
  ('sumud', 'publisher-abdulselam-durmaz', 'Abdulselam Durmaz', 'writer', NULL, 'https://www.tabii.com/tr/detail/655124')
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
