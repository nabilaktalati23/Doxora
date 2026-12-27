# -*- coding: utf-8 -*-
"""The structured corpus of the OCR layout study (2026-12-18).

Every page is built from items that carry their own structure, so the ground truth
is exact: the same data is drawn (HTML, rendered by headless Edge at A4, 200 dpi) and
written as `truth/<name>.json` (the blocks in reading order, with their type) and as
`truth/<name>.txt` (the text in reading order). The text is invented (names, numbers
and addresses are fictional).

Items:
  ("header", text)  ("footer", text)  ("pagenum", text)   running head / foot / page number
  ("h1", text) ("h2", text)                                headings
  ("p", text)                                              a paragraph
  ("ul", [text, ...]) ("ol", [text, ...])                  lists; the marker is part of what is printed
  ("table", [[cell, ...], ...], ruled)                     a table; ruled draws its lines
  ("cols", [[item, ...], [item, ...]])                     columns, in READING order (the first
                                                           one is the right one in a right-to-left page)

    python structured.py <work dir>
"""
import html
import json
import subprocess
import sys
from pathlib import Path

EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
W, H = 1654, 2339
SCALE = 200 / 96

AR_DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")

PAGES = {
    # ------------------------------------------------------------------ Arabic
    "s_ar_report": dict(dir="rtl", font="Tahoma", size=11, items=[
        ("header", "شركة النور للخدمات – تقرير ربع سنوي"),
        ("h1", "تقرير الأداء للربع الأول"),
        ("h2", "أولاً: نظرة عامة"),
        ("p", "شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد، إذ ارتفع عددهم بنسبة 18% مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شهر فبراير."),
        ("p", "كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 ساعة، وهو ما انعكس إيجاباً على مستوى رضا العملاء."),
        ("h2", "ثانياً: أهم الإنجازات"),
        ("ul", ["• افتتاح فرعين جديدين في إسطنبول وأنقرة.", "• تدريب 45 موظفاً على نظام إدارة العلاقات.", "• خفض تكاليف التشغيل بمقدار 7%.", "• الحصول على شهادة الجودة الدولية."]),
        ("h2", "ثالثاً: الخطوات القادمة"),
        ("ol", ["1- استكمال دراسة السوق في المنطقة الجنوبية.", "2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.", "3- رفع تقرير المتابعة إلى مجلس الإدارة."]),
        ("footer", "سري – للاستخدام الداخلي فقط"),
        ("pagenum", "1"),
    ]),
    "s_ar_table": dict(dir="rtl", font="Traditional Arabic", size=15, items=[
        ("header", "بلدية الحي – إدارة الشؤون المالية"),
        ("h1", "كشف المصروفات الشهرية"),
        ("p", "يبين الجدول التالي مصروفات الإدارة خلال الأشهر الثلاثة الماضية، والمبالغ بالليرة التركية، وقد جرى تدقيقها من قبل قسم المحاسبة."),
        ("table", [["الشهر", "البند", "المبلغ", "الحالة"], ["يناير", "الصيانة", "12,500", "مدفوع"], ["فبراير", "الكهرباء", "8,200", "مدفوع"], ["مارس", "المياه", "3,750", "معلّق"], ["مارس", "النظافة", "9,400", "مدفوع"]], True),
        ("p", "يتبيّن من الجدول أن مجموع المبالغ المدفوعة بلغ 30,100 ليرة، وأن المبلغ المعلّق سيُسدّد خلال الأسبوع القادم."),
        ("footer", "صفحة مخصصة للتدقيق المالي"),
        ("pagenum", "2"),
    ]),
    "s_ar_cols": dict(dir="rtl", font="Sakkal Majalla", size=15, items=[
        ("h1", "أخبار المدينة"),
        ("cols", [
            [("h2", "افتتاح المكتبة الجديدة"), ("p", "افتتحت بلدية المدينة اليوم المكتبة العامة الجديدة في وسط الحي، وهي تضم أكثر من ثلاثين ألف كتاب وقاعة للمطالعة تتسع لمئة قارئ."), ("p", "وقال رئيس البلدية إن المكتبة ستفتح أبوابها يومياً من التاسعة صباحاً حتى التاسعة مساءً.")],
            [("h2", "موسم الأمطار"), ("p", "تتوقع هيئة الأرصاد هطول أمطار غزيرة خلال نهاية الأسبوع، وتدعو السكان إلى توخي الحذر في الطرق المنخفضة."), ("p", "وقد جهزت فرق الطوارئ المعدات اللازمة لتصريف المياه في الأحياء القديمة.")],
        ]),
        ("pagenum", "3"),
    ]),
    "s_ar_mixed": dict(dir="rtl", font="Tahoma", size=11, items=[
        ("header", "فاتورة رقم INV-2041"),
        ("h1", "ملخص الطلب والشحن"),
        ("p", "تم استلام طلبكم رقم A-7731 بتاريخ 15/03/2026، وسيتم شحنه عبر شركة DHL Express خلال 3 أيام عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا على support@example-shop.com."),
        ("h2", "المنتجات المطلوبة"),
        ("table", [["المنتج", "Model", "الكمية", "السعر"], ["هاتف ذكي", "Galaxy S24", "2", "$1,200"], ["سماعات لاسلكية", "AirPods Pro", "1", "$249"], ["شاحن سريع", "USB-C 65W", "3", "$39"]], True),
        ("ul", ["• ضمان لمدة 24 شهراً (Warranty).", "• إمكانية الإرجاع خلال 14 يوماً.", "• الدعم الفني عبر الهاتف: +90 212 555 01 23."]),
        ("footer", "Doxora Test Shop – VAT 1234567890"),
        ("pagenum", "4"),
    ]),
    # ----------------------------------------------------------------- Turkish
    "s_tr_letter": dict(dir="ltr", font="Times New Roman", size=12, items=[
        ("header", "Örnek Belediyesi – Yazı İşleri Müdürlüğü"),
        ("h1", "Başvuru Sonuç Bildirimi"),
        ("p", "Sayın Ayşe Çelik, 12 Şubat 2026 tarihinde yaptığınız ruhsat başvurusu incelenmiş ve ilgili birimlerin görüşleri alınmıştır. Başvurunuzun sonucu aşağıda özetlenmiştir."),
        ("h2", "Değerlendirme Sonuçları"),
        ("table", [["Birim", "Görüş", "Tarih"], ["İmar Müdürlüğü", "Uygun", "20.02.2026"], ["Çevre Koruma", "Şartlı uygun", "24.02.2026"], ["İtfaiye Amirliği", "Uygun", "27.02.2026"]], True),
        ("p", "Şartlı uygun görüş veren birimin istediği belgelerin on beş gün içinde teslim edilmesi gerekmektedir. Aksi takdirde başvurunuz değerlendirmeye alınmayacaktır."),
        ("h2", "Gerekli Belgeler"),
        ("ol", ["1. Nüfus cüzdanı fotokopisi.", "2. Tapu veya kira sözleşmesi örneği.", "3. İş yeri açma ve çalışma ruhsatı dilekçesi.", "4. Vergi levhası ve imza sirküleri."]),
        ("footer", "Gizlilik: Bu belge yalnızca ilgilisine verilmiştir."),
        ("pagenum", "1"),
    ]),
    "s_tr_cols": dict(dir="ltr", font="Georgia", size=11, items=[
        ("h1", "Şehirden Haberler"),
        ("cols", [
            [("h2", "Yeni Kütüphane Açıldı"), ("p", "Belediye tarafından yaptırılan halk kütüphanesi bugün düzenlenen törenle hizmete girdi. Otuz binden fazla kitabın bulunduğu kütüphanede yüz kişilik bir okuma salonu da yer alıyor."), ("p", "Başkan, kütüphanenin her gün sabah dokuzdan akşam dokuza kadar açık olacağını söyledi.")],
            [("h2", "Sağanak Uyarısı"), ("p", "Meteoroloji, hafta sonu için kuvvetli yağış uyarısı yaptı. Vatandaşların alçak bölgelerdeki yollarda dikkatli olması isteniyor."), ("p", "Acil durum ekipleri eski mahallelerde su tahliye çalışmalarına başladı. Çalışmaların iki gün süreceği bildirildi.")],
        ]),
        ("pagenum", "5"),
    ]),
    # ----------------------------------------------------------------- English
    "s_en_report": dict(dir="ltr", font="Calibri", size=12, items=[
        ("header", "Northwind Logistics – Annual Review"),
        ("h1", "Operations Summary 2025"),
        ("h2", "1. Performance"),
        ("p", "Deliveries grew by 14% during the year, reaching 2.3 million parcels. On-time delivery improved from 91.5% to 96.2% after the new routing system went live in June."),
        ("h2", "2. Key Figures"),
        ("table", [["Region", "Parcels", "On time", "Complaints"], ["North", "640,000", "97.1%", "212"], ["South", "810,500", "95.4%", "398"], ["East", "455,200", "96.8%", "140"], ["West", "394,300", "96.0%", "121"]], False),
        ("h2", "3. Priorities"),
        ("ul", ["• Expand the cold-chain fleet by 20 vehicles.", "• Open two regional hubs before September.", "• Reduce fuel use per parcel by 5%."]),
        ("footer", "Confidential – not for distribution"),
        ("pagenum", "7"),
    ]),
    "s_en_cols": dict(dir="ltr", font="Times New Roman", size=11, items=[
        ("h1", "Harbour Gazette"),
        ("cols", [
            [("h2", "New Ferry Route Announced"), ("p", "The city council confirmed a new ferry route linking the old harbour with the northern district. Services will start in May with departures every thirty minutes."), ("p", "Officials expect the route to remove about two thousand car journeys from the coastal road each day.")],
            [("h2", "Library Opens Late Hours"), ("p", "The central library will stay open until midnight on weekdays during the exam season. Students can book study rooms through the website."), ("p", "A quiet floor and free tea will be offered from seven in the evening.")],
        ]),
        ("pagenum", "8"),
    ]),
    "s_en_plain_table": dict(dir="ltr", font="Arial", size=11, items=[
        ("h1", "Price List"),
        ("p", "Prices below are in US dollars and include delivery within the city. Orders above 500 dollars receive a five percent discount."),
        ("table", [["Item", "Code", "Unit price", "Stock"], ["Desk lamp", "DL-100", "24.90", "120"], ["Office chair", "OC-220", "139.00", "35"], ["Monitor arm", "MA-310", "58.50", "74"], ["Cable set", "CS-050", "9.75", "300"]], False),
        ("p", "For bulk orders please contact the sales office at sales@example.com."),
        ("pagenum", "9"),
    ]),
    # ------------------------------------------------------ three languages in one
    "s_mx_trilingual": dict(dir="ltr", font="Segoe UI", size=11, items=[
        ("h1", "Welcome Notice – Hoş Geldiniz"),
        ("p", "Welcome to the community centre. The centre is open from Monday to Saturday, from nine in the morning until six in the evening. Registration is free for residents."),
        ("rtl", [("h2", "مرحباً بكم"), ("p", "يسرنا استقبالكم في المركز المجتمعي. المركز مفتوح من الاثنين إلى السبت، من التاسعة صباحاً حتى السادسة مساءً. التسجيل مجاني للمقيمين.")]),
        ("h2", "Hoş Geldiniz"),
        ("p", "Topluluk merkezimize hoş geldiniz. Merkez, pazartesiden cumartesiye kadar sabah dokuzdan akşam altıya kadar açıktır. Kayıt, mahalle sakinleri için ücretsizdir."),
        ("pagenum", "10"),
    ]),
    # ----------------------------------------------------------- a document of 3 pages
    "s_doc_p1": dict(dir="rtl", font="Tahoma", size=11, items=[
        ("header", "مدرسة الأمل الأهلية – دليل ولي الأمر"),
        ("h1", "دليل ولي الأمر للعام الدراسي"),
        ("p", "نرحب بكم في مدرسة الأمل الأهلية، ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على المعلومات الأساسية التي يحتاجها ولي الأمر خلال العام."),
        ("h2", "مواعيد الدوام"),
        ("p", "يبدأ الدوام الرسمي في الساعة الثامنة صباحاً وينتهي في الساعة الثانية والنصف ظهراً، من الأحد إلى الخميس."),
        ("footer", "مدرسة الأمل الأهلية – جميع الحقوق محفوظة"),
        ("pagenum", "1"),
    ]),
    "s_doc_p2": dict(dir="rtl", font="Tahoma", size=11, items=[
        ("header", "مدرسة الأمل الأهلية – دليل ولي الأمر"),
        ("h2", "الرسوم الدراسية"),
        ("table", [["المرحلة", "الرسوم السنوية", "القسط الأول"], ["الابتدائية", "18,000", "6,000"], ["المتوسطة", "21,500", "7,500"], ["الثانوية", "25,000", "9,000"]], True),
        ("p", "يمكن سداد الرسوم على ثلاثة أقساط، ويُمنح خصم قدره 10% للأخوة من الأسرة الواحدة."),
        ("footer", "مدرسة الأمل الأهلية – جميع الحقوق محفوظة"),
        ("pagenum", "2"),
    ]),
    "s_doc_p3": dict(dir="rtl", font="Tahoma", size=11, items=[
        ("header", "مدرسة الأمل الأهلية – دليل ولي الأمر"),
        ("h2", "أرقام التواصل"),
        ("ul", ["• إدارة المدرسة: 0212 555 01 00", "• شؤون الطلاب: 0212 555 01 11", "• البريد الإلكتروني: info@alamal-school.example"]),
        ("p", "نحن سعداء بخدمتكم دائماً، ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي."),
        ("footer", "مدرسة الأمل الأهلية – جميع الحقوق محفوظة"),
        ("pagenum", "3"),
    ]),
}

# The pages that make one document, in order (for the checks that look across pages).
DOCUMENTS = {"s_doc": ["s_doc_p1", "s_doc_p2", "s_doc_p3"]}


# --------------------------------------------------------------------------- drawing
def _esc(t):
    return html.escape(t)


def _item_html(item, rtl):
    kind = item[0]
    if kind == "header":
        return f'<div class="header">{_esc(item[1])}</div>'
    if kind == "footer":
        return f'<div class="footer">{_esc(item[1])}</div>'
    if kind == "pagenum":
        return f'<div class="pagenum">{_esc(item[1])}</div>'
    if kind == "h1":
        return f'<h1>{_esc(item[1])}</h1>'
    if kind == "h2":
        return f'<h2>{_esc(item[1])}</h2>'
    if kind == "p":
        return f'<p>{_esc(item[1])}</p>'
    if kind in ("ul", "ol"):
        return '<div class="list">' + "".join(f'<div class="li">{_esc(t)}</div>' for t in item[1]) + '</div>'
    if kind == "table":
        rows, ruled = item[1], item[2]
        body = "".join("<tr>" + "".join(
            (f"<th>{_esc(c)}</th>" if r == 0 else f"<td>{_esc(c)}</td>") for c in row) + "</tr>"
            for r, row in enumerate(rows))
        return f'<table class="{"ruled" if ruled else "plain"}">{body}</table>'
    if kind == "cols":
        cols = "".join('<div class="col">' + "".join(_item_html(i, rtl) for i in col) + '</div>' for col in item[1])
        return f'<div class="cols">{cols}</div>'
    if kind == "rtl":
        inner = "".join(_item_html(i, True) for i in item[1])
        return f'<div dir="rtl" style="font-family:Tahoma;text-align:start">{inner}</div>'
    raise ValueError(kind)


def page_html(p):
    body = "".join(_item_html(i, p["dir"] == "rtl") for i in p["items"])
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
@page {{ size: A4; margin: 0 }}
html,body {{ margin:0; background:#fff; }}
body {{ width:794px; height:1123px; box-sizing:border-box; padding:56px 68px 70px;
  font-family:'{p["font"]}'; font-size:{p["size"]}pt; color:#111; direction:{p["dir"]};
  line-height:1.5; overflow:hidden; position:relative; }}
h1 {{ font-size:1.7em; margin:.3em 0 .5em; line-height:1.25; }}
h2 {{ font-size:1.25em; margin:.9em 0 .35em; }}
p {{ margin:0 0 .7em; text-align:justify; }}
.header {{ position:absolute; top:22px; left:68px; right:68px; font-size:.78em; color:#444;
  border-bottom:1px solid #888; padding-bottom:4px; }}
.footer {{ position:absolute; bottom:22px; left:68px; right:68px; font-size:.78em; color:#444;
  text-align:center; }}
.pagenum {{ position:absolute; bottom:44px; left:0; right:0; text-align:center; font-size:.9em; }}
.list {{ margin:.2em 0 .8em; }} .li {{ margin:0 0 .25em; padding-inline-start:1.2em; }}
table {{ border-collapse:collapse; width:100%; margin:.4em 0 .9em; }}
th,td {{ padding:5px 9px; text-align:start; }}
th {{ font-weight:bold; }}
table.ruled th, table.ruled td {{ border:1px solid #222; }}
table.plain th {{ border-bottom:1px solid #222; }}
.cols {{ display:flex; gap:34px; }} .col {{ flex:1; }}
.col h2 {{ margin-top:.2em; }}
</style></head><body>{body}</body></html>"""


# ---------------------------------------------------------------------------- truth
def _flatten(items):
    out = []
    for item in items:
        kind = item[0]
        if kind == "cols":
            for col in item[1]:
                out.extend(_flatten(col))
        elif kind == "rtl":
            out.extend(_flatten(item[1]))
        else:
            out.append(item)
    return out


def truth(p):
    blocks, lines = [], []
    for item in _flatten(p["items"]):
        kind = item[0]
        if kind in ("h1", "h2"):
            blocks.append({"type": "heading", "level": int(kind[1]), "text": item[1]})
            lines.append(item[1])
        elif kind == "p":
            blocks.append({"type": "paragraph", "text": item[1]})
            lines.append(item[1])
        elif kind in ("ul", "ol"):
            blocks.append({"type": "list", "ordered": kind == "ol", "items": [_strip_marker(t) for t in item[1]]})
            lines.extend(item[1])
        elif kind == "table":
            blocks.append({"type": "table", "rows": item[1]})
            lines.extend(" ".join(row) for row in item[1])
        elif kind in ("header", "footer"):
            blocks.append({"type": kind, "text": item[1]})
        elif kind == "pagenum":
            blocks.append({"type": "pagenum", "text": item[1]})
    # reading order of the page content: header first, footer and number last.
    order = ["header", "heading", "paragraph", "list", "table"]
    content = [b for b in blocks if b["type"] not in ("header", "footer", "pagenum")]
    head = [b for b in blocks if b["type"] == "header"]
    tail = [b for b in blocks if b["type"] in ("footer", "pagenum")]
    ordered = head + content + tail
    plain = [b.get("text") for b in head]
    plain += lines
    plain += [b["text"] for b in tail]
    return {"dir": p["dir"], "blocks": ordered}, "\n".join(plain) + "\n"


def _strip_marker(text):
    import re
    return re.sub(r"^(?:[•·\-–*]|\d+[.\-)]|[٠-٩]+[.\-)])\s*", "", text)


def main():
    work = Path(sys.argv[1]).resolve()
    for sub in ("html", "png", "truth"):
        (work / sub).mkdir(parents=True, exist_ok=True)
    for name, p in PAGES.items():
        f = work / "html" / f"{name}.html"
        f.write_text(page_html(p), encoding="utf-8")
        data, plain = truth(p)
        (work / "truth" / f"{name}.json").write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
        (work / "truth" / f"{name}.txt").write_text(plain, encoding="utf-8")
        out = work / "png" / f"{name}.png"
        subprocess.run([
            EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars",
            f"--force-device-scale-factor={SCALE}", "--window-size=794,1123",
            f"--screenshot={out}", f.resolve().as_uri(),
        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
        print(name, out.stat().st_size)


if __name__ == "__main__":
    main()
