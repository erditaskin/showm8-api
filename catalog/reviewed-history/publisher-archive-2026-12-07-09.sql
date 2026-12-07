-- Turkish series verified against the Kanal D and D Media archives.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(57388221);

CREATE TEMP TABLE reviewed_series (
  slug text PRIMARY KEY, title text, year integer, genre text, genre_id text,
  source text, episode_source text, season_sizes integer[], platform text
) ON COMMIT DROP;

INSERT INTO reviewed_series VALUES
  ('ask-her-yasta', 'Aşk Her Yaşta', 2005, 'Komedi', 'comedy', 'https://www.sinematurk.com/film/8983-ask-her-yasta', 'https://www.kanald.com.tr/ask-her-yasta/bolumler', ARRAY[12], 'Kanal D'),
  ('dusler-ve-gercekler', 'Düşler ve Gerçekler', 2005, 'Drama', 'drama', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler', 'https://www.d-media.com.tr/diziler/arsiv/dusler-ve-gercekler', ARRAY[8], 'Kanal D'),
  ('zumrut', 'Zümrüt', 2004, 'Drama', 'drama', 'https://seenorio.com/tr/dizi/zumrut', 'https://www.d-media.com.tr/diziler/arsiv/zumrut', ARRAY[6], 'Kanal D'),
  ('ates-dansi', 'Ateş Dansı', 1998, 'Drama', 'drama', 'https://www.sinematurk.com/film/7576-ates-dansi', 'https://www.kanald.com.tr/ates-dansi/bolumler/ilk-bolum', ARRAY[26], 'Kanal D');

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
  ('ask-her-yasta', 'tvmaze-138230', 'Şencan Güleryüz', 'actor', 'Hakan', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-yunus-gunce', 'Yunus Günçe', 'actor', 'Mehmet', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'tvmaze-110856', 'Mine Tugay', 'actor', 'Elvan', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'tvmaze-151470', 'Cihat Tamer', 'actor', 'Emin', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-sevinc-aktansel', 'Sevinç Aktansel', 'actor', 'Bedia', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'tvmaze-190715', 'Öner Erkan', 'actor', 'Ömer', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-zeynep-aktug', 'Zeynep Aktuğ', 'actor', 'Esra', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-melis-gozen', 'Melis Gözen', 'actor', 'Elif', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-deniz-gozen', 'Deniz Gözen', 'actor', 'Ayşe', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-gozde-soley', 'Gözde Soley', 'actor', 'Fulya', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-nesrin-akdag', 'Nesrin Akdağ', 'actor', 'Sezen', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'tvmaze-181337', 'Derya Alabora', 'actor', 'Canan', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'tvmaze-214668', 'Açelya Akkoyun', 'actor', 'Türkan', 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-rasit-celikezer', 'Raşit Çelikezer', 'director', NULL, 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('ask-her-yasta', 'publisher-mustafa-ugur-yagcioglu', 'Mustafa Uğur Yağcıoğlu', 'writer', NULL, 'https://www.sinematurk.com/film/8983-ask-her-yasta'),
  ('dusler-ve-gercekler', 'tvmaze-351408', 'Toprak Sergen', 'actor', 'Yiğit', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-137547', 'Gamze Özçelik', 'actor', 'Yasemin', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-463325', 'Uğur Pektaş', 'actor', 'Doğan', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-137996', 'Lale Mansur', 'actor', 'Nesrin', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-166067', 'Menderes Samancılar', 'actor', 'Sadık', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-arzu-yanardag', 'Arzu Yanardağ', 'actor', 'Pınar', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-kutay-kokturk', 'Kutay Köktürk', 'actor', 'Sabit', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-didem-ugurlu', 'Didem Uğurlu', 'actor', 'Evrim', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-310185', 'Aytaç Arman', 'actor', 'Namık', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-480500', 'Deniz Türkali', 'actor', 'Sebahat', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'tvmaze-138680', 'Umut Karadağ', 'actor', 'Remzi', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-omur-arpaci', 'Ömür Arpacı', 'actor', 'Süleyman', 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-kumral-pakel', 'Kumral Pakel', 'director', NULL, 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('dusler-ve-gercekler', 'publisher-yasemin-ozek', 'Yasemin Özek', 'writer', NULL, 'https://www.sinematurk.com/film/9133-duesler-ve-gercekler'),
  ('zumrut', 'tvmaze-123016', 'Hülya Avşar', 'actor', 'Zümrüt Karahan', 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'pilot-musfik-kenter', 'Müşfik Kenter', 'actor', 'Osman Karahan', 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'tvmaze-162166', 'Ragıp Savaş', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'tvmaze-387788', 'Selma Güneri', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-ismail-hakki-sunat', 'İsmail Hakkı Sunat', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'tvmaze-137289', 'Deniz Uğur', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'tvmaze-321465', 'Metin Çekmez', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-ruhsar-gultekin', 'Ruhsar Gültekin', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-isik-aras', 'Işık Aras', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'tvmaze-137513', 'Ercü Turan', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-baris-kucukguler', 'Barış Küçükgüler', 'actor', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-nilufer-aydan', 'Nilüfer Aydan', 'actor', 'Nora', 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'wikidata-q6092464', 'Orhan Oğuz', 'director', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('zumrut', 'publisher-sergin-akyaz', 'Sergin Akyaz', 'writer', NULL, 'https://seenorio.com/tr/dizi/zumrut'),
  ('ates-dansi', 'publisher-ulku-ulker', 'Ülkü Ülker', 'actor', 'Asiye', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-137634', 'Selçuk Yöntem', 'actor', 'Nuri', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-389461', 'Yeşim Salkım', 'actor', 'Ayşegül', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-184702', 'Uğur Çavuşoğlu', 'actor', 'Orhan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-berna-lacin', 'Berna Laçin', 'actor', 'Handan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-selda-ozer', 'Selda Özer', 'actor', 'Berrin', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-310187', 'Yağmur Kaşifoğlu', 'actor', 'Canan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-ismail-hakki-sunat', 'İsmail Hakkı Sunat', 'actor', 'Kemal', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-136990', 'Musa Uzunlar', 'actor', 'Sinan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-bahadir-tok', 'Bahadır Tok', 'actor', 'Serdar', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-yunus-guner', 'Yunus Güner', 'actor', 'Kenan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'tvmaze-335706', 'Berrin Arısoy', 'actor', 'Beyhan', 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-oguz-yalcin', 'Oğuz Yalçın', 'director', NULL, 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-dilek-gokcin', 'Dilek Gökçin', 'director', NULL, 'https://www.sinematurk.com/film/7576-ates-dansi'),
  ('ates-dansi', 'publisher-nuran-devres', 'Nuran Devres', 'writer', NULL, 'https://www.sinematurk.com/film/7576-ates-dansi')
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
