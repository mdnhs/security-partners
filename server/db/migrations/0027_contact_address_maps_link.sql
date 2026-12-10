-- The address lines in the contact section ("sections.contact" infoItems)
-- link to Google Maps ({mapsHref}, the stored maps link in contact settings).
-- Only lines that show {addressLine1} or {addressLine2} and have no link yet
-- get one; anything the owner already edited is left as it is.
CREATE OR REPLACE FUNCTION pg_temp.sp_address_maps_link("doc" jsonb) RETURNS jsonb AS $$
  SELECT CASE
    WHEN jsonb_typeof("doc" -> 'infoItems') = 'array' THEN jsonb_set("doc", '{infoItems}', (
      SELECT COALESCE(jsonb_agg(
        CASE
          WHEN jsonb_typeof(i."item" -> 'lines') = 'array' THEN jsonb_set(i."item", '{lines}', (
            SELECT COALESCE(jsonb_agg(
              CASE
                WHEN l."line" ->> 'text' IN ('{addressLine1}', '{addressLine2}')
                  AND COALESCE(l."line" ->> 'href', '') = ''
                THEN l."line" || '{"href":"{mapsHref}"}'::jsonb
                ELSE l."line"
              END ORDER BY l."n"), '[]'::jsonb)
            FROM jsonb_array_elements(i."item" -> 'lines') WITH ORDINALITY AS l("line", "n")
          ))
          ELSE i."item"
        END ORDER BY i."n"), '[]'::jsonb)
      FROM jsonb_array_elements("doc" -> 'infoItems') WITH ORDINALITY AS i("item", "n")
    ))
    ELSE "doc"
  END
$$ LANGUAGE sql IMMUTABLE;
--> statement-breakpoint
UPDATE "settings"
SET
  "draft" = pg_temp.sp_address_maps_link("draft"),
  "published" = pg_temp.sp_address_maps_link("published")
WHERE "key" = 'sections.contact';
