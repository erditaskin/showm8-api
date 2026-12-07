-- Published series verified during the remaining digital catalog review.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('yan-oda', 'Yan Oda', 2024, 'Drama', 'drama', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular', 'https://www.startv.com.tr/dizi/yan-oda/bolumler', ARRAY[4], 'Star TV'),
  ('basim-belada', 'Başım Belada', 2023, 'Drama', 'drama', 'https://www.atv.com.tr/basim-belada/hakkinda', 'https://www.atv.com.tr/basim-belada/5-bolum/izle', ARRAY[5], 'atv'),
  ('son-gun', 'Son Gün', 2023, 'Drama', 'drama', 'https://www.tabii.com/tr/detail/154695/son-gun', 'https://www.tabii.com/tr/detail/154695/son-gun', ARRAY[8], 'tabii'),
  ('yesil-deniz-milenyum', 'Yeşil Deniz: Milenyum', 2023, 'Komedi', 'comedy', 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum', 'https://www.youtube.com/watch?v=xZ4Se-zos0c', ARRAY[10,10,10], 'tabii'),
  ('toprak-ile-fidan', 'Toprak ile Fidan', 2022, 'Drama', 'drama', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/bolumler/100-bolum-final', ARRAY[100], 'Star TV'),
  ('kahraman-babam', 'Kahraman Babam', 2021, 'Drama', 'drama', 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788', 'https://www.showtv.com.tr/dizi/tum_bolumler/kahraman-babam-sezon-1-bolum-8-izle/97442', ARRAY[8], 'Show TV'),
  ('tozkoparan-iskender-golge', 'Tozkoparan İskender: Gölge', 2023, 'Fantastik', 'fantasy', 'https://www.youtube.com/watch?v=e4d6q38Pak0', 'https://www.tabii.com/tr/detail/154771/tozkoparan-iskender-golge', ARRAY[10], 'tabii');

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
       CASE WHEN slug = 'son-gun' THEN (ARRAY['Ozan', 'Sadık', 'Sinan', 'Tufan', 'Ayşe', 'Gizem', 'Namık', 'Vedat'])[number] ELSE number || '. Bölüm' END
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('yan-oda', 'tvmaze-137358', 'Şevval Sam', 'actor', 'Sevgi Ersoy Alabey', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-154192', 'Caner Cindoruk', 'actor', 'Fikret Alabey', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-137635', 'Nazan Kesal', 'actor', 'Nurcihan Alabey', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-413840', 'Melek Baykal', 'actor', 'Cevale Ersoy', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-193595', 'Onur Seyit Yaran', 'actor', 'Taylan Alabey', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-377678', 'Derya Pınar Ak', 'actor', 'Şelale Yıldırım', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-201859', 'Derya Karadaş', 'actor', 'Pervin Kahraman', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-413845', 'Nezaket Erden', 'actor', 'Selda Ersoy', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-413846', 'Bülent Polat', 'actor', 'Ferhan Alabey', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-192052', 'Mehmet Bilge Aslan', 'actor', 'Selim Kahraman', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-385504', 'Nazlı Çetin', 'actor', 'Simten Toprak', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-413853', 'Nilsu Yılmaz', 'actor', 'Mihre Toprak', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-360462', 'Samet Kaan Kuyucu', 'actor', 'Anıl Kahraman', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'tvmaze-413850', 'İrem Kübra Bakırtaş', 'actor', 'İdil Kahraman', 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'publisher-cagri-vila-lostuvali', 'Çağrı Vila Lostuvalı', 'director', NULL, 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('yan-oda', 'publisher-mehmet-baris-gunger', 'Mehmet Barış Günger', 'writer', NULL, 'https://www.startv.com.tr/dizi/yan-oda/oyuncular'),
  ('basim-belada', 'tvmaze-139157', 'Keremcem', 'actor', 'Azam', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-350514', 'Merih Öztürk', 'actor', 'Leyla', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-129267', 'Kaan Taşaner', 'actor', 'Çağdaş', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-193447', 'Umut Oğuz', 'actor', 'Pele', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-190299', 'Sinan Çalışkanoğlu', 'actor', 'Yüksel', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-yagmur-ozturk', 'Yağmur Öztürk', 'actor', 'Melike', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-ali-catalbas', 'Ali Çatalbaş', 'actor', 'Tayfur', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-185336', 'Zeynep Kumral', 'actor', 'Narin', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-136514', 'Ali İpin', 'actor', 'Hikmet', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'tvmaze-136389', 'Nazan Diper', 'actor', 'Şerife', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-yigit-ege-yazar', 'Yiğit Ege Yazar', 'actor', 'Buğra', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-bilgesu-kural', 'Bilgesu Kural', 'actor', 'Berna', 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-hatice-memis', 'Hatice Memiş', 'director', NULL, 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-ulas-cihan-simsek', 'Ulaş Cihan Şimşek', 'director', NULL, 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('basim-belada', 'publisher-hasan-burak-kayaci', 'Hasan Burak Kayacı', 'writer', NULL, 'https://www.atv.com.tr/basim-belada/hakkinda'),
  ('son-gun', 'tvmaze-166270', 'Uğur Yücel', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-136756', 'Erkan Petekkaya', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-134859', 'Serhat Kılıç', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-183857', 'Cemal Toktaş', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-134656', 'Ahmet Mümtaz Taylan', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-367761', 'Kürşat Demir', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-137635', 'Nazan Kesal', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'tvmaze-133948', 'Yasemin Allen', 'actor', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'publisher-ahmet-sonmez', 'Ahmet Sönmez', 'director', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('son-gun', 'publisher-sumeyye-karaarslan', 'Sümeyye Karaarslan', 'writer', NULL, 'https://www.tabii.com/tr/detail/154695/son-gun'),
  ('yesil-deniz-milenyum', 'tvmaze-142224', 'Burak Serdar Şanal', 'actor', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'tvmaze-305991', 'Berke Acar', 'actor', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'tvmaze-137991', 'Mert Turak', 'actor', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'publisher-ali-barkin-birkan', 'Ali Barkın Birkan', 'actor', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'tvmaze-309615', 'Burak Alkaş', 'actor', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'publisher-serkan-ozarslan', 'Serkan Özarslan', 'director', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('yesil-deniz-milenyum', 'publisher-ali-kara', 'Ali Kara', 'writer', NULL, 'https://www.tabii.com/tr/detail/155865/yesil-deniz-milenyum'),
  ('toprak-ile-fidan', 'tvmaze-380969', 'Osman Aydın', 'actor', 'Toprak', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'tvmaze-152917', 'Hazal Adıyaman', 'actor', 'Fidan', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-asuman-bora', 'Asuman Bora', 'actor', 'Keriman Tunç', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-hilal-tufekci', 'Hilal Tüfekçi', 'actor', 'Aydan Yağız', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-kagan-arpaci', 'Kağan Arpacı', 'actor', 'Mert Kara', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-asya-toprak', 'Asya Toprak', 'actor', 'Burcu Kirman', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-adnan-cetin', 'Adnan Çetin', 'actor', 'Gürol Güngör', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-yagiz-ali-zeyveli', 'Yağız Ali Zeyveli', 'actor', 'Burak Tunç', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-eliz-turker', 'Eliz Türker', 'actor', 'Ece Tunç', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-mehmet-celik', 'Mehmet Çelik', 'actor', 'Yalçın Özkan', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'tvmaze-411336', 'Nazan Bayazıt', 'actor', 'Zerrin Aksu', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-julide-guven', 'Jülide Güven', 'actor', 'Ayşe Toprak', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-deniz-tanfener', 'Deniz Tanfener', 'actor', 'Selma Çelik', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-huseyin-bul', 'Hüseyin Bul', 'actor', 'Osman Aksu', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-hulya-aslan', 'Hülya Aslan', 'actor', 'Halide Günce', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-gulsah-yavuz', 'Gülşah Yavuz', 'actor', 'Şenay', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'tvmaze-464870', 'Sefer Canbaz', 'actor', 'Ali Gülce', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-tutku-damla-aygan', 'Tutku Damla Aygan', 'actor', 'Esin Polat', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-naz-aktas', 'Naz Aktaş', 'actor', 'Seher', 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-eray-kocak', 'Eray Koçak', 'director', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-atilla-cengiz', 'Atilla Cengiz', 'director', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-gokcen-eroglu', 'Gökçen Eroğlu', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-inan-gungoren', 'İnan Güngören', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-can-ozdemir', 'Can Özdemir', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-banu-ozyurek', 'Banu Özyürek', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-nur-kiymac', 'Nur Kıymaç', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('toprak-ile-fidan', 'publisher-ahmet-koseoglu', 'Ahmet Köşeoğlu', 'writer', NULL, 'https://www.startv.com.tr/dizi/toprak-ile-fidan/oyuncular'),
  ('kahraman-babam', 'tvmaze-98607', 'Görkem Sevindik', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-139615', 'Nilay Deniz', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-128961', 'Ushan Çakır', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-180145', 'Fatih Al', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-tugce-altug', 'Tuğçe Altuğ', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-deniz-hamzaoglu', 'Deniz Hamzaoğlu', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-128960', 'Aslı Orcan', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-137360', 'Toprak Sağlam', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-355230', 'Sümeyye Aydoğan', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-209292', 'Ebrar Alya Demirbilek', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'tvmaze-393329', 'Burak Berkay Akgül', 'actor', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-osman-kaya', 'Osman Kaya', 'director', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-sevgi-yilmaz', 'Sevgi Yılmaz', 'writer', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-devrim-yildiz-ozdemir', 'Devrim Yıldız Özdemir', 'writer', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('kahraman-babam', 'publisher-bahar-kaya', 'Bahar Kaya', 'writer', NULL, 'https://www.showtv.com.tr/dizi/tanitim/kahraman-babam/2788'),
  ('tozkoparan-iskender-golge', 'tvmaze-163938', 'Çağan Efe Ak', 'actor', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'publisher-berat-efe-parlar', 'Berat Efe Parlar', 'actor', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'tvmaze-180136', 'Leya Kırşan', 'actor', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'publisher-tuana-naz-tiryaki', 'Tuana Naz Tiryaki', 'actor', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'tvmaze-309615', 'Burak Alkaş', 'actor', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'publisher-sevki-es', 'Şevki Es', 'director', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'publisher-selin-arapkirli', 'Selin Arapkirli', 'writer', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0'),
  ('tozkoparan-iskender-golge', 'publisher-ozgur-agaoglu', 'Özgür Ağaoğlu', 'writer', NULL, 'https://www.youtube.com/watch?v=e4d6q38Pak0')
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
