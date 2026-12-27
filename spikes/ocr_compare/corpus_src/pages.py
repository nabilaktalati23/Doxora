# -*- coding: utf-8 -*-
"""The pages of the OCR comparison: the text of each page is its ground truth.

Every page is a list of blocks. A block is (kind, text): "title" or "p" or "line".
`font` is a Windows font family, `size` is in pt, `dir` is "rtl" or "ltr", `align` is
"justify" or "start". The text is invented (names, numbers, addresses are fictional).
"""

PAGES = {
    # ------------------------------------------------------------------ Arabic
    "ar1": dict(dir="rtl", font="Traditional Arabic", size=17, align="justify", blocks=[
        ("title", "عقد إيجار سكني"),
        ("p", "إنه في يوم الأحد الموافق الخامس عشر من شهر مارس لعام 2026 تم الاتفاق بين كل من: السيد أحمد محمد الخطيب، ويشار إليه فيما بعد بالمؤجر، والسيدة ليلى حسن العمر، ويشار إليها فيما بعد بالمستأجرة."),
        ("p", "أولاً: يؤجر الطرف الأول إلى الطرف الثاني الشقة السكنية الواقعة في الطابق الثالث من البناء رقم 24، شارع الاستقلال، مدينة إسطنبول، وذلك لمدة سنة ميلادية كاملة تبدأ من تاريخ استلام المفتاح."),
        ("p", "ثانياً: يلتزم المستأجر بدفع مبلغ الإيجار الشهري وقدره 15,000 ليرة تركية في أول كل شهر، ويدفع تأميناً مستردّاً قدره 30,000 ليرة عند التوقيع على هذا العقد."),
        ("p", "ثالثاً: يتعهد المستأجر بالمحافظة على العقار وعدم إجراء أي تعديلات فيه دون موافقة خطية مسبقة من المؤجر، كما يلتزم بدفع فواتير الكهرباء والماء والغاز طوال مدة الإيجار."),
        ("p", "رابعاً: لا يجوز للمستأجر التنازل عن العقد أو تأجير العقار من الباطن لأي شخص آخر. وفي حال حدوث خلاف بين الطرفين يتم اللجوء إلى المحاكم المختصة في مدينة إسطنبول."),
        ("p", "حُرر هذا العقد من نسختين، بيد كل طرف نسخة للعمل بموجبها."),
    ]),
    "ar2": dict(dir="rtl", font="Sakkal Majalla", size=19, align="justify", blocks=[
        ("title", "إعلان هام للسكان"),
        ("p", "تعلن بلدية الحي عن بدء أعمال صيانة شبكة المياه في الشوارع الرئيسية ابتداءً من يوم الاثنين القادم، وستستمر الأعمال مدة ثلاثة أيام. نرجو من السكان الكرام ادّخار كمية كافية من المياه خلال هذه الفترة."),
        ("p", "سيتم قطع المياه يومياً من الساعة الثامنة صباحاً حتى الساعة الرابعة عصراً. وفي حال وجود حالات طارئة أو مرضى بحاجة إلى مياه، يرجى الاتصال برقم الطوارئ 0212 555 01 23 وسيصل فريق الدعم في أسرع وقت ممكن."),
        ("p", "كما نذكّر الجميع بضرورة إغلاق الصنابير قبل موعد القطع حتى لا يحدث تسرب عند عودة المياه. نشكركم على تعاونكم وتفهمكم، ونعتذر عن أي إزعاج قد تسببه هذه الأعمال."),
        ("p", "إدارة الخدمات الفنية – بلدية الحي"),
        ("p", "للمزيد من المعلومات تفضلوا بزيارة موقعنا: www.belediye-ornek.gov.tr أو راسلونا على: info@belediye-ornek.gov.tr"),
    ]),
    "ar3": dict(dir="rtl", font="Tahoma", size=11, align="start", blocks=[
        ("title", "إشعار فتح حساب"),
        ("p", "السيد/ة سعد عبد الرحمن المحترم/ة،"),
        ("p", "نفيدكم بأنه تم قبول طلب فتح الحساب الجاري الخاص بكم لدى فرعنا في الفاتح. رقم الحساب: TR33 0006 1005 1978 6457 8413 26، ويمكنكم الاطلاع على كشف الحساب من خلال تطبيق Mobile Banking بعد تفعيل الخدمة."),
        ("p", "الرصيد الافتتاحي: 2,450.75 ليرة. رسوم إدارة الحساب الشهرية: 25.00 ليرة. تاريخ الاستحقاق: 01/04/2026."),
        ("p", "يرجى إحضار الهوية الشخصية الأصلية وإثبات العنوان خلال خمسة أيام عمل لاستكمال الإجراءات، وللاستفسار يمكنكم الاتصال بخدمة العملاء على 0850 123 45 67 أو مراسلتنا عبر البريد: support@ornekbank.com.tr"),
        ("p", "مع خالص التحية والتقدير،"),
        ("p", "قسم خدمة العملاء – Örnek Bank"),
    ]),
    # ----------------------------------------------------------------- Turkish
    "tr1": dict(dir="ltr", font="Times New Roman", size=13, align="justify", blocks=[
        ("title", "Kira Sözleşmesi"),
        ("p", "İşbu sözleşme, 15 Mart 2026 tarihinde, aşağıda kimlik bilgileri yazılı taraflar arasında düzenlenmiştir. Kiraya veren: Ahmet Yılmaz. Kiracı: Leyla Öztürk."),
        ("p", "Madde 1 – Kiraya veren, İstanbul ili, Üsküdar ilçesi, Bağlarbaşı Mahallesi, Çiçek Sokağı No: 24 Daire: 6 adresinde bulunan konutu kiracıya bir yıl süreyle kiralamıştır."),
        ("p", "Madde 2 – Aylık kira bedeli 15.000 TL olup her ayın ilk iş günü ödenecektir. Kiracı, sözleşmenin imzalanması sırasında 30.000 TL depozito yatıracaktır."),
        ("p", "Madde 3 – Kiracı, taşınmazı özenle kullanmayı, kiraya verenin yazılı izni olmadan hiçbir değişiklik yapmamayı ve elektrik, su ve doğalgaz faturalarını zamanında ödemeyi kabul eder."),
        ("p", "Madde 4 – Uyuşmazlık hâlinde İstanbul mahkemeleri ve icra daireleri yetkilidir. Bu sözleşme iki nüsha olarak düzenlenmiş ve taraflarca imzalanmıştır."),
    ]),
    "tr2": dict(dir="ltr", font="Arial", size=11, align="start", blocks=[
        ("title", "Okul Kayıt Duyurusu"),
        ("p", "Sayın Veli, öğrencimizin okul kayıt işlemleri için aşağıdaki belgelerin eksiksiz olarak teslim edilmesi gerekmektedir: nüfus cüzdanı fotokopisi, ikametgâh belgesi, sağlık raporu ve iki adet vesikalık fotoğraf."),
        ("p", "Kayıt tarihleri 3 Eylül ile 14 Eylül arasındadır. Belgelerini zamanında getirmeyen öğrencilerin kayıtları işleme alınmayacaktır. Ayrıntılı bilgi için 0216 555 01 23 numaralı telefonu arayabilir veya okul@ornek-okul.k12.tr adresine yazabilirsiniz."),
        ("p", "ÇOCUKLARIN GÜVENLİĞİ İÇİN OKUL ÇIKIŞINDA SERVİS ARAÇLARI KONTROL EDİLİR. Işıl, Ümit, Gökhan ve Şükrü bu yıl birinci sınıfa başlayacak."),
        ("p", "Pijamalı hasta yağız şoföre çabucak güvendi."),
        ("p", "Saygılarımızla, Okul Müdürlüğü"),
    ]),
    "tr3": dict(dir="ltr", font="Calibri", size=12, align="start", blocks=[
        ("title", "Fatura Özeti"),
        ("line", "Abone No: 1234567890"),
        ("line", "Dönem: 01.02.2026 – 28.02.2026"),
        ("line", "Önceki bakiye: 312,40 TL"),
        ("line", "Bu dönem tüketim bedeli: 187,65 TL"),
        ("line", "Toplam ödenecek tutar: 500,05 TL"),
        ("line", "Son ödeme tarihi: 15.03.2026"),
        ("p", "Ödemenizi banka şubelerinden, internet bankacılığından veya otomatik ödeme talimatıyla yapabilirsiniz. Gecikme hâlinde yasal gecikme faizi uygulanır. Şikâyet ve önerileriniz için müşteri hizmetlerimizi arayınız."),
    ]),
    # ----------------------------------------------------------------- English
    "en1": dict(dir="ltr", font="Times New Roman", size=13, align="justify", blocks=[
        ("title", "Notice of Rent Review"),
        ("p", "Dear Mr. Hamilton, we are writing to confirm that the monthly rent for the apartment at 24 Station Road will change from 1,250.00 to 1,310.00 starting on 1 April 2026, in line with the annual review described in clause 7 of your tenancy agreement."),
        ("p", "Your deposit of 2,500.00 remains protected in an approved scheme, and no action is needed from you. If you wish to discuss this notice, please contact our office on 020 7946 0123 or by email at lettings@example-estates.co.uk within fourteen days."),
        ("p", "Yours sincerely, Customer Services, Example Estates Ltd."),
    ]),
    "en2": dict(dir="ltr", font="Arial", size=11, align="start", blocks=[
        ("title", "Invoice No. 2026-0481"),
        ("line", "Date: 12 March 2026"),
        ("line", "Web design, 12 hours at 45.00: 540.00"),
        ("line", "Hosting, 12 months: 96.00"),
        ("line", "Domain renewal: 14.99"),
        ("line", "Subtotal: 650.99"),
        ("line", "VAT 20%: 130.20"),
        ("line", "Total due: 781.19"),
        ("p", "Payment is due within 30 days. Please quote the invoice number with your bank transfer. Thank you for your business."),
    ]),
    # ------------------------------------------------------------------- Mixed
    "mx1": dict(dir="ltr", font="Segoe UI", size=11, align="start", blocks=[
        ("title", "Duyuru – إعلان"),
        ("p", "Sayın sakinler, apartman yönetimi olarak 20 Mart Cuma günü asansör bakımı yapılacağını bildiririz. Bakım sırasında asansör saat 09.00 ile 15.00 arasında kullanılamayacaktır."),
        ("pr", "السادة السكان الكرام، نحيطكم علماً بأنه ستجري صيانة المصعد يوم الجمعة 20 مارس، ولن يكون المصعد متاحاً للاستخدام بين الساعة 09.00 والساعة 15.00."),
        ("p", "Sorularınız için yönetici ile görüşebilirsiniz: 0532 000 11 22."),
    ]),
    "mx2": dict(dir="rtl", font="Arial", size=12, align="start", blocks=[
        ("title", "تعليمات النظام"),
        ("p", "تم تحديث نظام Windows 11 على جميع أجهزة الشركة، ويرجى تسجيل الدخول عبر الرابط https://portal.example.com باستخدام البريد الإلكتروني الخاص بكم."),
        ("p", "رقم الطلب: REQ-2026-00481، ورمز التفعيل: 7A4K-92QX. في حال واجهتم مشكلة اتصلوا بـ IT Support على الرقم 1234."),
        ("p", "ملاحظة: يبدأ العمل بالنظام الجديد في 01/04/2026 ويستمر الدعم الفني حتى الساعة 18:00 من كل يوم."),
    ]),
}

# Dense pages: the paragraphs of other pages in a small size, like a full page of a contract.
PAGES["ar4"] = dict(dir="rtl", font="Arial", size=10.5, align="justify",
                    blocks=[("title", "ملخص أحكام العقد")] + PAGES["ar1"]["blocks"][1:6] + PAGES["ar2"]["blocks"][1:4])
PAGES["tr4"] = dict(dir="ltr", font="Times New Roman", size=11, align="justify",
                    blocks=[("title", "Sözleşme Özeti")] + PAGES["tr1"]["blocks"][1:5] + PAGES["tr2"]["blocks"][1:3])

# Which pages make a document (a multi-page run), and which pages also get a "photo" copy.
DOCUMENTS = {
    "ar_clean": ["ar1", "ar2", "ar3", "ar4"],
    "tr_clean": ["tr1", "tr2", "tr3", "tr4"],
    "en_clean": ["en1", "en2"],
    "mx_clean": ["mx1", "mx2"],
}
PHOTO_OF = ["ar1", "ar2", "ar3", "ar4", "tr1", "tr2", "tr3", "tr4", "en1", "en2", "mx1"]
