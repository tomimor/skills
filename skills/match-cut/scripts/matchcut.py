#!/usr/bin/env python3
# /// script
# requires-python = ">=3.9"
# dependencies = ["opencv-python-headless>=4.8", "numpy"]
# ///
"""Collect public domain images, align one shape across them, render a match cut.

    matchcut.py search WORK --source met --q "tsuba" --limit 24
    matchcut.py add    WORK photo1.jpg photo2.png --license "my own photos"
    matchcut.py detect WORK
    matchcut.py sheet  WORK
    matchcut.py fit    WORK 12 --cx 0.5 --cy 0.48 --r 0.36
    matchcut.py render WORK --pick 3,7,12-15 --duration 5

WORK is a scratch directory. State lives in WORK/candidates.json, images in
WORK/images, contact sheets in WORK/sheets, the video in WORK/out.
"""

import argparse
import csv
import json
import math
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

UA = os.environ.get("MATCHCUT_UA", "match-cut-skill/1.0 (public domain image collage script)")
MAX_SIDE = 2000
NGA_CSV = "https://raw.githubusercontent.com/NationalGalleryOfArt/opendata/main/data/published_images.csv"


def cv():
    try:
        import cv2
        import numpy as np
    except ImportError:
        sys.exit("Needs OpenCV and NumPy. Run with `uv run matchcut.py ...` or "
                 "`pip install opencv-python-headless numpy`.")
    return cv2, np


# ── HTTP ─────────────────────────────────────────────────────────────────────

def http(url, headers=None, timeout=40, tries=4):
    req = urllib.request.Request(url, headers={"User-Agent": UA, **(headers or {})})
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            wait = e.headers.get("Retry-After", "")
            wait = int(wait) if wait.isdigit() else 2 ** (attempt + 1)
            if e.code in (429, 500, 502, 503, 504) and attempt < tries - 1 and wait <= 30:
                time.sleep(wait)
                continue
            raise
        except (urllib.error.URLError, TimeoutError, ConnectionError):
            if attempt == tries - 1:
                raise
            time.sleep(2 ** attempt)


def get_json(url, headers=None):
    return json.loads(http(url, headers))


def qs(**params):
    return urllib.parse.urlencode({k: v for k, v in params.items() if v is not None})


def first(v, default=""):
    if isinstance(v, (list, tuple)):
        return v[0] if v else default
    return v if v is not None else default


def lang_text(v):
    """Pick a string out of the shapes museum APIs use for titles."""
    if isinstance(v, str):
        return v
    if isinstance(v, list):
        return lang_text(v[0]) if v else ""
    if isinstance(v, dict):
        for k in ("en", "@value", "content", "def", "$"):
            if k in v:
                return lang_text(v[k])
        return lang_text(next(iter(v.values()), ""))
    return ""


# ── Providers ────────────────────────────────────────────────────────────────
# Each yields dicts: key, title, image, page, license. A provider only yields
# records its library marks as public domain or CC0; everything else is dropped
# and counted in `skipped`.

def src_met(q, limit, extra, skipped, hires):
    ids = get_json("https://collectionapi.metmuseum.org/public/collection/v1.1/search?"
                   + qs(q=q, hasImages="true", isPublicDomain="true", limit=min(limit * 2, 500),
                        offset=extra.pop("offset", 0), **extra)).get("objectIDs") or []
    n = 0
    for oid in ids:
        if n >= limit:
            break
        try:
            o = get_json(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{oid}")
        except urllib.error.HTTPError:
            continue
        time.sleep(0.05)
        img = o.get("primaryImage" if hires else "primaryImageSmall") or o.get("primaryImage")
        if not o.get("isPublicDomain") or not img:
            skipped.append(oid)
            continue
        n += 1
        yield dict(key=str(oid), title=o.get("title") or o.get("objectName") or "", image=img,
                   page=o.get("objectURL", ""), license="CC0 (The Met Open Access)")


def src_commons(q, limit, extra, skipped, hires):
    search = extra.pop("gsrsearch", f"{q} filetype:bitmap fileres:>700 haslicense:unrestricted")
    data = get_json("https://commons.wikimedia.org/w/api.php?" + qs(
        action="query", format="json", generator="search", gsrnamespace=6,
        gsrlimit=min(limit * 3, 50), gsrsearch=search, gsroffset=extra.pop("offset", 0),
        prop="imageinfo", iiprop="url|extmetadata|size|mime", iiurlwidth=MAX_SIDE if hires else 1280,
        **extra))
    pages = sorted((data.get("query") or {}).get("pages", {}).values(), key=lambda p: p.get("index", 0))
    n = 0
    for p in pages:
        if n >= limit:
            break
        ii = first(p.get("imageinfo"), {})
        meta = {k: (v or {}).get("value", "") for k, v in (ii.get("extmetadata") or {}).items()}
        code = meta.get("License", "").lower()
        short = meta.get("LicenseShortName", "")
        is_pd = code in ("pd", "cc0") or code.startswith("pd-") or \
            re.match(r"(?i)\s*(public domain|cc0|pdm|no restrictions)", short)
        if not is_pd or not ii.get("mime", "").startswith("image/") or "svg" in ii.get("mime", ""):
            skipped.append(p.get("title"))
            continue
        n += 1
        yield dict(key=str(p["pageid"]), title=re.sub(r"^File:|\.\w+$", "", p.get("title", "")),
                   image=ii.get("thumburl") or ii.get("url"), page=ii.get("descriptionurl", ""),
                   license=short or "Public domain")


def src_nasa(q, limit, extra, skipped, hires):
    data = get_json("https://images-api.nasa.gov/search?" + qs(
        q=q, media_type="image", page_size=min(limit * 2, 100), page=extra.pop("page", 1), **extra))
    n = 0
    for it in data["collection"]["items"]:
        if n >= limit:
            break
        d = first(it.get("data"), {})
        text = " ".join(str(d.get(k, "")) for k in ("description", "secondary_creator", "photographer"))
        if re.search(r"(?i)©|copyright|all rights reserved|used with permission|courtesy of (?!nasa)", text):
            skipped.append(d.get("nasa_id"))
            continue
        nid = d.get("nasa_id", "")
        links = {l.get("href", "").rsplit("~", 1)[-1].split(".")[0]: l["href"] for l in it.get("links", [])}
        base = f"https://images-assets.nasa.gov/image/{urllib.parse.quote(nid)}/{urllib.parse.quote(nid)}"
        n += 1
        yield dict(key=nid, title=d.get("title", ""),
                   image=[f"{base}~large.jpg", f"{base}~medium.jpg", links.get("small"), links.get("orig")],
                   page=f"https://images.nasa.gov/details/{urllib.parse.quote(nid)}",
                   license="NASA media, not copyrighted (check the item page for third-party credits)")


def src_loc(q, limit, extra, skipped, hires):
    data = get_json("https://www.loc.gov/photos/?" + qs(
        q=q, fo="json", c=min(limit * 3, 100), sp=extra.pop("sp", 1), **extra))
    n = 0
    for r in data.get("results", []):
        if n >= limit:
            break
        item = r.get("item") if isinstance(r.get("item"), dict) else {}
        rights = " ".join([str(item.get("rights_information") or ""),
                           " ".join(item.get("rights_advisory") or [])])
        sized = []
        for u in r.get("image_url") or []:
            m = re.search(r"#h=(\d+)&w=(\d+)", u)
            sized.append((max(int(m.group(1)), int(m.group(2))) if m else 0, u.split("#")[0]))
        if r.get("access_restricted") or not re.search(r"(?i)no known (copyright )?restrictions|public domain",
                                                        rights) or not sized:
            skipped.append(r.get("id"))
            continue
        sized.sort()
        fits = [u for s, u in sized if s <= (4000 if hires else MAX_SIDE)] or [sized[0][1]]
        big = re.sub(r"_150px\.jpg$|t\.gif$", "v.jpg", fits[-1]) if len(sized) == 1 else fits[-1]
        n += 1
        yield dict(key=re.sub(r"\W+", "", (r.get("id") or "").rstrip("/").rsplit("/", 1)[-1]),
                   title=r.get("title", ""), image=[big, fits[-1]], page=r.get("url") or r.get("id", ""),
                   license=rights.strip()[:120])


def src_europeana(q, limit, extra, skipped, hires):
    key = os.environ.get("EUROPEANA_API_KEY", "api2demo")
    data = get_json("https://api.europeana.eu/record/v2/search.json?" + qs(
        wskey=key, query=q, media="true", rows=min(limit * 2, 100), start=extra.pop("start", 1),
        **extra) + "&qf=TYPE:IMAGE&qf=RIGHTS:*publicdomain*")
    n = 0
    for it in data.get("items", []):
        if n >= limit:
            break
        rights = first(it.get("rights"))
        img = first(it.get("edmIsShownBy"))
        if "publicdomain" not in rights or not img:
            skipped.append(it.get("id"))
            continue
        n += 1
        yield dict(key=re.sub(r"\W+", "_", it["id"]).strip("_"), title=lang_text(it.get("title")),
                   image=[img, first(it.get("edmPreview"))], page=(it.get("guid") or "").split("?")[0],
                   license=rights)


def src_ia(q, limit, extra, skipped, hires):
    query = extra.pop("query", f"mediatype:image AND licenseurl:*publicdomain* AND ({q})")
    data = get_json("https://archive.org/advancedsearch.php?" + urllib.parse.urlencode(
        [("q", query), ("fl[]", "identifier"), ("fl[]", "title"), ("fl[]", "licenseurl"),
         ("rows", limit), ("page", extra.pop("page", 1)), ("output", "json")]))
    for d in data["response"]["docs"]:
        ident = d["identifier"]
        if "publicdomain" not in d.get("licenseurl", ""):
            skipped.append(ident)
            continue
        try:
            files = get_json(f"https://archive.org/metadata/{ident}").get("files", [])
        except urllib.error.HTTPError:
            continue
        pics = [f for f in files if re.search(r"(?i)\.(jpe?g|png)$", f.get("name", ""))
                and f.get("format") not in ("Thumbnail", "JPEG Thumb", "Item Tile")]
        if not pics:
            skipped.append(ident)
            continue
        pics.sort(key=lambda f: (f.get("source") != "original", -int(f.get("size") or 0)))
        ok = [f for f in pics if int(f.get("size") or 0) < 12_000_000] or pics[-1:]
        yield dict(key=ident, title=lang_text(d.get("title")),
                   image=f"https://archive.org/download/{ident}/{urllib.parse.quote(ok[0]['name'])}",
                   page=f"https://archive.org/details/{ident}", license=d["licenseurl"])


def walk(node):
    yield node
    for v in (node.values() if isinstance(node, dict) else node if isinstance(node, list) else ()):
        if isinstance(v, (dict, list)):
            yield from walk(v)


def src_rijks(q, limit, extra, skipped, hires):
    # Linked Art search. q goes to `description` unless a field is passed with
    # --param (type=, title=, material=, creator=, technique=).
    fields = extra if any(k in extra for k in ("type", "title", "material", "creator", "technique",
                                              "description", "objectNumber")) else {"description": q, **extra}
    data = get_json("https://data.rijksmuseum.nl/search/collection?" + qs(imageAvailable="true", **fields))
    n = 0
    for ref in data.get("orderedItems", []):
        if n >= limit:
            break
        try:
            o = get_json(ref["id"], {"Accept": "application/ld+json"})
        except urllib.error.HTTPError:
            continue
        img = pd = None
        for node in walk(o.get("subject_of", [])):
            if not isinstance(node, dict):
                continue
            for ap in node.get("access_point") or []:
                if "iiif" in ap.get("id", ""):
                    img = ap["id"]
                    pd = any("publicdomain" in str(r.get("content", "")) for r in node.get("referred_to_by") or [])
        if not img or not pd:
            skipped.append(ref["id"])
            continue
        side = 4000 if hires else 1600
        names = [i for i in o.get("identified_by", []) if i.get("type") == "Name"]
        num = next((i.get("content") for i in o.get("identified_by", []) if i.get("type") == "Identifier"), "")
        n += 1
        yield dict(key=ref["id"].rsplit("/", 1)[-1], title=lang_text(names[0]) if names else num,
                   image=[img.replace("/full/max/", f"/full/!{side},{side}/"), img],
                   page=f"https://www.rijksmuseum.nl/en/collection/{num}" if num else ref["id"],
                   license="Public Domain Mark (Rijksmuseum)")


def src_nga(q, limit, extra, skipped, hires):
    # No search API: the open data CSV carries a prose description of every
    # image, which is what gets matched. ~90 MB, cached after the first run.
    cache = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")),
                         "match-cut", "nga_published_images.csv")
    if not os.path.exists(cache) or time.time() - os.path.getmtime(cache) > 30 * 86400:
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        print("nga: downloading open data image index (~90 MB, cached for 30 days)...", file=sys.stderr)
        with open(cache + ".part", "wb") as f:
            f.write(http(NGA_CSV, timeout=300))
        os.replace(cache + ".part", cache)
    words = [w.lower() for w in re.findall(r"\w+", q)]
    side = 4000 if hires else 1600
    n = 0
    with open(cache, newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            text = (row.get("assistivetext") or "").lower()
            if row.get("viewtype") != "primary" or not all(w in text for w in words):
                continue
            if row.get("openaccess") != "1":
                skipped.append(row["uuid"])
                continue
            n += 1
            yield dict(key=row["uuid"][:13], title=(row.get("assistivetext") or "")[:90],
                       image=f"{row['iiifurl']}/full/!{side},{side}/0/default.jpg",
                       page=f"https://www.nga.gov/collection/art-object-page.{row['depictstmsobjectid']}.html",
                       license="CC0 (NGA Open Access)")
            if n >= limit:
                break


def src_si(q, limit, extra, skipped, hires):
    key = os.environ.get("SI_API_KEY") or os.environ.get("DATA_GOV_API_KEY") or "DEMO_KEY"
    data = get_json("https://api.si.edu/openaccess/api/v1.0/search?" + qs(
        q=f"{q} AND online_visual_material:true", rows=min(limit * 2, 100), start=extra.pop("start", 0),
        api_key=key, **extra))
    n = 0
    for row in (data.get("response") or {}).get("rows", []):
        if n >= limit:
            break
        dnr = (row.get("content") or {}).get("descriptiveNonRepeating") or {}
        media = [m for m in (dnr.get("online_media") or {}).get("media", [])
                 if m.get("type") == "Images" and (m.get("usage") or {}).get("access") == "CC0"]
        if not media:
            skipped.append(row.get("id"))
            continue
        m = media[0]
        ids = m.get("idsId")
        img = [f"https://ids.si.edu/ids/deliveryService?id={urllib.parse.quote(ids)}&max={MAX_SIDE}"] if ids else []
        n += 1
        yield dict(key=re.sub(r"\W+", "_", row.get("id", "")), title=row.get("title", ""),
                   image=img + [m.get("content"), m.get("thumbnail")],
                   page=dnr.get("record_link") or dnr.get("guid", ""), license="CC0 (Smithsonian Open Access)")


def src_nypl(q, limit, extra, skipped, hires):
    token = os.environ.get("NYPL_API_TOKEN")
    if not token:
        sys.exit("nypl: set NYPL_API_TOKEN (free, https://api.repo.nypl.org/sign_up). "
                 "Without one, search NYPL scans on Commons: --source commons --q '<subject> NYPL'.")
    data = get_json("https://api.repo.nypl.org/api/v2/items/search?" + qs(
        q=q, publicDomainOnly="true", per_page=min(limit, 100), page=extra.pop("page", 1), **extra),
        {"Authorization": f'Token token="{token}"'})
    res = ((data.get("nyplAPI") or {}).get("response") or {}).get("result") or []
    for r in (res if isinstance(res, list) else [res])[:limit]:
        iid = r.get("imageID")
        if not iid:
            skipped.append(r.get("uuid"))
            continue
        yield dict(key=str(iid), title=lang_text(r.get("title")),
                   image=[f"https://images.nypl.org/index.php?id={iid}&t={'g' if hires else 'w'}",
                          f"https://images.nypl.org/index.php?id={iid}&t=w"],
                   page=r.get("itemLink", ""), license="Public domain (NYPL Digital Collections)")


SOURCES = {"met": src_met, "commons": src_commons, "nasa": src_nasa, "loc": src_loc,
           "europeana": src_europeana, "ia": src_ia, "rijks": src_rijks, "nga": src_nga,
           "si": src_si, "nypl": src_nypl}


# ── State ────────────────────────────────────────────────────────────────────

def load(work):
    path = os.path.join(work, "candidates.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(work, items):
    os.makedirs(work, exist_ok=True)
    path = os.path.join(work, "candidates.json")
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(items, f, indent=1, ensure_ascii=False)
    os.replace(path + ".tmp", path)


def parse_pick(spec, items):
    """'3,7,12-15' -> candidates in that order. Order is the cut order."""
    by_n = {it["n"]: it for it in items}
    out = []
    for part in re.split(r"[,\s]+", spec.strip()):
        if not part:
            continue
        m = re.fullmatch(r"(\d+)-(\d+)", part)
        nums = range(int(m.group(1)), int(m.group(2)) + 1) if m else [int(part)]
        for n in nums:
            if n not in by_n:
                sys.exit(f"No candidate #{n}")
            out.append(by_n[n])
    return out


def read_image(work, it):
    cv2, _ = cv()
    img = cv2.imread(os.path.join(work, "images", it["file"]), cv2.IMREAD_COLOR)
    if img is None:
        sys.exit(f"Cannot read image for #{it['n']} ({it['file']})")
    return img


# ── search ───────────────────────────────────────────────────────────────────

def store_image(raw, path):
    cv2, np = cv()
    img = cv2.imdecode(np.frombuffer(raw, np.uint8), cv2.IMREAD_UNCHANGED)
    if img is None or min(img.shape[:2]) < 200:
        return None
    if img.dtype != np.uint8:
        img = cv2.convertScaleAbs(img, alpha=255.0 / np.iinfo(img.dtype).max)
    if img.ndim == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)
    elif img.shape[2] == 4:
        a = img[:, :, 3:4].astype(np.float32) / 255
        img = (img[:, :, :3] * a + 255 * (1 - a)).astype(np.uint8)
    h, w = img.shape[:2]
    if max(h, w) > MAX_SIDE:
        k = MAX_SIDE / max(h, w)
        img = cv2.resize(img, (round(w * k), round(h * k)), interpolation=cv2.INTER_AREA)
    cv2.imwrite(path, img, [cv2.IMWRITE_JPEG_QUALITY, 92])
    return img.shape[1], img.shape[0]


def cmd_search(a):
    cv()
    items = load(a.work)
    have = {it["id"] for it in items}
    os.makedirs(os.path.join(a.work, "images"), exist_ok=True)
    extra = dict(p.split("=", 1) for p in a.param)
    skipped, found = [], []
    try:
        for rec in SOURCES[a.source](a.q, a.limit, extra, skipped, a.hires):
            rec["id"] = f"{a.source}-{re.sub(r'[^A-Za-z0-9_.-]+', '_', rec.pop('key'))[:80]}"
            if rec["id"] not in have:
                have.add(rec["id"])
                found.append(rec)
    except urllib.error.HTTPError as e:
        print(f"{a.source}: HTTP {e.code} {e.reason} ({e.url.split('?')[0]})", file=sys.stderr)
        if not found:
            sys.exit(1)

    throttled = []

    def fetch(rec):
        urls = rec["image"] if isinstance(rec["image"], list) else [rec["image"]]
        for url in [u for u in urls if u]:
            try:
                size = store_image(http(url, tries=2), os.path.join(a.work, "images", rec["id"] + ".jpg"))
            except (urllib.error.URLError, TimeoutError, ConnectionError, ValueError) as e:
                if getattr(e, "code", None) == 429:
                    throttled.append(url)
                continue
            if size:
                return {**rec, "image": url, "file": rec["id"] + ".jpg", "w": size[0], "h": size[1]}
        return None

    with ThreadPoolExecutor(4) as pool:
        got = [r for r in pool.map(fetch, found) if r]
    n = max([it["n"] for it in items], default=0)
    for r in got:
        n += 1
        items.append({"n": n, "source": a.source, "query": a.q, **r})
    save(a.work, items)
    span = f"#{n - len(got) + 1}-#{n}" if got else "none"
    if throttled:
        print(f"{a.source}: {len(throttled)} downloads were rate limited (HTTP 429). Wait, lower --limit, "
              "or set MATCHCUT_UA to a User-Agent with your contact details.", file=sys.stderr)
    print(f"{a.source} '{a.q}': added {len(got)} ({span}), {len(found) - len(got)} failed to download, "
          f"{len(skipped)} dropped as not public domain. Total {len(items)}.")


def cmd_add(a):
    cv()
    items = load(a.work)
    have = {it["id"] for it in items}
    os.makedirs(os.path.join(a.work, "images"), exist_ok=True)
    n = max([it["n"] for it in items], default=0)
    for path in a.files:
        name = os.path.splitext(os.path.basename(path))[0]
        iid = "local-" + re.sub(r"[^A-Za-z0-9_.-]+", "_", name)[:80]
        if iid in have:
            continue
        with open(path, "rb") as f:
            size = store_image(f.read(), os.path.join(a.work, "images", iid + ".jpg"))
        if not size:
            print(f"Skipped {path}: not a readable image of at least 200 px", file=sys.stderr)
            continue
        n += 1
        have.add(iid)
        items.append(dict(n=n, source="local", query="", title=name, image=os.path.abspath(path), page="",
                          license=a.license, id=iid, file=iid + ".jpg", w=size[0], h=size[1]))
        print(f"#{n} {path}")
    save(a.work, items)


# ── detect ───────────────────────────────────────────────────────────────────

def edge_support(edges, cx, cy, r):
    """Share of the circle's perimeter that lies on an edge. Needs 75% in frame."""
    _, np = cv()
    h, w = edges.shape
    t = np.linspace(0, 2 * np.pi, 240, endpoint=False)
    x = np.round(cx + r * np.cos(t)).astype(int)
    y = np.round(cy + r * np.sin(t)).astype(int)
    inside = (x >= 0) & (x < w) & (y >= 0) & (y < h)
    if inside.mean() < 0.75:
        return 0.0
    return float(edges[y[inside], x[inside]].mean() / 255) * float(inside.mean()) ** 0.5


def subject_mask(small):
    """Foreground = pixels unlike the border color. Returns the largest blob."""
    cv2, np = cv()
    h, w = small.shape[:2]
    lab = cv2.cvtColor(cv2.GaussianBlur(small, (5, 5), 0), cv2.COLOR_BGR2LAB).astype(np.float32)
    b = max(3, round(min(h, w) * 0.03))
    border = np.concatenate([lab[:b].reshape(-1, 3), lab[-b:].reshape(-1, 3),
                             lab[:, :b].reshape(-1, 3), lab[:, -b:].reshape(-1, 3)])
    dist = np.linalg.norm(lab - np.median(border, axis=0), axis=2)
    dist8 = np.clip(dist * 3, 0, 255).astype(np.uint8)
    _, mask = cv2.threshold(dist8, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
    mask = cv2.morphologyEx(cv2.morphologyEx(mask, cv2.MORPH_CLOSE, k), cv2.MORPH_OPEN, k)
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return None
    c = max(contours, key=cv2.contourArea)
    return c if cv2.contourArea(c) > 0.02 * h * w else None


def detect_one(img, shape):
    cv2, np = cv()
    h0, w0 = img.shape[:2]
    k = 480 / max(h0, w0)
    small = cv2.resize(img, (round(w0 * k), round(h0 * k)), interpolation=cv2.INTER_AREA)
    h, w = small.shape[:2]
    gray = cv2.cvtColor(small, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (0, 0), 1.5)
    med = float(np.median(blur))
    edges = cv2.dilate(cv2.Canny(blur, max(10, 0.5 * med), max(40, 1.2 * med)), np.ones((5, 5), np.uint8))
    blob = subject_mask(small)

    if shape == "any":
        if blob is None:
            return None
        (cx, cy), r = cv2.minEnclosingCircle(blob)
        x, y, bw, bh = cv2.boundingRect(blob)
        touching = sum([x <= 1, y <= 1, x + bw >= w - 1, y + bh >= h - 1])
        solidity = cv2.contourArea(blob) / max(cv2.contourArea(cv2.convexHull(blob)), 1)
        score = max(0.0, (0.5 + 0.5 * solidity) - 0.25 * touching)
        return dict(cx=float(cx / k), cy=float(cy / k), r=float(r / k), score=round(float(score), 3), method="blob")

    cands = []
    if blob is not None:
        (cx, cy), r = cv2.minEnclosingCircle(blob)
        roundness = cv2.contourArea(blob) / (math.pi * r * r)
        if roundness > 0.6:
            cands.append((cx, cy, r, "blob"))
    lo, hi = round(min(h, w) * 0.14), round(max(h, w) * 0.75)
    for name, kw in (("hough-alt", dict(method=cv2.HOUGH_GRADIENT_ALT, dp=1.5, param1=200, param2=0.8)),
                     ("hough", dict(method=cv2.HOUGH_GRADIENT, dp=1.5, param1=120, param2=60))):
        found = cv2.HoughCircles(blur, minDist=min(h, w) * 0.05, minRadius=lo, maxRadius=hi, **kw)
        if found is not None:
            cands += [(c[0], c[1], c[2], name) for c in found[0][:8]]
    if not cands:
        return None

    scored = []
    for cx, cy, r, name in cands:
        best = (edge_support(edges, cx, cy, r), cx, cy, r)
        for dr in (-0.03, -0.015, 0.015, 0.03):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                c = (cx + dx * r * 0.015, cy + dy * r * 0.015, r * (1 + dr))
                best = max(best, (edge_support(edges, *c), *c))
        scored.append((*best, name))
    top = max(s[0] for s in scored)
    # Plates, coins and mirrors have concentric rings: among near-best fits take
    # the outermost, which is the object's rim.
    s, cx, cy, r, name = max((c for c in scored if c[0] >= max(0.5, 0.85 * top)), key=lambda c: c[3],
                             default=max(scored))
    return dict(cx=float(cx / k), cy=float(cy / k), r=float(r / k), score=round(float(s), 3), method=name)


def cmd_detect(a):
    items = load(a.work)
    done = 0
    for it in items:
        if (it.get("fit") or {}).get("method") == "manual" or (it.get("fit") and not a.redo):
            continue
        it["fit"] = detect_one(read_image(a.work, it), a.shape)
        done += 1
    save(a.work, items)
    good = sum(1 for it in items if (it.get("fit") or {}).get("score", 0) >= a.min_score)
    print(f"Detected {done} images. {good}/{len(items)} score >= {a.min_score}.")
    make_sheets(a.work, items, a.cols)


def cmd_fit(a):
    items = load(a.work)
    it = parse_pick(str(a.n), items)[0]
    if a.clear:
        it["fit"] = None
    else:
        if None in (a.cx, a.cy, a.r):
            sys.exit("Pass --cx, --cy and --r (fractions of image width, height, width), or --clear")
        it["fit"] = dict(cx=a.cx * it["w"], cy=a.cy * it["h"], r=a.r * it["w"], score=1.0, method="manual")
    save(a.work, items)
    make_sheets(a.work, [it], 1, name=f"fit-{it['n']}", tile=720)


# ── sheets ───────────────────────────────────────────────────────────────────

def label(img, text, org, scale=0.5, color=(255, 255, 255)):
    cv2, _ = cv()
    cv2.putText(img, text, org, cv2.FONT_HERSHEY_SIMPLEX, scale, (0, 0, 0), 3, cv2.LINE_AA)
    cv2.putText(img, text, org, cv2.FONT_HERSHEY_SIMPLEX, scale, color, 1, cv2.LINE_AA)


def make_sheets(work, items, cols=6, name="sheet", tile=256, per=36):
    cv2, np = cv()
    out_dir = os.path.join(work, "sheets")
    os.makedirs(out_dir, exist_ok=True)
    paths = []
    for page, start in enumerate(range(0, len(items), per), 1):
        chunk = items[start:start + per]
        c = min(cols, len(chunk))
        sheet = np.full((math.ceil(len(chunk) / c) * tile, c * tile, 3), 24, np.uint8)
        for i, it in enumerate(chunk):
            img = read_image(work, it)
            k = tile / max(img.shape[:2])
            t = cv2.resize(img, (max(1, round(img.shape[1] * k)), max(1, round(img.shape[0] * k))),
                           interpolation=cv2.INTER_AREA)
            fit = it.get("fit")
            if fit:
                ok = fit["score"] >= 0.8
                cv2.circle(t, (round(fit["cx"] * k), round(fit["cy"] * k)), round(fit["r"] * k),
                           (80, 220, 60) if ok else (40, 160, 255), 2, cv2.LINE_AA)
                cv2.drawMarker(t, (round(fit["cx"] * k), round(fit["cy"] * k)), (80, 220, 60) if ok else (40, 160, 255),
                               cv2.MARKER_CROSS, 10, 1)
            y, x = (i // c) * tile + (tile - t.shape[0]) // 2, (i % c) * tile + (tile - t.shape[1]) // 2
            sheet[y:y + t.shape[0], x:x + t.shape[1]] = t
            ox, oy = (i % c) * tile, (i // c) * tile
            label(sheet, f"#{it['n']} {it['source']}", (ox + 6, oy + 18), tile / 512 + 0.05)
            if fit:
                label(sheet, f"{fit['score']:.2f}", (ox + 6, oy + tile - 8), tile / 512 + 0.05,
                      (80, 220, 60) if fit["score"] >= 0.8 else (40, 160, 255))
            elif "fit" in it:
                label(sheet, "no fit", (ox + 6, oy + tile - 8), tile / 512 + 0.05, (60, 60, 255))
        path = os.path.join(out_dir, f"{name}-{page:02d}.jpg" if len(items) > per or name == "sheet" else f"{name}.jpg")
        cv2.imwrite(path, sheet, [cv2.IMWRITE_JPEG_QUALITY, 88])
        paths.append(path)
    print("Sheets: " + " ".join(paths))
    return paths


def cmd_sheet(a):
    items = load(a.work)
    make_sheets(a.work, parse_pick(a.pick, items) if a.pick else items, a.cols,
                name="pick" if a.pick else "sheet")


# ── render ───────────────────────────────────────────────────────────────────

def parse_color(s):
    named = {"black": (0, 0, 0), "white": (255, 255, 255)}
    if s in named:
        return named[s]
    m = re.fullmatch(r"#?([0-9a-fA-F]{6})", s)
    if not m:
        return None
    v = int(m.group(1), 16)
    return (v & 255, (v >> 8) & 255, v >> 16)


def align(img, fit, W, H, fill, bg):
    """Scale and shift so the fitted circle sits centered with radius fill*min(W,H)/2."""
    cv2, np = cv()
    s = fill * min(W, H) / 2 / fit["r"]
    h, w = img.shape[:2]
    scaled = cv2.resize(img, (max(1, round(w * s)), max(1, round(h * s))),
                        interpolation=cv2.INTER_AREA if s < 1 else cv2.INTER_LANCZOS4)
    M = np.float32([[1, 0, W / 2 - fit["cx"] * s], [0, 1, H / 2 - fit["cy"] * s]])
    color = parse_color(bg)
    if color is not None:
        return cv2.warpAffine(scaled, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT,
                              borderValue=color)
    frame = cv2.warpAffine(scaled, M, (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    inside = cv2.warpAffine(np.full(scaled.shape[:2], 255, np.uint8), M, (W, H), flags=cv2.INTER_NEAREST,
                            borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    if inside.min() == 255:
        return frame
    # Outside the source image: its own edge pixels stretched outward, blurred
    # so a plain studio backdrop continues instead of streaking.
    sigma = max(W, H) / 28
    soft = cv2.GaussianBlur(frame, (0, 0), sigma)
    m = cv2.GaussianBlur(cv2.erode(inside, np.ones((9, 9), np.uint8)), (0, 0), 6).astype(np.float32)[..., None] / 255
    return (frame * m + soft * (1 - m)).astype(np.uint8)


def cmd_render(a):
    cv2, np = cv()
    items = load(a.work)
    if a.pick:
        picks = parse_pick(a.pick, items)
    else:
        picks = [it for it in items if (it.get("fit") or {}).get("score", 0) >= a.min_score]
    missing = [it["n"] for it in picks if not it.get("fit")]
    if missing:
        sys.exit(f"No fit for #{', #'.join(map(str, missing))}. Run detect, or set one with `fit`.")
    if len(picks) < 2:
        sys.exit("Need at least 2 images to cut between.")
    W, H = (int(v) // 2 * 2 for v in a.size.lower().split("x"))
    if a.hold:
        counts = [a.hold] * len(picks)
    else:
        total = round(a.duration * a.fps)
        counts = [total // len(picks) + (1 if i < total % len(picks) else 0) for i in range(len(picks))]
        if counts[-1] < 2:
            sys.exit(f"{len(picks)} images do not fit in {a.duration}s at {a.fps} fps. Pick fewer or raise --duration.")
    per = sum(counts) / len(picks)
    if per > 9:
        print(f"Note: {per:.1f} frames per image reads as a slideshow, not a match cut. "
              f"Aim for 3-6 ({round(sum(counts) / 5)}+ images for this length).", file=sys.stderr)

    out_dir = os.path.join(a.work, "out")
    os.makedirs(out_dir, exist_ok=True)
    out = a.out or os.path.join(out_dir, "matchcut.mp4")
    frames = [align(read_image(a.work, it), it["fit"], W, H, a.fill, a.bg) for it in picks]

    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg:
        p = subprocess.Popen([ffmpeg, "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgr24",
                              "-s", f"{W}x{H}", "-r", str(a.fps), "-i", "-", "-c:v", "libx264", "-crf", "16",
                              "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out],
                             stdin=subprocess.PIPE)
        for f, c in zip(frames, counts):
            for _ in range(c):
                p.stdin.write(f.tobytes())
        p.stdin.close()
        if p.wait() != 0:
            sys.exit("ffmpeg failed")
    else:
        print("ffmpeg not found: writing with OpenCV's mp4v codec, which some players reject.", file=sys.stderr)
        vw = cv2.VideoWriter(out, cv2.VideoWriter_fourcc(*"mp4v"), a.fps, (W, H))
        for f, c in zip(frames, counts):
            for _ in range(c):
                vw.write(f)
        vw.release()

    # Proof of alignment: the mean of every frame. A sharp rim means the shapes
    # coincide; a soft or doubled rim means some fits are off.
    cv2.imwrite(os.path.join(out_dir, "average.jpg"), np.mean(frames, axis=0).astype(np.uint8))
    cols = min(8, len(frames))
    t = 240
    th = round(t * H / W)
    sheet = np.zeros((math.ceil(len(frames) / cols) * th, cols * t, 3), np.uint8)
    for i, (f, it) in enumerate(zip(frames, picks)):
        y, x = (i // cols) * th, (i % cols) * t
        sheet[y:y + th, x:x + t] = cv2.resize(f, (t, th), interpolation=cv2.INTER_AREA)
        label(sheet, f"#{it['n']}", (x + 6, y + 18))
    cv2.imwrite(os.path.join(out_dir, "frames.jpg"), sheet, [cv2.IMWRITE_JPEG_QUALITY, 88])

    with open(os.path.join(out_dir, "credits.md"), "w", encoding="utf-8") as f:
        f.write("# Image credits\n\nEvery image is public domain or CC0 according to its source library.\n\n"
                "| # | Title | Source | License | Link |\n|---|-------|--------|---------|------|\n")
        for it in picks:
            title = re.sub(r"\s+", " ", it.get("title") or "").replace("|", "/")[:80]
            f.write(f"| {it['n']} | {title} | {it['source']} | {it.get('license', '').replace('|', '/')} "
                    f"| {it.get('page', '')} |\n")
    print(f"{out}: {len(picks)} images, {sum(counts) / a.fps:.2f}s at {a.fps} fps, {W}x{H}, "
          f"{per:.1f} frames per image.\nCheck {os.path.join(out_dir, 'average.jpg')} and "
          f"{os.path.join(out_dir, 'frames.jpg')}. Credits: {os.path.join(out_dir, 'credits.md')}")


# ── CLI ──────────────────────────────────────────────────────────────────────

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("search", help="query one library, keep only public domain hits, download them")
    s.add_argument("work")
    s.add_argument("--source", required=True, choices=sorted(SOURCES))
    s.add_argument("--q", required=True, help="search words")
    s.add_argument("--limit", type=int, default=24)
    s.add_argument("--param", action="append", default=[], metavar="K=V",
                   help="extra query parameter for the library's API (repeatable)")
    s.add_argument("--hires", action="store_true", help="fetch the largest rendition (slow, big files)")
    s.set_defaults(fn=cmd_search)

    s = sub.add_parser("add", help="add local image files (the user's own, or ones whose license you checked)")
    s.add_argument("work")
    s.add_argument("files", nargs="+")
    s.add_argument("--license", default="Supplied by the user", help="goes into credits.md")
    s.set_defaults(fn=cmd_add)

    s = sub.add_parser("detect", help="find the shape in every image, write overlay contact sheets")
    s.add_argument("work")
    s.add_argument("--shape", choices=["circle", "any"], default="circle",
                   help="circle: round objects. any: the isolated subject's enclosing circle (stars, triangles...)")
    s.add_argument("--redo", action="store_true", help="re-detect images that already have a fit (manual fits stay)")
    s.add_argument("--min-score", type=float, default=0.8)
    s.add_argument("--cols", type=int, default=6)
    s.set_defaults(fn=cmd_detect)

    s = sub.add_parser("sheet", help="numbered contact sheets of all candidates, or of --pick in cut order")
    s.add_argument("work")
    s.add_argument("--pick")
    s.add_argument("--cols", type=int, default=6)
    s.set_defaults(fn=cmd_sheet)

    s = sub.add_parser("fit", help="set one image's shape by hand")
    s.add_argument("work")
    s.add_argument("n", type=int)
    s.add_argument("--cx", type=float, help="center x as a fraction of image width")
    s.add_argument("--cy", type=float, help="center y as a fraction of image height")
    s.add_argument("--r", type=float, help="radius as a fraction of image width")
    s.add_argument("--clear", action="store_true")
    s.set_defaults(fn=cmd_fit)

    s = sub.add_parser("render", help="align the picks and write the video")
    s.add_argument("work")
    s.add_argument("--pick", help="candidate numbers in cut order, e.g. 3,7,12-15 (default: all above --min-score)")
    s.add_argument("--min-score", type=float, default=0.8)
    s.add_argument("--duration", type=float, default=5.0, help="seconds, split evenly across the picks")
    s.add_argument("--hold", type=int, help="frames per image; overrides --duration")
    s.add_argument("--fps", type=int, default=30)
    s.add_argument("--size", default="1080x1080", help="WxH, e.g. 1080x1920 for vertical")
    s.add_argument("--fill", type=float, default=0.8, help="shape diameter as a share of the short side")
    s.add_argument("--bg", default="edge", help="edge (extend the photo's own backdrop), black, white or #rrggbb")
    s.add_argument("--out")
    s.set_defaults(fn=cmd_render)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
