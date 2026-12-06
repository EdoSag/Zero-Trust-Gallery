"""Builds assets/places/places.tsv.gz, the city list ZT Gallery uses to
name the place a photo was taken at, on the phone.

Source: GeoNames (https://www.geonames.org), "cities5000" (every city
with 5,000 people or more) and the country list, licensed CC BY 4.0. The
copy used here is the one inside the Python package `geonamescache`:

    pip download geonamescache --no-deps -d /tmp/gn
    unzip /tmp/gn/geonamescache-*.whl -d /tmp/gn
    python3 tool/build_places.py /tmp/gn/geonamescache/data

One line per city, tab separated:
    name, Hebrew name (may be empty), search form (may be empty),
    country code, latitude, longitude, 1 for a large city else 0
then, after a line holding only "#", one line per country:
    code, English name, Hebrew name (may be empty)
"""

import gzip
import json
import re
import sys
import unicodedata

HEBREW = re.compile("[א-ת]")
# Vowel points, Latin letters: a transliteration or a pointed form, not
# the everyday Hebrew name.
NOT_PLAIN = re.compile("[֑-ׇA-Za-zʼ]")

# A city this large is named next to a smaller place close to it
# ("Boulogne-Billancourt, Paris").
LARGE = 300_000

COUNTRIES_HE = {
    "IL": "ישראל", "PS": "הרשות הפלסטינית", "JO": "ירדן", "EG": "מצרים",
    "LB": "לבנון", "SY": "סוריה", "CY": "קפריסין", "TR": "טורקיה",
    "GR": "יוון", "IT": "איטליה", "FR": "צרפת", "ES": "ספרד",
    "PT": "פורטוגל", "DE": "גרמניה", "AT": "אוסטריה", "CH": "שווייץ",
    "NL": "הולנד", "BE": "בלגיה", "LU": "לוקסמבורג", "GB": "בריטניה",
    "IE": "אירלנד", "IS": "איסלנד", "NO": "נורווגיה", "SE": "שוודיה",
    "FI": "פינלנד", "DK": "דנמרק", "PL": "פולין", "CZ": "צ'כיה",
    "SK": "סלובקיה", "HU": "הונגריה", "RO": "רומניה", "BG": "בולגריה",
    "HR": "קרואטיה", "SI": "סלובניה", "RS": "סרביה", "ME": "מונטנגרו",
    "BA": "בוסניה והרצגובינה", "MK": "מקדוניה הצפונית", "AL": "אלבניה",
    "MT": "מלטה", "EE": "אסטוניה", "LV": "לטביה", "LT": "ליטא",
    "UA": "אוקראינה", "BY": "בלארוס", "MD": "מולדובה", "RU": "רוסיה",
    "GE": "גאורגיה", "AM": "ארמניה", "AZ": "אזרבייג'ן", "US": "ארצות הברית",
    "CA": "קנדה", "MX": "מקסיקו", "CU": "קובה", "DO": "הרפובליקה הדומיניקנית",
    "JM": "ג'מייקה", "CR": "קוסטה ריקה", "PA": "פנמה", "GT": "גואטמלה",
    "BR": "ברזיל", "AR": "ארגנטינה", "CL": "צ'ילה", "PE": "פרו",
    "CO": "קולומביה", "EC": "אקוודור", "BO": "בוליביה", "UY": "אורוגוואי",
    "PY": "פרגוואי", "VE": "ונצואלה", "CN": "סין", "JP": "יפן",
    "KR": "קוריאה הדרומית", "KP": "קוריאה הצפונית", "TW": "טייוואן",
    "HK": "הונג קונג", "IN": "הודו", "NP": "נפאל", "LK": "סרי לנקה",
    "TH": "תאילנד", "VN": "וייטנאם", "KH": "קמבודיה", "LA": "לאוס",
    "MM": "מיאנמר", "MY": "מלזיה", "SG": "סינגפור", "ID": "אינדונזיה",
    "PH": "הפיליפינים", "AU": "אוסטרליה", "NZ": "ניו זילנד",
    "AE": "איחוד האמירויות", "SA": "ערב הסעודית", "QA": "קטר",
    "BH": "בחריין", "KW": "כווית", "OM": "עומאן", "IQ": "עיראק",
    "IR": "איראן", "MA": "מרוקו", "TN": "תוניסיה", "DZ": "אלג'יריה",
    "ET": "אתיופיה", "KE": "קניה", "TZ": "טנזניה", "UG": "אוגנדה",
    "ZA": "דרום אפריקה", "NG": "ניגריה", "GH": "גאנה", "MV": "המלדיביים",
    "SC": "סיישל", "MU": "מאוריציוס", "KZ": "קזחסטן", "UZ": "אוזבקיסטן",
    "MC": "מונקו", "AD": "אנדורה", "LI": "ליכטנשטיין", "SM": "סן מרינו",
    "VA": "ותיקן", "XK": "קוסובו", "PK": "פקיסטן", "BD": "בנגלדש",
    "MN": "מונגוליה", "ZW": "זימבבואה", "NA": "נמיביה", "BW": "בוטסואנה",
    "RW": "רואנדה", "SN": "סנגל", "MG": "מדגסקר",
}


def hebrew(city):
    plain = [
        a
        for a in city["alternatenames"]
        if HEBREW.search(a) and not NOT_PLAIN.search(a)
    ]
    if not plain:
        return ""
    # Yiddish spellings lean on alef, ayin and doubled letters; the
    # everyday Hebrew name has the fewest, and the fuller one wins a tie.
    return sorted(
        plain,
        key=lambda a: (
            a.count("א") + a.count("ע") + 2 * a.count("יי") + 2 * a.count("וו"),
            -len(a),
        ),
    )[0]


def folded(name):
    out = "".join(
        ch
        for ch in unicodedata.normalize("NFKD", name)
        if not unicodedata.combining(ch)
    )
    out = re.sub("[‘’`'ʼʻ]", "", out).lower()
    return "" if out == name.lower() else out


def clean(text):
    return re.sub(r"[\t\n\r]", " ", text).strip()


def main(data):
    cities = json.load(open(f"{data}/cities5000.json", encoding="utf-8"))
    countries = json.load(open(f"{data}/countries.json", encoding="utf-8"))
    rows = sorted(
        cities.values(), key=lambda c: (c["countrycode"], c["name"], c["geonameid"])
    )
    lines = []
    for c in rows:
        lines.append(
            "\t".join(
                [
                    clean(c["name"]),
                    clean(hebrew(c)),
                    clean(folded(c["name"])),
                    c["countrycode"],
                    f"{c['latitude']:.4f}",
                    f"{c['longitude']:.4f}",
                    "1" if c["population"] >= LARGE else "0",
                ]
            )
        )
    lines.append("#")
    for code in sorted(countries):
        lines.append(
            "\t".join([code, clean(countries[code]["name"]), COUNTRIES_HE.get(code, "")])
        )
    raw = ("\n".join(lines) + "\n").encode("utf-8")
    with open("assets/places/places.tsv.gz", "wb") as out:
        # mtime 0: the same input gives the same file.
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, compresslevel=9) as gz:
            gz.write(raw)
    print(f"{len(rows)} cities, {len(countries)} countries, {len(raw)} bytes")


if __name__ == "__main__":
    main(sys.argv[1])
