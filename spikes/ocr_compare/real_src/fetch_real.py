"""Fetches real, public-domain scanned pages that people proofread against the scan
(Wikisource, "validated" level), with their transcription as the ground truth.

  python fetch_real.py <out dir>

For every page in PAGES it writes
    <out>/img/<name>.jpg      the page picture (as Wikimedia renders it, WIDTH px wide)
    <out>/truth/<name>.txt    the transcription, cleaned of wiki markup
    <out>/truth/<name>.json   a one-paragraph structure file (the eval tool needs one;
                              there is no structural truth for these pages)
    <out>/sources.md          where every page comes from

Only public sources, only read. Spike only; never imported by mobile/.
"""
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

UA = 'ocr-page-fetch/1.0 (read only)'

# (name, wikisource language, title of the Page: page, picture width)
PAGES = [
    ('r_ar_qutb61', 'ar', 'صفحة:معركة الإسلام والرأسمالية (1952) - سيد قطب.pdf/61', 1240),
    ('r_ar_qutb71', 'ar', 'صفحة:معركة الإسلام والرأسمالية (1952) - سيد قطب.pdf/71', 1240),
    ('r_ar_amthal177', 'ar', 'صفحة:الأمثال العامية- مشروحة ومرتبة على الحرف الأول من المثل (الطبعة الثانية).pdf/177', 1240),
    ('r_ar_amthal531', 'ar', 'صفحة:الأمثال العامية- مشروحة ومرتبة على الحرف الأول من المثل (الطبعة الثانية).pdf/531', 1240),
    ('r_ar_lab36', 'ar', 'صفحة:لعب العرب (الطبعة الأولى).pdf/36', 1240),
    ('r_tr_biyogaz9', 'tr', 'Sayfa:Biyogaz Üretiminde Kullanılabilen Materyaller ve Biyogazın Kullanım Alanları.pdf/9', 1654),
    ('r_tr_madonna25', 'tr', 'Sayfa:Kürk Mantolu Madonna.djvu/25', 1240),
    ('r_tr_madonna107', 'tr', 'Sayfa:Kürk Mantolu Madonna.djvu/107', 1240),
    ('r_tr_covid', 'tr', 'Sayfa:Havayolları için Covid-19 tedbiri.jpg', 1240),
    ('r_tr_mektup', 'tr', "Sayfa:Sabahattin Ali'nin Atatürk'e mektubu.jpg", 1240),
    ('r_en_uksign14', 'en', 'Page:UK Traffic Signs Manual - Chapter 3 Regulatory Signs. 2008 (Second Impression 2008).pdf/14', 1654),
    ('r_en_uksign15', 'en', 'Page:UK Traffic Signs Manual - Chapter 3 Regulatory Signs. 2008 (Second Impression 2008).pdf/15', 1654),
    ('r_en_indian228', 'en', 'Page:The American Indian.djvu/228', 1240),
    ('r_en_dnb152', 'en', 'Page:Dictionary of National Biography. Errata (1904).djvu/152', 1654),
]

NS = {'ar': 'صفحة:', 'tr': 'Sayfa:', 'en': 'Page:'}


def api(lang, **params):
    params['format'] = 'json'
    url = f'https://{lang}.wikisource.org/w/api.php?' + urllib.parse.urlencode(params)
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': UA}), timeout=60) as r:
                return json.load(r)
        except Exception:
            time.sleep(5 * (attempt + 1))   # the sites ask for patience (rate limit)
    raise RuntimeError('api failed: ' + url[:120])


def get(url, to):
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': UA}), timeout=120) as r:
                to.write_bytes(r.read())
                return
        except Exception:
            time.sleep(5 * (attempt + 1))
    raise RuntimeError('download failed: ' + url[:120])


def clean(wikitext):
    """The text of the page as printed: markup, page header and footer notes removed
    except for the words of a running head (they are printed on the page)."""
    t = wikitext
    level = re.search(r'pagequality level="(\d)"', t)
    # the running head templates keep their words
    t = re.sub(r'\{\{(?:rh|RunningHeader|running header)\|([^{}]*)\}\}',
               lambda m: ' '.join(p.strip() for p in m.group(1).split('|') if p.strip() and '=' not in p), t, flags=re.I)
    t = re.sub(r'</?noinclude>', '', t)
    t = re.sub(r'<pagequality[^>]*/>', '', t)
    t = re.sub(r'<div[^>]*>|</div>', '', t)
    t = re.sub(r'<ref[^>]*>.*?</ref>', '', t, flags=re.S)
    t = re.sub(r'<references\s*/>', '', t)
    t = re.sub(r'<br\s*/?>', '\n', t)
    t = re.sub(r'<[^>]+>', '', t)
    # joined hyphenated words across the break of a line or a page
    t = re.sub(r'\{\{(?:hws|hwe|hyphenated word start|hyphenated word end)\|([^{}|]*)\|?[^{}]*\}\}', r'\1', t, flags=re.I)
    for _ in range(4):  # nested simple templates: {{c|text}}, {{sc|text}}, {{larger|..}}
        t = re.sub(r'\{\{(?:c|center|sc|smaller|larger|x-larger|xx-larger|u|dropinitial|di|fine block|block|nop|ts|bold|b|i|em|fqm|lang)\|([^{}]*)\}\}',
                   lambda m: m.group(1).split('|')[-1], t, flags=re.I)
    t = re.sub(r'\{\{(?:nop|-|clear|pb|dhr|hr)\}\}', '', t, flags=re.I)
    t = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r'\1', t)
    t = re.sub(r"'{2,}", '', t)
    t = re.sub(r'^[=]+\s*(.*?)\s*[=]+\s*$', r'\1', t, flags=re.M)
    t = re.sub(r'^\s*[*#:;]+\s*', '', t, flags=re.M)
    t = re.sub(r'\{\{[^{}]*\}\}', '', t)           # anything left: dropped
    t = re.sub(r'\{\|.*?\|\}', lambda m: re.sub(r'\|[-}+]|^\s*[|!]\s*', ' ', m.group(0), flags=re.M), t, flags=re.S)
    t = re.sub(r'&nbsp;', ' ', t)
    t = re.sub(r'[ \t]+', ' ', t)
    t = re.sub(r'\n\s*\n\s*\n+', '\n\n', t).strip()
    return t, int(level.group(1)) if level else None


def main(out):
    out = Path(out)
    (out / 'img').mkdir(parents=True, exist_ok=True)
    (out / 'truth').mkdir(parents=True, exist_ok=True)
    sources = ['# Sources of the real pages\n',
               'Public-domain or freely licensed scans, with a transcription that volunteers proofread '
               'against the scan (Wikisource "validated" level). Fetched read-only.\n']
    for name, lang, title, width in PAGES:
        if (out / 'img' / f'{name}.jpg').exists() and (out / 'truth' / f'{name}.txt').exists():
            sources.append(f'- `{name}`: {lang}.wikisource.org, `{title}`')
            continue
        data = api(lang, action='query', titles=title, prop='revisions', rvprop='content', rvslots='main')
        page = next(iter(data['query']['pages'].values()))
        if 'revisions' not in page:
            print(name, 'NO PAGE')
            continue
        wikitext = page['revisions'][0]['slots']['main']['*']
        text, level = clean(wikitext)
        # the picture: file name without the namespace and the /N page number
        bare = title.split(':', 1)[1]
        m = re.match(r'(.*)/(\d+)$', bare)
        filename, pageno = (m.group(1), int(m.group(2))) if m else (bare, None)
        params = dict(action='query', titles='File:' + filename, prop='imageinfo', iiprop='url|size', iiurlwidth=width)
        if pageno:
            params['iiurlparam'] = f'page{pageno}-{width}px'
        info = api(lang if False else 'commons', **params) if False else None
        # the files live on Commons (or locally); ask the wiki, which answers for both
        img = api(lang, **params)
        ipage = next(iter(img['query']['pages'].values()))
        ii = (ipage.get('imageinfo') or [None])[0]
        if not ii:
            print(name, 'NO IMAGE', ipage.get('title'))
            continue
        url = ii.get('thumburl') or ii['url']
        get(url, out / 'img' / f'{name}.jpg')
        (out / 'truth' / f'{name}.txt').write_text(text, encoding='utf-8', newline='\n')
        (out / 'truth' / f'{name}.json').write_text(
            json.dumps({'dir': 'rtl' if lang == 'ar' else 'ltr', 'blocks': [{'type': 'paragraph', 'text': text}]}, ensure_ascii=False), encoding='utf-8')
        words = len(text.split())
        print(f'{name:18s} level {level} words {words:4d}  {url[:90]}')
        sources.append(f'- `{name}`: {lang}.wikisource.org, `{title}` (quality level {level}), picture {url}')
        time.sleep(4)
    (out / 'sources.md').write_text('\n'.join(sources) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main(sys.argv[1])
