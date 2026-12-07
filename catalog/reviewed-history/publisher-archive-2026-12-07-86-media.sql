-- Kanal D series artwork: https://image.kanald.com.tr/i/kanald/100/1200x0/67f7bed97c2f3b2e95cfda28.jpg
BEGIN;
UPDATE shows
SET poster = 'https://s8-media.erdapi.com/catalog/shows/hastayim-doktor/039248c1adcd16907560a7e6/poster.webp'
WHERE slug = 'hastayim-doktor'
  AND poster = 'https://s8-media.erdapi.com/catalog/placeholders/show.webp';
COMMIT;
