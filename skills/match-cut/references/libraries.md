# The ten libraries

What each `--source` queries, how public domain is enforced, and how to get good hits. `--param
k=v` adds a query parameter to that library's API call and can be repeated.

Checked against the live APIs in December 2026. `nypl` is the exception: it needs a token, so it
is written from NYPL's API documentation and has not been run.

| Source | Library | Key | Public domain filter | Best for |
|--------|---------|-----|----------------------|----------|
| `met` | The Met | none | `isPublicDomain=true` in the search, checked again per object | Small objects shot frontally: tsuba, mirrors, coins, plates, tiles, arms |
| `si` | Smithsonian Open Access | `SI_API_KEY`, else the shared `DEMO_KEY` | media `usage.access == "CC0"` | Instruments, medals, coins, stamps, natural history |
| `rijks` | Rijksmuseum | none | Public Domain Mark on the image record | Coins, medals, prints, Delftware |
| `nga` | National Gallery of Art | none | `openaccess == 1` in the open data | Index of American Design drawings of plates, quilts, weathervanes; prints |
| `nasa` | NASA Image Library | none | Heuristic: drops items whose text mentions copyright or outside credit | Moon, planets, sun, Earth |
| `commons` | Wikimedia Commons | none | `haslicense:unrestricted` in the search, plus the file's license field (PD or CC0) | Everything else, uneven quality |
| `europeana` | Europeana | `EUROPEANA_API_KEY`, else the public demo key | `RIGHTS:*publicdomain*` | European museum objects: medals, ceramics, jewellery |
| `loc` | Library of Congress | none | Heuristic: rights text says "No known restrictions" and the item is not access restricted | Historic photos, posters, maps. Few isolated objects |
| `ia` | Internet Archive | none | `licenseurl:*publicdomain*` | Mirrors of museum open access sets (Cleveland Museum of Art) |
| `nypl` | New York Public Library | `NYPL_API_TOKEN` | `publicDomainOnly=true` | Prints, maps, ephemera |

## Per source

**met.** Full text search over the collection. Object names work best (`tsuba`, `bronze mirror`,
`roundel`, `astrolabe`). Narrow with `--param medium=Bronze`, `--param departmentId=6` (Asian
Art) or `--param geoLocation=Japan`. Page with `--param offset=40`. Uses
`/public/collection/v1.1/search`: the original `/v1/search` was retired on 2026-10-01.

**si.** Lucene query syntax, so `--q 'coin AND unit_code:NMAH'` works. `DEMO_KEY` allows only a
few dozen requests per hour per IP and is often already spent on shared machines: get a free key
at `https://api.data.gov/signup/` and export `SI_API_KEY`. Page with `--param start=40`.

**rijks.** A fielded search, not full text. By default `--q` matches the Dutch description, so
prefer a field: `--param type=coin`, `--param type=medal`, `--param material=silver`,
`--param title=...`, `--param creator=...` (then `--q` is ignored, pass any placeholder). One
request per object, so it is slower than the others. Coin photos often show both faces side by
side: the detector takes one, check which.

**nga.** There is no search API. The script downloads the open data image index once (about
90 MB, cached in `~/.cache/match-cut/` for 30 days) and matches every word of `--q` against the
written description of each image, so describe what the picture looks like: `circular plate`,
`round quilt`, `star quilt`, `oval portrait`.

**nasa.** `--q "full moon"`, `"lunar disk"`, `"earth full disk"`, `"jupiter"`. Wide shots where
the body is a small dot get no fit: add words like `close-up` or `global view`. NASA's own
imagery is not copyrighted, but the library also hosts partner images, hence the heuristic and
the reminder to read the item page before publishing.

**commons.** CirrusSearch syntax. The script appends `filetype:bitmap fileres:>700
haslicense:unrestricted`. Replace the whole search string with `--param "gsrsearch=..."`, for
example `--param "gsrsearch=incategory:\"Ancient Greek coins\" filetype:bitmap
haslicense:unrestricted"`. Wikimedia throttles anonymous clients hard (HTTP 429, sometimes with a
ten minute Retry-After): keep `--limit` small and set `MATCHCUT_UA` to a User-Agent that names a
contact, as their policy asks.

**europeana.** `--q medal`, `--q "bord"` (search terms in the collection's language find more).
Images are hosted by the contributing museum, so some downloads fail or are small. Page with
`--param start=25`.

**loc.** Searches Prints and Photographs. Results are mostly scenes, so use it for subjects that
are the shape in the photo (a clock tower face, a rose window), not for isolated objects.

**ia.** `--q` is inserted into an Internet Archive query, so field syntax works:
`--q "title:plate"`, `--q "collection:clevelandart AND title:dish"`.

**nypl.** Get a token at `https://api.repo.nypl.org/sign_up` and export `NYPL_API_TOKEN`.
Without one, many NYPL public domain scans are on Commons: `--source commons --q "<subject> NYPL"`.

## Environment variables

| Variable | Purpose |
|----------|---------|
| `MATCHCUT_UA` | User-Agent for every request. Put contact details here for Wikimedia |
| `SI_API_KEY` | api.data.gov key for Smithsonian |
| `EUROPEANA_API_KEY` | Your own Europeana key instead of the shared demo key |
| `NYPL_API_TOKEN` | NYPL Digital Collections API token |
