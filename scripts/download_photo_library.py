#!/usr/bin/env python3
"""Download and validate the SirSir Morocco tourism photo library from Wikimedia Commons.

Only files whose Commons metadata explicitly identifies CC BY-SA or CC0 are accepted.
The source list is intentionally explicit; no generated or substitute imagery is used.
"""
from __future__ import annotations

import hashlib
import json
import logging
import random
import shutil
import signal
import re
import socket
import time
from datetime import datetime, timezone
from io import BytesIO
from pathlib import Path
from urllib.parse import unquote, urlparse

import requests
from PIL import Image, UnidentifiedImageError

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "images" / "collection"
STAGING = ROOT / ".photo-library-staging"
REPORTS = ROOT / "reports"
MANIFEST_PATH = REPORTS / "photo_library_manifest.json"
FAILURES_PATH = REPORTS / "failures.json"
MAX_WIDTH = 1080
MAX_HEIGHT = 1080
MAX_BYTES = 5_000_000  # 5 MB (decimal)
TIMEOUT = 35
MAX_ATTEMPTS = 4
RETRY_DELAYS = (4, 12, 30)
REQUEST_GAP_SECONDS = 1.25
ALLOWED_LICENSE = re.compile(r"^(?:CC0(?:\s|$)|CC BY-SA(?:\s|$))", re.IGNORECASE)
STOP_REQUESTED = False
USED_SOURCE_PAGES: set[str] = set()
USED_SHA256: set[str] = set()

# filename | category | Wikimedia Commons Special:FilePath URL
SOURCES = """
food_tagine_meat.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Tajine_marocain.jpg
food_tagine_chicken.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Chicken_tajine.jpg
food_couscous.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Couscous_of_Fes.JPG
food_pastilla.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Pastilla.JPG
food_harira.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Harira.jpg
food_tanjia.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Tanjia.jpg
food_mint_tea.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Mint_tea_Morocco.jpg
food_msemen.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Msemmen.jpg
food_baghrir.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Baghrir.jpg
food_chebakia.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Chebakia.jpg
food_kaab_ghazal.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Kaab_el_ghazel.jpg
food_grilled_meat.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Mechoui.jpg
food_grilled_fish.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Grilled_fish_Morocco.jpg
food_souk_vegetables.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Souk_Marrakech.jpg
food_bread.jpg|food|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_bread.jpg
craft_zellige.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Zellige.jpg
craft_pottery.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Pottery_Morocco.jpg
craft_carpet.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Berber_carpet.jpg
craft_leather.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Leather_tanneries_Fes.jpg
craft_copper.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Copper_Marrakech.jpg
craft_lantern.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_lantern.jpg
craft_door.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_door.jpg
craft_souk.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Souk_el_Had.jpg
craft_clay.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Pottery_Safi.jpg
craft_henna.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Henna_Morocco.jpg
craft_basket.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Woven_basket.jpg
craft_soap.jpg|craft|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_soap.jpg
arch_hassan2.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Hassan_II_Mosque.jpg
arch_qarawiyyin.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Qarawiyyin_Mosque.jpg
arch_koutoubia.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Koutoubia.jpg
arch_hassan_tower.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Hassan_Tower.jpg
arch_ben_youssef.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Ben_Youssef_Madrasa.jpg
arch_bahia.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Bahia_Palace.jpg
arch_badia.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Badi_Palace.jpg
arch_bab_mansour.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Bab_Mansour.jpg
arch_hassan_mosque.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Hassan_Tower_Rabat.jpg
arch_minaret.jpg|arch|https://commons.wikimedia.org/wiki/Special:FilePath/Minaret_Morocco.jpg
nature_high_atlas.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/High_Atlas.jpg
nature_rif.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Rif_Mountains.jpg
nature_merzouga.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Erg_Chebbi.jpg
nature_oasis.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Oasis_Ziz.jpg
nature_ouzoud.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Ouzoud_Falls.jpg
nature_cedar.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Cedars_Atlas.jpg
nature_argan.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Argan_tree.jpg
nature_beach_atlantic.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Atlantic_beach_Morocco.jpg
nature_beach_med.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Mediterranean_beach_Morocco.jpg
nature_dunes.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Sand_dunes_Morocco.jpg
nature_valley.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Dades_Valley.jpg
nature_sunset.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Desert_sunset_Morocco.jpg
nature_toubkal.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Toubkal.jpg
nature_lake.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Lake_Bin_El_Ouidane.jpg
nature_forest.jpg|nature|https://commons.wikimedia.org/wiki/Special:FilePath/Forest_Morocco.jpg
culture_djellaba.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Djellaba.jpg
culture_caftan.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Caftan_Morocco.jpg
culture_haik.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Haik.jpg
culture_andalusian.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Andalusian_music.jpg
culture_gnawa.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Gnawa_music.jpg
culture_amazigh.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Amazigh_music.jpg
culture_wedding.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_wedding.jpg
culture_souk.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_souk.jpg
culture_women.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_women_traditional.jpg
culture_men.jpg|culture|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_men_traditional.jpg
stay_riad.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Riad_Marrakech.jpg
stay_hotel_luxury.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Luxury_hotel_Morocco.jpg
stay_palace.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Moroccan_palace_hotel.jpg
stay_desert_camp.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Desert_camp_Merzouga.jpg
stay_guesthouse.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Guesthouse_Morocco.jpg
stay_modern_hotel.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Modern_hotel_Casablanca.jpg
stay_riad_fes.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Riad_Fes.jpg
stay_tent.jpg|stay|https://commons.wikimedia.org/wiki/Special:FilePath/Berber_tent.jpg
exp_hammam.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Hammam_Morocco.jpg
exp_spa.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Spa_Morocco.jpg
exp_camel_ride.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Camel_ride_Morocco.jpg
exp_horse_ride.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Horse_ride_Morocco.jpg
exp_desert_bivouac.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Bivouac_desert.jpg
exp_trekking.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Trekking_Atlas.jpg
exp_cycling.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Cycling_Morocco.jpg
exp_fishing.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Fishing_Morocco.jpg
exp_photography.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Photography_Morocco.jpg
exp_surf.jpg|exp|https://commons.wikimedia.org/wiki/Special:FilePath/Surf_Morocco.jpg
event_mawazine.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Mawazine_Festival.jpg
event_gnawa.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Gnawa_Festival.jpg
event_assilah.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Assilah_Festival.jpg
event_moussem.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Moussem_Morocco.jpg
event_souk.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Souk_Morocco.jpg
event_festival.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Festival_Morocco.jpg
event_fes_festival.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Fes_Festival.jpg
event_eid.jpg|event|https://commons.wikimedia.org/wiki/Special:FilePath/Eid_Morocco.jpg
transport_train.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/ONCF_train.jpg
transport_grand_taxi.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Grand_taxi_Morocco.jpg
transport_petit_taxi.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Petit_taxi_Morocco.jpg
transport_bus.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Bus_Morocco.jpg
transport_port.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Port_Morocco.jpg
transport_airport.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Airport_Morocco.jpg
transport_rental.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Car_rental_Morocco.jpg
transport_bike.jpg|transport|https://commons.wikimedia.org/wiki/Special:FilePath/Bike_Morocco.jpg
city_fes.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Fes_Medina.jpg
city_marrakech.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Marrakech_Jemaa_el_Fna.jpg
city_rabat.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Rabat_Morocco.jpg
city_agadir.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Agadir_beach.jpg
city_essaouira.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Essaouira_port.jpg
city_tangier.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Tangier_bay.jpg
city_larache.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Larache_Morocco.jpg
city_asilah.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Asilah_Morocco.jpg
city_meknes.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Meknes_Morocco.jpg
city_ouarzazate.jpg|city|https://commons.wikimedia.org/wiki/Special:FilePath/Ouarzazate.jpg
""".strip()

def make_session() -> requests.Session:
    session = requests.Session()
    session.headers.update({"User-Agent": "SirSirTravelMoroccoPhotoLibrary/2.0 (Wikimedia Commons licensed image audit; contact: project repository)"})
    return session

def _clean(value: str) -> str:
    return re.sub(r"<[^>]+>", "", value or "").strip()


def _query_for(filename: str, category: str) -> str:
    slug = Path(filename).stem.split("_", 1)[1].replace("_", " ")
    overrides = {
        "tagine meat": "Moroccan lamb tagine", "tagine chicken": "Moroccan chicken tagine",
        "mint tea": "Moroccan mint tea", "kaab ghazal": "Moroccan kaab el ghazal cookies",
        "grilled meat": "Moroccan mechoui roast lamb", "grilled fish": "Moroccan grilled fish",
        "souk vegetables": "Morocco souk vegetables market", "hassan2": "Hassan II Mosque Casablanca",
        "qarawiyyin": "Al Quaraouiyine Mosque Fez", "ben youssef": "Ben Youssef Madrasa Marrakech",
        "hassan mosque": "Hassan Tower Rabat", "high atlas": "High Atlas Mountains Morocco",
        "merzouga": "Erg Chebbi dunes Merzouga Morocco", "ouzoud": "Ouzoud waterfalls Morocco",
        "beach atlantic": "Atlantic coast beach Morocco", "beach med": "Mediterranean coast beach Morocco",
        "wedding": "Moroccan traditional wedding", "hotel luxury": "luxury hotel Morocco",
        "desert camp": "Sahara desert camp Morocco", "camel ride": "camel trekking Sahara Morocco",
        "horse ride": "horse riding Morocco", "fes festival": "Fez Festival of World Sacred Music Morocco",
        "grand taxi": "Morocco grand taxi", "petit taxi": "Morocco petit taxi",
        "jemaa el fna": "Jemaa el-Fnaa Marrakech square", "ouarzazate": "Ouarzazate Morocco city",
    }
    phrase = overrides.get(slug.lower(), slug)
    prefixes = {
        "food": "Moroccan food", "craft": "Moroccan traditional craft", "arch": "Morocco architecture",
        "nature": "Morocco landscape nature", "culture": "Moroccan culture tradition",
        "stay": "Morocco accommodation", "exp": "Morocco tourism activity",
        "event": "Morocco festival event", "transport": "Morocco transport", "city": "Morocco city",
    }
    return f'{prefixes[category]} "{phrase}"'


def _license_metadata(ext: dict) -> dict:
    def field(key: str) -> str:
        return _clean(str(ext.get(key, {}).get("value", "")))
    license_name = field("LicenseShortName") or field("UsageTerms")
    if not ALLOWED_LICENSE.match(license_name) or re.search(r"\b(?:NC|ND)\b", license_name, re.I):
        raise ValueError(f"License not accepted (only CC BY-SA or CC0): {license_name or 'missing license metadata'}")
    license_url = field("LicenseUrl")
    if not re.match(r"^https?://creativecommons\.org/(?:licenses/by-sa/|publicdomain/zero/)", license_url, re.I):
        raise ValueError(f"Missing or invalid Creative Commons license URL: {license_url or 'missing'}")
    author = field("Artist")
    if not author:
        raise ValueError("Missing creator/author attribution metadata")
    return {
        "author": author,
        "license": license_name, "license_url": license_url,
        "attribution": field("Attribution") or field("Credit") or author,
    }


TARGET_GROUPS = {
    "food_tagine_meat": [("tagine", "tajine"), ("lamb", "meat", "viande", "agneau", "beef")],
    "food_tagine_chicken": [("tagine", "tajine"), ("chicken", "poulet")],
    "food_tanjia": [("tanjia", "tangia")],
    "food_baghrir": [("baghrir", "beghrir")],
    "food_kaab_ghazal": [("kaab", "kaab el ghazal", "gazelle horn")],
    "food_grilled_meat": [("mechoui", "grilled meat", "roast lamb")],
    "food_grilled_fish": [("fish", "poisson"), ("grilled", "grill")],
    "food_souk_vegetables": [("vegetable", "vegetables", "legume"), ("market", "souk")],
    "craft_zellige": [("zellige", "mosaic tile", "moroccan tile")],
    "craft_pottery": [("pottery", "ceramic", "ceramics", "poterie")],
    "craft_leather": [("leather", "tannery", "tanner", "cuir")],
    "craft_copper": [("copper", "metalwork", "brass")],
    "craft_lantern": [("lantern", "lamp", "lampe")],
    "craft_door": [("door", "porte"), ("moroccan", "fes", "marrakech")],
    "craft_clay": [("clay", "pottery", "poterie")],
    "craft_henna": [("henna", "henné")],
    "craft_basket": [("basket", "baskets", "woven")],
    "craft_soap": [("soap", "savon")],
    "arch_hassan2": [("hassan ii", "hassan 2"), ("mosque", "mosquée")],
    "arch_qarawiyyin": [("qarawiyyin", "quaraouiyine", "al qarawiyyin")],
    "arch_hassan_tower": [("hassan",), ("tower", "tour")],
    "arch_ben_youssef": [("ben youssef",), ("madrasa", "medersa")],
    "arch_bahia": [("bahia",), ("palace", "palais")],
    "arch_badia": [("badi", "badia"), ("palace", "palais")],
    "arch_bab_mansour": [("bab mansour",), ("meknes", "morocco")],
    "arch_hassan_mosque": [("hassan",), ("mosque", "mosquée")],
    "arch_minaret": [("minaret",), ("morocco", "marrakech", "rabat", "fes")],
    "nature_high_atlas": [("high atlas", "haut atlas", "atlas mountains")],
    "nature_rif": [("rif",), ("mountain", "mountains", "montagne")],
    "nature_merzouga": [("merzouga", "erg chebbi", "sahara dunes")],
    "nature_oasis": [("oasis",), ("morocco", "maroc", "ziz")],
    "nature_ouzoud": [("ouzoud",), ("waterfall", "falls", "cascade")],
    "nature_argan": [("argan",), ("tree", "trees", "forest")],
    "nature_beach_atlantic": [("atlantic",), ("beach", "coast", "ocean")],
    "nature_beach_med": [("mediterranean",), ("beach", "coast", "plage")],
    "nature_dunes": [("dune", "dunes"), ("sand", "sahara", "morocco")],
    "nature_valley": [("dades", "valley", "gorge"), ("morocco", "maroc")],
    "nature_sunset": [("sunset", "coucher de soleil"), ("morocco", "mehdia", "beach")],
    "nature_toubkal": [("toubkal",), ("mountain", "national park", "atlas")],
    "nature_lake": [("lake", "lac"), ("morocco", "maroc", "bin el ouidane")],
    "nature_forest": [("forest", "woodland", "forêt"), ("morocco", "maroc", "cedar")],
    "culture_haik": [("haik", "hayek", "haïk")],
    "culture_andalusian": [("andalusian", "andalou"), ("music", "musician")],
    "culture_gnawa": [("gnawa", "gnaoua")],
    "culture_amazigh": [("amazigh", "berber"), ("woman", "women", "costume", "dress", "music")],
    "culture_wedding": [("wedding", "marriage", "mariage"), ("moroccan", "maroc")],
    "culture_souk": [("souk", "market"), ("morocco", "maroc", "marrakech", "fes")],
    "culture_women": [("woman", "women", "berber woman"), ("morocco", "maroc", "berber")],
    "culture_men": [("man", "men", "homme"), ("morocco", "maroc", "traditional")],
    "stay_riad": [("riad",), ("marrakech", "morocco", "maroc")],
    "stay_hotel_luxury": [("hotel",), ("luxury", "luxurious", "resort"), ("morocco", "maroc")],
    "stay_palace": [("palace", "palais"), ("hotel", "riad", "morocco")],
    "stay_desert_camp": [("camp", "bivouac", "tent"), ("desert", "sahara", "merzouga")],
    "stay_guesthouse": [("guesthouse", "guest house", "maison d'hôtes"), ("morocco", "maroc")],
    "stay_modern_hotel": [("hotel",), ("modern", "contemporary"), ("morocco", "maroc")],
    "stay_riad_fes": [("riad",), ("fes", "fez")],
    "stay_tent": [("tent", "tente"), ("berber", "amazigh", "sahara", "morocco")],
    "exp_hammam": [("hammam",), ("morocco", "maroc", "traditional")],
    "exp_spa": [("spa",), ("morocco", "maroc", "marrakech")],
    "exp_camel_ride": [("camel",), ("ride", "trekking", "sahara", "merzouga")],
    "exp_horse_ride": [("horse",), ("ride", "riding", "equestrian")],
    "exp_desert_bivouac": [("bivouac", "camp", "camping"), ("desert", "sahara")],
    "exp_trekking": [("trekking", "hiking", "randonnée"), ("atlas", "morocco", "maroc")],
    "exp_cycling": [("cycling", "bicycle", "bike", "cyclisme"), ("morocco", "maroc", "atlas")],
    "exp_fishing": [("fishing", "angling", "pêche"), ("morocco", "maroc", "mehdia")],
    "exp_photography": [("photography", "photographer", "photographie"), ("morocco", "maroc")],
    "exp_surf": [("surf", "surfing"), ("morocco", "maroc", "taghazout", "essaouira")],
    "event_mawazine": [("mawazine",), ("festival", "concert", "rabat")],
    "event_gnawa": [("gnawa", "gnaoua"), ("festival", "music", "essaouira")],
    "event_assilah": [("assilah",), ("festival", "moussem", "arts")],
    "event_moussem": [("moussem",), ("festival", "morocco", "maroc")],
    "event_souk": [("souk", "market"), ("festival", "morocco", "maroc", "marrakech")],
    "event_festival": [("festival", "folklore", "moussem"), ("morocco", "fes", "rabat")],
    "event_fes_festival": [("fes", "fez"), ("festival", "music", "sacred")],
    "event_eid": [("eid", "aid"), ("morocco", "maroc", "celebration")],
    "transport_train": [("train", "railway", "oncf")],
    "transport_grand_taxi": [("grand taxi", "taxi"), ("morocco", "maroc")],
    "transport_petit_taxi": [("petit taxi", "taxi"), ("morocco", "maroc")],
    "transport_bus": [("bus", "coach"), ("morocco", "maroc", "city")],
    "transport_port": [("port", "harbour", "harbor"), ("morocco", "tanger", "tangier")],
    "transport_airport": [("airport", "aéroport"), ("morocco", "casablanca", "marrakech", "rabat")],
    "transport_rental": [("car rental", "rental car", "location de voiture"), ("morocco", "maroc")],
    "transport_bike": [("bicycle", "bike", "cycling"), ("morocco", "maroc", "marrakech", "agadir", "fes")],
    "city_agadir": [("agadir",), ("city", "beach", "port", "medina", "panorama", "skyline")],
    "city_essaouira": [("essaouira",), ("city", "medina", "port", "ramparts", "street")],
    "city_asilah": [("asilah",), ("city", "medina", "street", "ramparts")],
    "city_meknes": [("meknes",), ("city", "medina", "bab", "morocco")],
    "city_ouarzazate": [("ouarzazate",), ("city", "kasbah", "morocco", "maroc")],
}

def _candidate_text(page: dict, info: dict) -> str:
    ext = info.get("extmetadata", {})
    description = _clean(str(ext.get("ImageDescription", {}).get("value", "")))
    categories = _clean(str(ext.get("Categories", {}).get("value", "")))
    credit = _clean(str(ext.get("Credit", {}).get("value", "")))
    return " ".join((page.get("title", ""), description, categories, credit)).lower()

def _matches_target(filename: str, page: dict, info: dict) -> bool:
    text = _candidate_text(page, info)
    groups = TARGET_GROUPS.get(Path(filename).stem)
    if groups is None:
        slug = Path(filename).stem.split("_", 1)[1].replace("_", " ").lower()
        words = [w for w in re.findall(r"[a-z0-9]+", slug) if w not in {"morocco", "traditional"}]
        groups = [(w,) for w in words]
    def contains_term(term: str) -> bool:
        pattern = r"(?<![a-z0-9])" + re.escape(term.lower()).replace(r"\\ ", r"\\s+") + r"(?![a-z0-9])"
        return re.search(pattern, text) is not None
    return all(any(contains_term(term) for term in alternatives) for alternatives in groups)

def _find_commons_image(session: requests.Session, filename: str, category: str) -> dict:
    phrase = _query_for(filename, category)
    slug = Path(filename).stem.split("_", 1)[1].replace("_", " ")
    query_variants = list(dict.fromkeys([phrase, slug + " Morocco", slug]))
    candidates = {}
    rejected = []
    for query in query_variants:
        response = session.get("https://commons.wikimedia.org/w/api.php", params={
            "action": "query", "format": "json", "formatversion": 2,
            "generator": "search", "gsrsearch": "filetype:bitmap " + query,
            "gsrnamespace": 6, "gsrlimit": 30, "prop": "imageinfo",
            "iiprop": "url|extmetadata", "iiurlwidth": MAX_WIDTH,
        }, timeout=TIMEOUT)
        response.raise_for_status()
        pages = response.json().get("query", {}).get("pages", [])
        for page in pages:
            infos = page.get("imageinfo") or []
            if not infos:
                continue
            info = infos[0]
            title = page.get("title", "")
            if title in candidates:
                continue
            try:
                license_data = _license_metadata(info.get("extmetadata", {}))
            except ValueError as exc:
                rejected.append(f"{title}: {exc}")
                continue
            if not _matches_target(filename, page, info):
                rejected.append(f"{title}: rejected because title/description does not match target")
                continue
            source_page = info.get("descriptionurl", "")
            file_url = info.get("url", "")
            if (not source_page or source_page in USED_SOURCE_PAGES
                    or not source_page.startswith("https://commons.wikimedia.org/wiki/File:")
                    or not file_url.startswith("https://upload.wikimedia.org/")):
                rejected.append(f"{title}: missing/duplicate Commons page or original file URL")
                continue
            image_url = info.get("thumburl") or file_url
            if image_url:
                candidates[title] = {
                    "commons_filename": title.removeprefix("File:"),
                    "source_page": source_page,
                    "source_file_url": file_url,
                    "download_url": image_url, **license_data,
                }
        if candidates:
            break
        time.sleep(0.8)
    if not candidates:
        detail = "; ".join(rejected[:4]) or "No relevant Commons image pages found"
        raise ValueError(f"No relevant CC BY-SA/CC0 Commons image found for {filename}. {detail}")
    chosen = sorted(candidates.values(), key=lambda item: (
        "CC BY-SA" not in item["license"], len(item["commons_filename"])
    ))[0]
    return chosen

def _compress_image(content: bytes) -> tuple[bytes, int, int]:
    with Image.open(BytesIO(content)) as source:
        source.verify()
    with Image.open(BytesIO(content)) as source:
        original = source.convert("RGB")
        for max_dimension in (MAX_WIDTH, 960, 840, 720, 600):
            image = original.copy()
            image.thumbnail((max_dimension, min(MAX_HEIGHT, max_dimension)), Image.Resampling.LANCZOS)
            for quality in (84, 78, 72, 66, 60, 54, 48, 42, 36):
                output = BytesIO()
                image.save(output, format="JPEG", quality=quality, optimize=True, progressive=True)
                if output.tell() <= MAX_BYTES:
                    return output.getvalue(), image.width, image.height
    raise ValueError("Image cannot be compressed below 5,000,000 bytes after resizing to at most 1080x1080")

def download_one(session: requests.Session, filename: str, category: str, _legacy_url: str) -> dict:
    last_error = "unknown error"
    for attempt in range(MAX_ATTEMPTS):
        try:
            metadata = _find_commons_image(session, filename, category)
            response = session.get(metadata.pop("download_url"), timeout=TIMEOUT)
            response.raise_for_status()
            content_type = response.headers.get("Content-Type", "").lower()
            if not content_type.startswith("image/"):
                raise ValueError(f"Non-image response: Content-Type={content_type!r}")
            encoded, width, height = _compress_image(response.content)
            digest = hashlib.sha256(encoded).hexdigest()
            if digest in USED_SHA256:
                raise ValueError(f"Duplicate image content detected (SHA-256 {digest})")
            target = STAGING / category / filename
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(encoded)
            USED_SHA256.add(digest)
            USED_SOURCE_PAGES.add(metadata["source_page"])
            return {
                "filename": filename, "category": category,
                "path": str((OUTPUT / category / filename).relative_to(ROOT)),
                **metadata, "width": width, "height": height,
                "bytes": target.stat().st_size, "sha256": digest,
            }
        except requests.HTTPError as exc:
            status = exc.response.status_code if exc.response is not None else 0
            last_error = f"HTTP {status}: {exc}"
            if status in (400, 401, 403, 404):
                raise RuntimeError(last_error) from exc
            if status == 429:
                retry_after = exc.response.headers.get("Retry-After", "") if exc.response is not None else ""
                try:
                    delay = min(120, max(5, int(retry_after)))
                except (TypeError, ValueError):
                    delay = min(90, RETRY_DELAYS[min(attempt, len(RETRY_DELAYS)-1)] * 2)
            elif status >= 500 or status == 0:
                delay = RETRY_DELAYS[min(attempt, len(RETRY_DELAYS)-1)]
            else:
                raise RuntimeError(last_error) from exc
            logging.warning("%s attempt %d/%d: %s; waiting %ss", filename, attempt + 1, MAX_ATTEMPTS, last_error, delay)
            if attempt < MAX_ATTEMPTS - 1:
                time.sleep(delay + random.uniform(0, 1))
        except (requests.RequestException, UnidentifiedImageError, OSError, KeyError) as exc:
            last_error = f"{type(exc).__name__}: {exc}"
            logging.warning("%s attempt %d/%d failed: %s", filename, attempt + 1, MAX_ATTEMPTS, last_error)
            if attempt < MAX_ATTEMPTS - 1:
                time.sleep(RETRY_DELAYS[min(attempt, len(RETRY_DELAYS)-1)] + random.uniform(0, 1))
        except ValueError:
            raise
    raise RuntimeError(last_error)

def _handle_stop(_signum, _frame):
    global STOP_REQUESTED
    STOP_REQUESTED = True
    logging.warning("Stop signal received; saving partial manifest and failures before exit.")

def main() -> int:
    global USED_SOURCE_PAGES, USED_SHA256
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    REPORTS.mkdir(parents=True, exist_ok=True)
    for attempt, delay in enumerate((0, 5, 15), 1):
        try:
            socket.getaddrinfo("commons.wikimedia.org", 443)
            break
        except socket.gaierror as exc:
            logging.error("Wikimedia DNS preflight %d/3 failed: %s", attempt, exc)
            if attempt == 3:
                raise SystemExit("Wikimedia DNS unavailable after 3 preflight attempts; no images were downloaded.") from exc
            time.sleep(delay)
    signal.signal(signal.SIGTERM, _handle_stop)
    signal.signal(signal.SIGINT, _handle_stop)
    session = make_session()
    manifest, failures = [], []
    entries = [line.split("|", 2) for line in SOURCES.splitlines() if line.strip()]
    expected = {"food":15,"craft":12,"arch":10,"nature":15,"culture":10,"stay":8,"exp":10,"event":8,"transport":8,"city":10}
    inventory = {}
    for filename, category, _url in entries:
        inventory[category] = inventory.get(category, 0) + 1
    if len(entries) != 106 or inventory != expected:
        raise SystemExit(f"Inventory mismatch: count={len(entries)}, categories={inventory}")
    shutil.rmtree(STAGING, ignore_errors=True)
    STAGING.mkdir(parents=True, exist_ok=True)
    for index, (filename, category, url) in enumerate(entries, 1):
        if STOP_REQUESTED:
            break
        logging.info("[%d/106] %s", index, filename)
        try:
            manifest.append(download_one(session, filename, category, url))
        except Exception as exc:
            failures.append({"filename": filename, "category": category, "url": url, "error": str(exc)})
            logging.error("Rejected %s: %s", filename, exc)
        if index < len(entries) and not STOP_REQUESTED:
            time.sleep(REQUEST_GAP_SECONDS)
    counts = {}
    for item in manifest:
        counts[item["category"]] = counts.get(item["category"], 0) + 1
    complete = (
        len(manifest) == 106 and not failures and not STOP_REQUESTED
        and counts == expected
        and len({x["source_page"] for x in manifest}) == 106
        and len({x["sha256"] for x in manifest}) == 106
        and all(x["source_file_url"].startswith("https://upload.wikimedia.org/") for x in manifest)
        and all(x["license_url"].startswith(("https://creativecommons.org/licenses/by-sa/", "http://creativecommons.org/licenses/by-sa/", "https://creativecommons.org/publicdomain/zero/", "http://creativecommons.org/publicdomain/zero/")) for x in manifest)
        and all(x["bytes"] <= MAX_BYTES and x["width"] <= MAX_WIDTH and x["height"] <= MAX_HEIGHT for x in manifest)
    )
    if complete:
        shutil.rmtree(OUTPUT, ignore_errors=True)
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        shutil.move(str(STAGING), str(OUTPUT))
        logging.info("All 106 images passed strict validation; atomically replaced collection.")
    payload = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "source": "Wikimedia Commons", "source_policy": "Every image links to its Commons file page and original file URL; title, description and Commons categories must match the target.",
        "accepted_licenses": ["CC BY-SA", "CC0"],
        "expected_count": 106, "downloaded_count": len(manifest),
        "failure_count": len(failures), "category_counts": counts,
        "max_bytes": MAX_BYTES, "max_width": MAX_WIDTH, "max_height": MAX_HEIGHT,
        "complete": complete, "images": manifest,
    }
    MANIFEST_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    FAILURES_PATH.write_text(json.dumps(failures, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    logging.info("Finished: %d/106 relevant licensed images; %d failures; complete=%s", len(manifest), len(failures), complete)
    return 0 if complete else 2

if __name__ == "__main__":
    raise SystemExit(main())
