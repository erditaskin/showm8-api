-- Turkish series verified against the Kanal D, atv and Star TV archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('guzel-cirkin', 'Güzel Çirkin', 2013, 'Suç', 'crime', 'https://www.youtube.com/watch?v=i6lS1n5tMjI', 'https://www.d-media.com.tr/guzelcirkin', ARRAY[13], 'Kanal D'),
  ('bir-cocuk-sevdim', 'Bir Çocuk Sevdim', 2011, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/', 'https://www.startv.com.tr/dizi/bir-cocuk-sevdim/bolumler/39-bolum', ARRAY[39], 'Kanal D / Star TV'),
  ('benim-annem-bir-melek', 'Benim Annem Bir Melek', 2008, 'Komedi', 'comedy', 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular', 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/bolumler/64-bolum', ARRAY[10,30,24], 'atv / Star TV'),
  ('cesaretin-var-mi-aska', 'Cesaretin Var mı Aşka', 2008, 'Komedi', 'comedy', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/', 'https://www.kanald.com.tr/cesaretinvarmiaska/bolumler', ARRAY[8], 'Kanal D'),
  ('sagir-oda', 'Sağır Oda', 2006, 'Suç', 'crime', 'https://www.tugbam.net/series/sagir-oda/cast/', 'https://www.kanald.com.tr/sagiroda/34-bolum/3056', ARRAY[34], 'Kanal D'),
  ('kinali-kar', 'Kınalı Kar', 2002, 'Drama', 'drama', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/', 'https://www.kanald.com.tr/kinali-kar/bolumler/90-bolum-final', ARRAY[39,38,13], 'Kanal D'),
  ('basimiza-gelenler', 'Başımıza Gelenler', 2002, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14', 'https://www.kanald.com.tr/basimiza-gelenler', ARRAY[6], 'Kanal D'),
  ('artist-palas', 'Artist Palas', 1994, 'Komedi', 'comedy', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17', 'https://www.kanald.com.tr/artist-palas/bolumler/artist-palas-14-bolum', ARRAY[14], 'Kanal D');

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
       (number + coalesce((SELECT sum(size) FROM unnest(season_sizes[1:season-1]) AS size), 0)) || '. Bölüm'
FROM reviewed_series CROSS JOIN LATERAL generate_subscripts(season_sizes, 1) AS season
CROSS JOIN LATERAL generate_series(1, season_sizes[season]) AS number
ON CONFLICT DO NOTHING;

WITH reviewed(slug, id, name, kind, character, credit_source) AS (
VALUES
  ('guzel-cirkin', 'tvmaze-434109', 'Naz Elmas', 'actor', 'Nazlı', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'publisher-ali-sunal', 'Ali Sunal', 'actor', 'Murat', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-190931', 'Cahit Gök', 'actor', 'Şenol', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-463428', 'Mihriban Er', 'actor', NULL, 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-136514', 'Ali İpin', 'actor', 'Nusret', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-136389', 'Nazan Diper', 'actor', 'Zeliha', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-180991', 'Mehmet Çevik', 'actor', NULL, 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-137228', 'Pamir Pekin', 'actor', 'Serdar', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-152109', 'Gözde Türkpençe', 'actor', 'Nagehan', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'publisher-kamil-guler', 'Kamil Güler', 'actor', 'Kemal', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'tvmaze-153661', 'Gizem Denizci', 'actor', 'Aydan', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'publisher-didem-soydan', 'Didem Soydan', 'actor', 'Lena', 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'publisher-kemal-uzun', 'Kemal Uzun', 'director', NULL, 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('guzel-cirkin', 'publisher-ruya-iscileri', 'Rüya İşçileri', 'writer', NULL, 'https://www.youtube.com/watch?v=i6lS1n5tMjI'),
  ('bir-cocuk-sevdim', 'tvmaze-138678', 'Bülent İnal', 'actor', 'Timur', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-133856', 'Çetin Tekindor', 'actor', 'Turan', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-123028', 'Gülcan Arslan', 'actor', 'Mine', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-182199', 'Hakan Kurtaş', 'actor', 'Sinan', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-137237', 'Gülçin Santırcıoğlu', 'actor', 'Sebahat', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-sefika-umit-tolun', 'Şefika Ümit Tolun', 'actor', 'Esmahan', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-143152', 'İlayda Alişan', 'actor', 'Merve', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'tvmaze-190925', 'Arzu Gamze Kılınç', 'actor', 'Süreyya', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-onuryay-evrentan', 'Onuryay Evrentan', 'actor', 'Emine', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-ulas-torun', 'Ulaş Torun', 'actor', 'Erdal', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-cansu-koc', 'Cansu Koç', 'actor', 'Funda', 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'wikidata-q6082082', 'Cevdet Mercan', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-murat-duzgunoglu', 'Murat Düzgünoğlu', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-umit-kivanc', 'Ümit Kıvanç', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-gaye-boralioglu', 'Gaye Boralıoğlu', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-figen-sakaci', 'Figen Şakacı', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-emine-algan', 'Emine Algan', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('bir-cocuk-sevdim', 'publisher-sema-ali-erol', 'Sema Ali Erol', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/bir-cocuk-sevdim/'),
  ('benim-annem-bir-melek', 'tvmaze-139159', 'Oya Başar', 'actor', 'Neriman', 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-113569', 'Tarık Ünlüoğlu', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-129263', 'Dolunay Soysert', 'actor', 'Ece', 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-ali-sunal', 'Ali Sunal', 'actor', 'Çetin', 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-186321', 'Şehsuvar Aktaş', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-aycin-inci', 'Ayçin İnci', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-bala-ataberk', 'Bala Ataberk', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-mert-oner', 'Mert Öner', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-hande-dane', 'Hande Dane', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-137082', 'Bahtiyar Engin', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-sevket-capkinoglu', 'Şevket Çapkınoğlu', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-193592', 'Kerim Yağcı', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-137520', 'Serhat Özcan', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-189497', 'Sueda Çil', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-kuvvet-yurdakul', 'Kuvvet Yurdakul', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-erkan-ucuncu', 'Erkan Üçüncü', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-ezgi-yesiltan', 'Ezgi Yeşiltan', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-ediz-urus', 'Ediz Uruş', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'tvmaze-134859', 'Serhat Kılıç', 'actor', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'pilot-hakan-algul', 'Hakan Algül', 'director', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('benim-annem-bir-melek', 'publisher-vasif-kucukoruc', 'Vasıf Küçükoruç', 'writer', NULL, 'https://www.startv.com.tr/dizi/benim-annem-bir-melek/oyuncular'),
  ('cesaretin-var-mi-aska', 'tvmaze-136606', 'Engin Altan Düzyatan', 'actor', 'Tamer', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-138002', 'Özge Özpirinçci', 'actor', 'Ebru Karataş', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-138444', 'Tarık Papuççuoğlu', 'actor', 'Ömer Karataş', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-136303', 'Ali Erkazan', 'actor', 'Çetin', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-432815', 'Nilgün Kasapbaşoğlu', 'actor', 'Elmas', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'publisher-erdogan-tuncel', 'Erdoğan Tuncel', 'actor', 'Bahri', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-134860', 'İlker Ayrık', 'actor', 'Hüsnü', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-152007', 'Ufuk Özkan', 'actor', 'Şeref', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-181227', 'Zeyno Eracar', 'actor', 'Gülnaz', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-138252', 'Esin Civangil', 'actor', 'Zeynep', 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'tvmaze-162686', 'Bora Akkaş', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'publisher-omer-ugur', 'Ömer Uğur', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'publisher-yasar-arak', 'Yaşar Arak', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('cesaretin-var-mi-aska', 'publisher-resul-ertas', 'Resul Ertaş', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/cesaretin-var-mi-aska/'),
  ('sagir-oda', 'publisher-orhan-kilic', 'Orhan Kılıç', 'actor', 'Aras Dağlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-cagla-kubat', 'Çağla Kubat', 'actor', 'Duruşah Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-engin-cezzar', 'Engin Cezzar', 'actor', 'Afşar Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-206256', 'Arsen Gürzap', 'actor', 'Sitare Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-134334', 'Mahir Günşiray', 'actor', 'Girayhan Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-137236', 'Ahmet Levendoğlu', 'actor', 'Galip Gündüz Tan', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-134658', 'Köksal Engür', 'actor', 'Lala', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-tugrul-cetiner', 'Tuğrul Çetiner', 'actor', 'Mansur Efendi', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-nurcan-surer', 'Nurcan Sürer', 'actor', 'Hürriyet', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-204373', 'Ertan Saban', 'actor', 'Nogayhan Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-136994', 'Emel Çölgeçen', 'actor', 'Azra Abijah', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-185336', 'Zeynep Kumral', 'actor', 'Aylin Kırımlı', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-onuryay-evrentan', 'Onuryay Evrentan', 'actor', 'Sahar', 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'pilot-serdar-akar', 'Serdar Akar', 'director', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-190341', 'Ayhan Bozkurt', 'writer', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-gizem-ozgul', 'Gizem Özgül', 'writer', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'tvmaze-370564', 'Hakan Karahan', 'writer', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-memed-onur-ozkok', 'Memed Onur Özkök', 'writer', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('sagir-oda', 'publisher-sinan-hincal', 'Sinan Hıncal', 'writer', NULL, 'https://www.tugbam.net/series/sagir-oda/cast/'),
  ('kinali-kar', 'publisher-emrah-ipek', 'Emrah İpek', 'actor', 'Ali', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-138792', 'Özlem Conker', 'actor', 'Nazar', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-217969', 'Engin Şenkan', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-133859', 'Mustafa Avkıran', 'actor', 'Cabbar Ağa', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-137229', 'Nurseli İdiz', 'actor', 'Süreyya', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-138178', 'Hatice Aslan', 'actor', 'Leyla', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'publisher-sezai-aydin', 'Sezai Aydın', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-136998', 'Murat Daltaban', 'actor', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'tvmaze-98604', 'İbrahim Gündoğan', 'actor', 'Ruhi Usta', 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'publisher-taner-akvardar', 'Taner Akvardar', 'director', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'publisher-gamze-ozer', 'Gamze Özer', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('kinali-kar', 'publisher-ozgur-evren-hepturk', 'Özgür Evren Heptürk', 'writer', NULL, 'https://www.castmedya.net/projeler/arsiv/kinali-kar/'),
  ('basimiza-gelenler', 'pilot-gazanfer-ozcan', 'Gazanfer Özcan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-ahmet-ugurlu', 'Ahmet Uğurlu', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-yasemin-alkaya', 'Yasemin Alkaya', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'tvmaze-136303', 'Ali Erkazan', 'actor', 'Tarık', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-mujgan-agrali', 'Müjgân Ağralı', 'actor', 'Süheyla', 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'tvmaze-135389', 'Suat Sungur', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-ozlem-yildiz', 'Özlem Yıldız', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-bulent-ozdural', 'Bülent Özdural', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('basimiza-gelenler', 'publisher-necef-ugurlu', 'Necef Uğurlu', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/en/catalog/192/2002/2/19/14'),
  ('artist-palas', 'tvmaze-137606', 'Zuhal Olcay', 'actor', 'Hayal', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'tvmaze-137996', 'Lale Mansur', 'actor', 'Mısra', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-burcin-orhon', 'Burçin Orhon', 'actor', 'Cana', 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'tvmaze-444619', 'Füsun Demirel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-hakan-tanfer', 'Hakan Tanfer', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-tanju-tuncel', 'Tanju Tuncel', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-esin-eden', 'Esin Eden', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-kemal-iskender', 'Kemal İskender', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'publisher-fuat-onan', 'Fuat Onan', 'actor', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'wikidata-q6087255', 'Mahinur Ergun', 'director', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17'),
  ('artist-palas', 'wikidata-q6087255', 'Mahinur Ergun', 'writer', NULL, 'https://egazete.cumhuriyet.com.tr/katalog/192/1994/7/15/17')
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

-- The director is already credited under two provider IDs in the catalog.
INSERT INTO catalog_identity_links (alias, person_id, source) VALUES
  ('wikidata-q25475762', 'pilot-onur-tan', 'https://www.castmedya.net/senarist-yonetmenler/onur-tan/')
ON CONFLICT (alias) DO NOTHING;

UPDATE app_reference
SET value = jsonb_set(value, '{sagir-oda}', (value->'sagir-oda') || jsonb_build_array(jsonb_build_object(
  'id', 'pilot-onur-tan', 'name', 'Onur Tan', 'kind', 'director',
  'source', 'https://www.castmedya.net/senarist-yonetmenler/onur-tan/'
)))
WHERE name = 'credits'
  AND NOT (value->'sagir-oda' @> '[{"id":"pilot-onur-tan","kind":"director"}]');

COMMIT;
