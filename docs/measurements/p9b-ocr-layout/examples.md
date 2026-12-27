# Real examples: the page, what the app showed before, what it shows now

Every text below is a real output of the measuring pipeline (see README.md), not an illustration. "Before" is the text of the engine as the app read the page until this phase (automatic page analysis, resolution not given to the engine). "Now" is the organised text with the final settings. Invisible direction marks the engine writes are removed from the lines so that they can be read here.


## Arabic report (clean page) (`s_ar_report`)


**The page (ground truth)**

```text
شركة النور للخدمات – تقرير ربع سنوي
تقرير الأداء للربع الأول
أولاً: نظرة عامة
شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد، إذ ارتفع عددهم بنسبة 18% مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شهر فبراير.
كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 ساعة، وهو ما انعكس إيجاباً على مستوى رضا العملاء.
ثانياً: أهم الإنجازات
• افتتاح فرعين جديدين في إسطنبول وأنقرة.
• تدريب 45 موظفاً على نظام إدارة العلاقات.
• خفض تكاليف التشغيل بمقدار 7%.
• الحصول على شهادة الجودة الدولية.
ثالثاً: الخطوات القادمة
1- استكمال دراسة السوق في المنطقة الجنوبية.
2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.
3- رفع تقرير المتابعة إلى مجلس الإدارة.
سري – للاستخدام الداخلي فقط
1
```


**Before: the text of the engine, as the app showed it**

```text
تقرير الأداء للربع الأول
أولاً: نظرة عامة
شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد. | ارتفع عددهم بنسبة 9618 مقارنة بالفترة
نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شهر فبراير.
كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 Ack وهو ما انعكس إيجاباً
ثانياً: أهم الإنجازات
© افتتاح فرعين جديدين في إسطنبول وأنقرة.
* تدريب 45 موظفاً على نظام إدارة العلاقات.
٠» الحصول على شهادة الجودة الدولية.
:WU الخطوات القادمة
1- استكمال دراسة السوق في المنطقة الجنوبية.

2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.
3- رفع تقرير المتابعة إلى مجلس الإدارة.

1
سري - للاستخدام الداخلي فقط
```


**Now: the organised text (header, footer and page number shown separately)**

```text
تقرير الأداء للربع الأول

أولاً: نظرة عامة

شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد. | ارتفع عددهم بنسبة 9618 مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شهر فبراير. كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 Ack وهو ما انعكس إيجاباً

على مستوى رضا العملاء.

ثانياً: أهم الإنجازات

» افتتاح فرعين جديدين في إسطنبول وأنقرة.
* تدريب 45 موظفاً على نظام إدارة العلاقات.
© خفض تكاليف التشغيل بمقدار 967.
» الحصول على شهادة الجودة الدولية.

:WU الخطوات القادمة

1- استكمال دراسة السوق في المنطقة الجنوبية.
2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.
3- رفع تقرير المتابعة إلى مجلس الإدارة.
```


## Arabic with English, numbers, an address and a table (`s_ar_mixed`)


**The page (ground truth)**

```text
فاتورة رقم INV-2041
ملخص الطلب والشحن
تم استلام طلبكم رقم A-7731 بتاريخ 15/03/2026، وسيتم شحنه عبر شركة DHL Express خلال 3 أيام عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا على support@example-shop.com.
المنتجات المطلوبة
المنتج Model الكمية السعر
هاتف ذكي Galaxy S24 2 $1,200
سماعات لاسلكية AirPods Pro 1 $249
شاحن سريع USB-C 65W 3 $39
• ضمان لمدة 24 شهراً (Warranty).
• إمكانية الإرجاع خلال 14 يوماً.
• الدعم الفني عبر الهاتف: +90 212 555 01 23.
Doxora Test Shop – VAT 1234567890
4
```


**Before: the text of the engine, as the app showed it**

```text
فاتورة رقم INV-2041

ملخص الطلب والشحن

تم استلام طلبكم رقم 0-7731 بتاريخ 15/03/2026« وسيتم شحنه عبر شركة DHL Express خلال 3 pli عمل.
للمتابعة زوروا الموقع www.example-shop.com أو راسلونا على .support@example-shop.com

المنتج Model الكمية السعر
هاتف ذكي 4 Galaxy 2 $1,200
سماعات لاسلكية AirPods Pro 1 $249
شاحن سريع USB-C 65W 3 $39

(Warranty) Ips 24 ضمان لمدة ٠
إمكانية الإرجاع خلال 14 يوماً. ©
.23 01 555 212 90+ الدعم الفني عبر الهاتف: ٠

4
Doxora Test Shop - VAT 1234567890
```


**Now: the organised text (header, footer and page number shown separately)**

```text
ملخص الطلب والشحن

تم استلام طلبكم رقم 0-7731 بتاريخ 15/03/2026« وسيتم شحنه عبر شركة DHL Express خلال 3 pli عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا على .support@example-shop.com

المنتجات المطلوبة

المنتج	Model	الكمية	السعر
هاتف ذكي	Galaxy 4	2	$1,200
سماعات لاسلكية	AirPods Pro	1	$249
شاحن سريع	USB-C 65W	3	$39

٠ ضمان لمدة 24 (Warranty) Ips
© إمكانية الإرجاع خلال 14 يوماً.
٠ الدعم الفني عبر الهاتف: 90+ 212 555 01 .23

Doxora Test Shop - VAT 1234567890
```


## Turkish letter with a table and a list (`s_tr_letter`)


**The page (ground truth)**

```text
Örnek Belediyesi – Yazı İşleri Müdürlüğü
Başvuru Sonuç Bildirimi
Sayın Ayşe Çelik, 12 Şubat 2026 tarihinde yaptığınız ruhsat başvurusu incelenmiş ve ilgili birimlerin görüşleri alınmıştır. Başvurunuzun sonucu aşağıda özetlenmiştir.
Değerlendirme Sonuçları
Birim Görüş Tarih
İmar Müdürlüğü Uygun 20.02.2026
Çevre Koruma Şartlı uygun 24.02.2026
İtfaiye Amirliği Uygun 27.02.2026
Şartlı uygun görüş veren birimin istediği belgelerin on beş gün içinde teslim edilmesi gerekmektedir. Aksi takdirde başvurunuz değerlendirmeye alınmayacaktır.
Gerekli Belgeler
1. Nüfus cüzdanı fotokopisi.
2. Tapu veya kira sözleşmesi örneği.
3. İş yeri açma ve çalışma ruhsatı dilekçesi.
4. Vergi levhası ve imza sirküleri.
Gizlilik: Bu belge yalnızca ilgilisine verilmiştir.
1
```


**Before: the text of the engine, as the app showed it**

```text
Örnek Belediyesi — Yazı İşleri Müdürlüğü

Başvuru Sonuç Bildirimi

Sayın Ayşe Çelik, 12 Şubat 2026 tarihinde yaptığınız ruhsat başvurusu incelenmiş ve ilgili birimlerin

görüşleri alınmıştır. Başvurunuzun sonucu aşağıda özetlenmiştir.

Değerlendirme Sonuçları

Birim Görüş Tarih

İmar Müdürlüğü Uygun 20.02.2026
Çevre Koruma Şartlı uygun 24.02.2026
İtfaiye Amirliği Uygun 27.02.2026

Şartlı uygun görüş veren birimin istediği belgelerin on beş gün içinde teslim edilmesi gerekmektedir.

Aksi takdirde başvurunuz değerlendirmeye alınmayacaktır.

Gerekli Belgeler

1. Nüfus cüzdanı fotokopisi.
2. Tapu veya kira sözleşmesi örneği.
3. İş yeri açma ve çalışma ruhsatı dilekçesi.

4. Vergi levhası ve imza sirküleri.

1

Gizlilik: Bu belge yalnızca ilgilisine verilmiştir.
```


**Now: the organised text (header, footer and page number shown separately)**

```text
Başvuru Sonuç Bildirimi

Sayın Ayşe Çelik, 12 Şubat 2026 tarihinde yaptığınız ruhsat başvurusu incelenmiş ve ilgili birimlerin

görüşleri alınmıştır. Başvurunuzun sonucu aşağıda özetlenmiştir.

Değerlendirme Sonuçları

Birim	Görüş	Tarih
İmar Müdürlüğü	Uygun	20.02.2026
Çevre Koruma	Şartlı uygun	24.02.2026
İtfaiye Amirliği	Uygun	27.02.2026

Şartlı uygun görüş veren birimin istediği belgelerin on beş gün içinde teslim edilmesi gerekmektedir.

Aksi takdirde başvurunuz değerlendirmeye alınmayacaktır.

Gerekli Belgeler

1. Nüfus cüzdanı fotokopisi.
2. Tapu veya kira sözleşmesi örneği.
3. İş yeri açma ve çalışma ruhsatı dilekçesi.
4. Vergi levhası ve imza sirküleri.
```


## Arabic report, phone-photo variant (tilted, shadow, noise) (`s_ar_report_photo`)


**The page (ground truth)**

```text
شركة النور للخدمات – تقرير ربع سنوي
تقرير الأداء للربع الأول
أولاً: نظرة عامة
شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد، إذ ارتفع عددهم بنسبة 18% مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شهر فبراير.
كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 ساعة، وهو ما انعكس إيجاباً على مستوى رضا العملاء.
ثانياً: أهم الإنجازات
• افتتاح فرعين جديدين في إسطنبول وأنقرة.
• تدريب 45 موظفاً على نظام إدارة العلاقات.
• خفض تكاليف التشغيل بمقدار 7%.
• الحصول على شهادة الجودة الدولية.
ثالثاً: الخطوات القادمة
1- استكمال دراسة السوق في المنطقة الجنوبية.
2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.
3- رفع تقرير المتابعة إلى مجلس الإدارة.
سري – للاستخدام الداخلي فقط
1
```


**Before: the text of the engine, as the app showed it**

```text
شركة النور للخدمات - تقرير ربع سنوي

تقرير الأداء للربع الأول

أولاً: نظرة عامة

شهد الربع الأول من عام 6 نمواً ملحوظاً في sac العملاء الجدد. إذ ارتفع عددهم بنسبة 9618 مقارنة بالفترة
نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شعر فبزاير.

كما تحسّن متوسط زمن الاستجابة لطلبات الدعم sl من 36 ساعة إلى 12 ساعة.؛ وهو ما اتعكس إيجاباً

ثانياً: pai الإنجازات
» إفتتاح فرعين جديدين في إسطنبول وأنفرة.
wo » 45 موظفا على نظام إدارة العلاقات.
٠ خفض تكاليف التشغيل بمقدار 967.
© الحصول على شهادة الجودة الدولية.

Wy الخطوات القادمة
1- استكمال دراسة السوق في المنطقة الجنوبية.

3- رفع تقرير المتابعة إلى مجلس الإدارة.

4

سري - للاستخدام الداخلي had
```


**Now: the organised text (header, footer and page number shown separately)**

```text
تقرير الأداء للربع الأول

أولاً: نظرة عامة

شهد الربع الأول من عام 6 نمواً ملحوظاً في sac العملاء الجدد. إذ ارتفع عددهم بنسبة 9618 مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخدمة الإلكترونية الجديدة في شعر فبزاير.

كما تحسّن متوسط زمن الاستجابة لطلبات الدعم sl من 36 ساعة إلى 12 ساعة.؛ وهو ما اتعكس إيجاباً

على مستوى lo, العملاء.

ثانياً: pai الإنجازات

» إفتتاح فرعين جديدين في إسطنبول وأنفرة.

» wo 45 موظفا على نظام إدارة العلاقات.

٠ خفض تكاليف التشغيل بمقدار 967.
© الحصول على شهادة الجودة الدولية.

Wy الخطوات القادمة

1- استكمال دراسة السوق في المنطقة الجنوبية.
2- إطلاق تطبيق الهاتف المحمودل بنهاية الربع الثاني.
3- رفع تقرير المتابعة إلى مجلس الإدارة.
```
