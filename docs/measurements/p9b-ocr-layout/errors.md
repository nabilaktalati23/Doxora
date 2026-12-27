# Error log, per language

Every line of the ground truth that the organised text does not contain as it is, with the closest line the engine gave. Only lines with a difference are listed. Final settings, clean pages first, then the phone-photo variants.


## Clean pages


### Arabic

- `s_ar_cols`
  - truth: `أخبار المدينة`
  - read:  `أخبارالمدينة`

- `s_ar_cols`
  - truth: `افتتحت بلدية المدينة اليوم المكتبة العامة الجديدة في وسط الحي، وهي تضم أكثر من ثلاثين ألف كتاب وقاعة للمطالعة تتسع لمئة قارئ.`
  - read:  `افتتحت بلدية المدينة اليوم المكتبة العامة الجديدة في وسط «gl وهي تضم أكثر من ثلاثين ألف كتاب وقاعة`

- `s_ar_cols`
  - truth: `تتوقع هيئة الأرصاد هطول أمطار غزيرة خلال نهاية الأسبوع، وتدعو السكان إلى توخي الحذر في الطرق المنخفضة.`
  - read:  `تتوقع هيئة الأرصاد هطول أمطار غزيرة خلال ale الأس بوع. و تدعوال سكان إلى توخي ١ لحذ رفي الطرق المنخفضة.`

- `s_ar_cols`
  - truth: `3`
  - read:  `(nothing close: the line is missing)`

- `s_ar_mixed`
  - truth: `فاتورة رقم INV-2041`
  - read:  `(nothing close: the line is missing)`

- `s_ar_mixed`
  - truth: `تم استلام طلبكم رقم A-7731 بتاريخ 15/03/2026، وسيتم شحنه عبر شركة DHL Express خلال 3 أيام عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا ع`
  - read:  `تم استلام طلبكم رقم 0-7731 بتاريخ 15/03/2026« وسيتم شحنه عبر شركة DHL Express خلال 3 pli عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا عل`

- `s_ar_mixed`
  - truth: `هاتف ذكي Galaxy S24 2 $1,200`
  - read:  `هاتف ذكي Galaxy 4 2 $1,200`

- `s_ar_mixed`
  - truth: `• ضمان لمدة 24 شهراً (Warranty).`
  - read:  `٠ ضمان لمدة 24 (Warranty) Ips`

- `s_ar_mixed`
  - truth: `• إمكانية الإرجاع خلال 14 يوماً.`
  - read:  `© إمكانية الإرجاع خلال 14 يوماً.`

- `s_ar_mixed`
  - truth: `• الدعم الفني عبر الهاتف: +90 212 555 01 23.`
  - read:  `٠ الدعم الفني عبر الهاتف: 90+ 212 555 01 .23`

- `s_ar_mixed`
  - truth: `Doxora Test Shop – VAT 1234567890`
  - read:  `Doxora Test Shop - VAT 1234567890`

- `s_ar_report`
  - truth: `شركة النور للخدمات – تقرير ربع سنوي`
  - read:  `تقرير الأداء للربع الأول`

- `s_ar_report`
  - truth: `شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد، إذ ارتفع عددهم بنسبة 18% مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق ا`
  - read:  `شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد. | ارتفع عددهم بنسبة 9618 مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق ا`

- `s_ar_report`
  - truth: `كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 ساعة، وهو ما انعكس إيجاباً على مستوى رضا العملاء.`
  - read:  `شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد. | ارتفع عددهم بنسبة 9618 مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق ا`

- `s_ar_report`
  - truth: `• افتتاح فرعين جديدين في إسطنبول وأنقرة.`
  - read:  `» افتتاح فرعين جديدين في إسطنبول وأنقرة.`

- `s_ar_report`
  - truth: `• تدريب 45 موظفاً على نظام إدارة العلاقات.`
  - read:  `* تدريب 45 موظفاً على نظام إدارة العلاقات.`

- `s_ar_report`
  - truth: `• خفض تكاليف التشغيل بمقدار 7%.`
  - read:  `© خفض تكاليف التشغيل بمقدار 967.`

- `s_ar_report`
  - truth: `• الحصول على شهادة الجودة الدولية.`
  - read:  `» الحصول على شهادة الجودة الدولية.`

- `s_ar_report`
  - truth: `ثالثاً: الخطوات القادمة`
  - read:  `:WU الخطوات القادمة`

- `s_ar_report`
  - truth: `سري – للاستخدام الداخلي فقط`
  - read:  `* تدريب 45 موظفاً على نظام إدارة العلاقات.`

- `s_ar_table`
  - truth: `بلدية الحي – إدارة الشؤون المالية`
  - read:  `يناير الصيانة 12,500 مدفوع`

- `s_ar_table`
  - truth: `كشف المصروفات الشهرية`
  - read:  `Ais \ لمصروفا oS { لشهرية`

- `s_ar_table`
  - truth: `يبين الجدول التالي مصروفات الإدارة خلال الأشهر الثلاثة الماضية، والمبالغ بالليرة التركية، وقد جرى تدقيقها من قبل قسم المحاسبة.`
  - read:  `يبين الجدول التالي مصروفات الإدارة خلال الأشهر الثلاثة الماضية» والمبالغ بالليرة التركية» وقد جرى تدقيقها من قبل قسم المحاسبة.`

- `s_ar_table`
  - truth: `الشهر البند المبلغ الحالة`
  - read:  `الشهر البند abhi الحالة`

- `s_ar_table`
  - truth: `مارس المياه 3,750 معلّق`
  - read:  `مارس المياه 3,750 Glu:`

- `s_ar_table`
  - truth: `يتبيّن من الجدول أن مجموع المبالغ المدفوعة بلغ 30,100 ليرة، وأن المبلغ المعلّق سيُسدّد خلال الأسبوع القادم.`
  - read:  `che من الجدول أن مجموع المبالغ المدفوعة بلغ 30,100 ليرة» وأن المبلغ المعلتى سيُسدّد خلال الأسبوع القادم.`

- `s_ar_table`
  - truth: `صفحة مخصصة للتدقيق المالي`
  - read:  `(nothing close: the line is missing)`

- `s_doc_p1`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `المعلومات الأساسية التي يحتاجها ولي الأمر خلال العام`

- `s_doc_p1`
  - truth: `نرحب بكم في مدرسة الأمل الأهلية، ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على المعلومات الأساسية التي يحتاجها ولي الأمر خلال العام.`
  - read:  `نرحب بكم في مدرسة الأمل الأهلية, ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على`

- `s_doc_p1`
  - truth: `يبدأ الدوام الرسمي في الساعة الثامنة صباحاً وينتهي في الساعة الثانية والنصف ظهراً، من الأحد إلى الخميس.`
  - read:  `يبدأ الدوام الرسمي في الساعة الثامنة صباحاً وينتهي في الساعة الثانية pb Gaile من الأحد إلى`

- `s_doc_p1`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `نرحب بكم في مدرسة الأمل الأهلية, ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على`

- `s_doc_p1`
  - truth: `1`
  - read:  `(nothing close: the line is missing)`

- `s_doc_p2`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `المرحلة الرسوم السنوية القسط الأول`

- `s_doc_p2`
  - truth: `يمكن سداد الرسوم على ثلاثة أقساط، ويُمنح خصم قدره 10% للأخوة من الأسرة الواحدة.`
  - read:  `يمكن سداد الرسوم على BW أقساط. ويُمنح خصم 038 9610 للأخوة من الأسرة الواحدة.`

- `s_doc_p2`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `المرحلة الرسوم السنوية القسط الأول`

- `s_doc_p3`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `نحن سعداء بخدمتكم دائماً. ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`

- `s_doc_p3`
  - truth: `• إدارة المدرسة: 0212 555 01 00`
  - read:  `© إدارة المدرسة: 0212 555 01 00`

- `s_doc_p3`
  - truth: `• شؤون الطلاب: 0212 555 01 11`
  - read:  `٠ شؤون الطلاب: 0212 555 01 11`

- `s_doc_p3`
  - truth: `• البريد الإلكتروني: info@alamal-school.example`
  - read:  `٠ البريد الإلكتروني: info@alamal-school.example`

- `s_doc_p3`
  - truth: `نحن سعداء بخدمتكم دائماً، ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`
  - read:  `نحن سعداء بخدمتكم دائماً. ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`

- `s_doc_p3`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `(nothing close: the line is missing)`

- `s_doc_p3`
  - truth: `3`
  - read:  `(nothing close: the line is missing)`


*42 of 72 lines of the truth are not in the organised text exactly as written.*


### Arabic + Turkish + English (mixed)

- `s_mx_trilingual`
  - truth: `Welcome Notice – Hoş Geldiniz`
  - read:  `Welcome Notice — Hoş Geldiniz`

- `s_mx_trilingual`
  - truth: `يسرنا استقبالكم في المركز المجتمعي. المركز مفتوح من الاثنين إلى السبت، من التاسعة صباحاً حتى السادسة مساءً. التسجيل مجاني للمقيمين.`
  - read:  `يسرنا استقبالكم في المركز المجتمعي. المركز مفتوح من الاثنين إلى cl من التاسعة صباحاً حتى السادسة مساءً. التسجيل مجاني للمقيمين.`

- `s_mx_trilingual`
  - truth: `10`
  - read:  `(nothing close: the line is missing)`


*3 of 7 lines of the truth are not in the organised text exactly as written.*


### Turkish

- `s_tr_cols`
  - truth: `5`
  - read:  `(nothing close: the line is missing)`

- `s_tr_letter`
  - truth: `Örnek Belediyesi – Yazı İşleri Müdürlüğü`
  - read:  `Gerekli Belgeler`

- `s_tr_letter`
  - truth: `Gizlilik: Bu belge yalnızca ilgilisine verilmiştir.`
  - read:  `Gerekli Belgeler`


*3 of 24 lines of the truth are not in the organised text exactly as written.*


### English

- `s_en_cols`
  - truth: `8`
  - read:  `(nothing close: the line is missing)`

- `s_en_report`
  - truth: `Northwind Logistics – Annual Review`
  - read:  `(nothing close: the line is missing)`

- `s_en_report`
  - truth: `• Expand the cold-chain fleet by 20 vehicles.`
  - read:  `¢ Expand the cold-chain fleet by 20 vehicles.`

- `s_en_report`
  - truth: `• Open two regional hubs before September.`
  - read:  `© Open two regional hubs before September.`

- `s_en_report`
  - truth: `• Reduce fuel use per parcel by 5%.`
  - read:  `¢ Reduce fuel use per parcel by 5%.`

- `s_en_report`
  - truth: `Confidential – not for distribution`
  - read:  `(nothing close: the line is missing)`


*6 of 33 lines of the truth are not in the organised text exactly as written.*


## Phone-photo variants


### Arabic

- `s_ar_cols_photo`
  - truth: `أخبار المدينة`
  - read:  `أخبارالمدينة`

- `s_ar_cols_photo`
  - truth: `افتتحت بلدية المدينة اليوم المكتبة العامة الجديدة في وسط الحي، وهي تضم أكثر من ثلاثين ألف كتاب وقاعة للمطالعة تتسع لمئة قارئ.`
  - read:  `افتتحت بلدية المدينة اليوم المكتبة العامة الجديدة في`

- `s_ar_cols_photo`
  - truth: `وقال رئيس البلدية إن المكتبة ستفتح أبوابها يومياً من التاسعة صباحاً حتى التاسعة مساءً.`
  - read:  `وقال رئيس البلدية إن المكتبة ستفتح أبوابها يومياً من`

- `s_ar_cols_photo`
  - truth: `تتوقع هيئة الأرصاد هطول أمطار غزيرة خلال نهاية الأسبوع، وتدعو السكان إلى توخي الحذر في الطرق المنخفضة.`
  - read:  `تتوقع هيئة الأرصاد هطول أمطار غزيرة خلال هاية`

- `s_ar_cols_photo`
  - truth: `وقد جهزت فرق الطوارئ المعدات اللازمة لتصريف المياه في الأحياء القديمة.`
  - read:  `وقد جيزت فرق الطوارئٌ المعدات اللازمة لتصريف المياه`

- `s_ar_cols_photo`
  - truth: `3`
  - read:  `(nothing close: the line is missing)`

- `s_ar_mixed_photo`
  - truth: `فاتورة رقم INV-2041`
  - read:  `(nothing close: the line is missing)`

- `s_ar_mixed_photo`
  - truth: `ملخص الطلب والشحن`
  - read:  `ملخحص الطلب والشحن`

- `s_ar_mixed_photo`
  - truth: `تم استلام طلبكم رقم A-7731 بتاريخ 15/03/2026، وسيتم شحنه عبر شركة DHL Express خلال 3 أيام عمل. للمتابعة زوروا الموقع www.example-shop.com أو راسلونا ع`
  - read:  `تم استلام طلبكم رقم A-7731 بتاريخ 15/03/2026 ؛ وسيتم شحنه عبر شركة DHL Express خلال 3 أيام عمل.`

- `s_ar_mixed_photo`
  - truth: `المنتجات المطلوبة`
  - read:  `المنتجا ت المطلوبة`

- `s_ar_mixed_photo`
  - truth: `• ضمان لمدة 24 شهراً (Warranty).`
  - read:  `* ضمان )60 24 (Warranty) Le`

- `s_ar_mixed_photo`
  - truth: `• إمكانية الإرجاع خلال 14 يوماً.`
  - read:  `» إمكانية الإرجاع خلال 14 Log`

- `s_ar_mixed_photo`
  - truth: `• الدعم الفني عبر الهاتف: +90 212 555 01 23.`
  - read:  `٠ الدعم الفني عبر الهاتف: +90 212 555 01 23`

- `s_ar_mixed_photo`
  - truth: `Doxora Test Shop – VAT 1234567890`
  - read:  `Doxora Test Shop - VAT 1 234567890`

- `s_ar_report_photo`
  - truth: `شركة النور للخدمات – تقرير ربع سنوي`
  - read:  `تقرير الأداء للربع الأول`

- `s_ar_report_photo`
  - truth: `شهد الربع الأول من عام 2026 نمواً ملحوظاً في عدد العملاء الجدد، إذ ارتفع عددهم بنسبة 18% مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق ا`
  - read:  `شهد الربع الأول من عام 6 نمواً ملحوظاً في sac العملاء الجدد. إذ ارتفع عددهم بنسبة 9618 مقارنة بالفترة نفسها من العام الماضي. وقد ساهم في ذلك إطلاق الخ`

- `s_ar_report_photo`
  - truth: `كما تحسّن متوسط زمن الاستجابة لطلبات الدعم الفني من 36 ساعة إلى 12 ساعة، وهو ما انعكس إيجاباً على مستوى رضا العملاء.`
  - read:  `كما تحسّن متوسط زمن الاستجابة لطلبات الدعم sl من 36 ساعة إلى 12 ساعة.؛ وهو ما اتعكس إيجاباً`

- `s_ar_report_photo`
  - truth: `ثانياً: أهم الإنجازات`
  - read:  `ثانياً: pai الإنجازات`

- `s_ar_report_photo`
  - truth: `• افتتاح فرعين جديدين في إسطنبول وأنقرة.`
  - read:  `» إفتتاح فرعين جديدين في إسطنبول وأنفرة.`

- `s_ar_report_photo`
  - truth: `• تدريب 45 موظفاً على نظام إدارة العلاقات.`
  - read:  `» wo 45 موظفا على نظام إدارة العلاقات.`

- `s_ar_report_photo`
  - truth: `• خفض تكاليف التشغيل بمقدار 7%.`
  - read:  `٠ خفض تكاليف التشغيل بمقدار 967.`

- `s_ar_report_photo`
  - truth: `• الحصول على شهادة الجودة الدولية.`
  - read:  `© الحصول على شهادة الجودة الدولية.`

- `s_ar_report_photo`
  - truth: `ثالثاً: الخطوات القادمة`
  - read:  `Wy الخطوات القادمة`

- `s_ar_report_photo`
  - truth: `2- إطلاق تطبيق الهاتف المحمول بنهاية الربع الثاني.`
  - read:  `2- إطلاق تطبيق الهاتف المحمودل بنهاية الربع الثاني.`

- `s_ar_report_photo`
  - truth: `سري – للاستخدام الداخلي فقط`
  - read:  `1- استكمال دراسة السوق في المنطقة الجنوبية.`

- `s_ar_table_photo`
  - truth: `بلدية الحي – إدارة الشؤون المالية`
  - read:  `(nothing close: the line is missing)`

- `s_ar_table_photo`
  - truth: `كشف المصروفات الشهرية`
  - read:  `كشف \ لمصروفا بت \ لشهرية`

- `s_ar_table_photo`
  - truth: `يبين الجدول التالي مصروفات الإدارة خلال الأشهر الثلاثة الماضية، والمبالغ بالليرة التركية، وقد جرى تدقيقها من قبل قسم المحاسبة.`
  - read:  `يبين الجدول Je مصروفات الإدارة خلال الأشهر الثلاثة الماضية. المبالغ Eh التركية» وقد جرى تدقيقها من قبل قسم المحاسبة.`

- `s_ar_table_photo`
  - truth: `الشهر البند المبلغ الحالة`
  - read:  `را الكهرياء 8,200 ملافوخ`

- `s_ar_table_photo`
  - truth: `يناير الصيانة 12,500 مدفوع`
  - read:  `| ماس النظافة 9,400 مدفوع`

- `s_ar_table_photo`
  - truth: `فبراير الكهرباء 8,200 مدفوع`
  - read:  `را الكهرياء 8,200 ملافوخ`

- `s_ar_table_photo`
  - truth: `مارس المياه 3,750 معلّق`
  - read:  `| ماس النظافة 9,400 مدفوع`

- `s_ar_table_photo`
  - truth: `مارس النظافة 9,400 مدفوع`
  - read:  `| ماس النظافة 9,400 مدفوع`

- `s_ar_table_photo`
  - truth: `يتبيّن من الجدول أن مجموع المبالغ المدفوعة بلغ 30,100 ليرة، وأن المبلغ المعلّق سيُسدّد خلال الأسبوع القادم.`
  - read:  `et من الجدول أن pI case المدفوعة بلغ 30,100 ليرة» وأن المبلغ ode dali خلال الأسبوع القادم. ا 1 iS cates Cc 3 re ا وي`

- `s_ar_table_photo`
  - truth: `صفحة مخصصة للتدقيق المالي`
  - read:  `كشف \ لمصروفا بت \ لشهرية`

- `s_doc_p1_photo`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `المعلومات الأساسية التي يحتاجها ولي الأمر خلال العام`

- `s_doc_p1_photo`
  - truth: `نرحب بكم في مدرسة الأمل الأهلية، ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على المعلومات الأساسية التي يحتاجها ولي الأمر خلال العام.`
  - read:  `نرحب بكم في مدرسة الأمل الأهلية. ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على`

- `s_doc_p1_photo`
  - truth: `يبدأ الدوام الرسمي في الساعة الثامنة صباحاً وينتهي في الساعة الثانية والنصف ظهراً، من الأحد إلى الخميس.`
  - read:  `يبدأ الدوام الرسمي في الساعة الثامتة صباحاً ويتتهي في الساعة الثانية والنصف heb من الأحد إلى`

- `s_doc_p1_photo`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `نرحب بكم في مدرسة الأمل الأهلية. ونتطلع إلى عام دراسي حافل بالإنجازات. يحتوي هذا الدليل على`

- `s_doc_p1_photo`
  - truth: `1`
  - read:  `(nothing close: the line is missing)`

- `s_doc_p2_photo`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `مدرسة الأمل الأهلبة -`

- `s_doc_p2_photo`
  - truth: `المرحلة الرسوم السنوية القسط الأول`
  - read:  `المرحلة الابتدائية المتوسطة الثانوية`

- `s_doc_p2_photo`
  - truth: `الابتدائية 18,000 6,000`
  - read:  `18,000 21,500 25,000`

- `s_doc_p2_photo`
  - truth: `المتوسطة 21,500 7,500`
  - read:  `18,000 21,500 25,000`

- `s_doc_p2_photo`
  - truth: `الثانوية 25,000 9,000`
  - read:  `6,000 7,500 9,000`

- `s_doc_p2_photo`
  - truth: `يمكن سداد الرسوم على ثلاثة أقساط، ويُمنح خصم قدره 10% للأخوة من الأسرة الواحدة.`
  - read:  `zug خصم قدره 9610 للأخوة من الأسرة الواحدة.`

- `s_doc_p2_photo`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `مدرسة الأمل الأهلبة -`

- `s_doc_p3_photo`
  - truth: `مدرسة الأمل الأهلية – دليل ولي الأمر`
  - read:  `ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`

- `s_doc_p3_photo`
  - truth: `• إدارة المدرسة: 0212 555 01 00`
  - read:  `٠ إدارة المدرسة: 2 01555 00`

- `s_doc_p3_photo`
  - truth: `• شؤون الطلاب: 0212 555 01 11`
  - read:  `« شؤون الطلاب: 0212 555 01 11`

- `s_doc_p3_photo`
  - truth: `• البريد الإلكتروني: info@alamal-school.example`
  - read:  `» البريد الإلكتروني: info@alamal-school.example`

- `s_doc_p3_photo`
  - truth: `نحن سعداء بخدمتكم دائماً، ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`
  - read:  `ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`

- `s_doc_p3_photo`
  - truth: `مدرسة الأمل الأهلية – جميع الحقوق محفوظة`
  - read:  `ويمكنكم زيارة المدرسة في أي وقت خلال أوقات الدوام الرسمي.`

- `s_doc_p3_photo`
  - truth: `3`
  - read:  `(nothing close: the line is missing)`


*54 of 72 lines of the truth are not in the organised text exactly as written.*


### Arabic + Turkish + English (mixed)

- `s_mx_trilingual_photo`
  - truth: `Welcome Notice – Hoş Geldiniz`
  - read:  `Welcome Notice - Hoş Geldiniz`

- `s_mx_trilingual_photo`
  - truth: `Welcome to the community centre. The centre is open from Monday to Saturday, from nine in the morning until six in the evening. Registration is free f`
  - read:  `Welcome to the community centre. The centre is open from Monday to Saturday, from nine in the Morning until six in the evening. Registration is free f`

- `s_mx_trilingual_photo`
  - truth: `يسرنا استقبالكم في المركز المجتمعي. المركز مفتوح من الاثنين إلى السبت، من التاسعة صباحاً حتى السادسة مساءً. التسجيل مجاني للمقيمين.`
  - read:  `يسرنا استقبالكم في المركز المجتمعي. المركز مفتوح من الاثنين إلى cull من التاسعة bho حتى السادسة مساءً. التسجيل مجاني للمقيمين.`

- `s_mx_trilingual_photo`
  - truth: `10`
  - read:  `(nothing close: the line is missing)`


*4 of 7 lines of the truth are not in the organised text exactly as written.*


### Turkish

- `s_tr_cols_photo`
  - truth: `5`
  - read:  `(nothing close: the line is missing)`

- `s_tr_letter_photo`
  - truth: `Örnek Belediyesi – Yazı İşleri Müdürlüğü`
  - read:  `Gerekli Belgeler`

- `s_tr_letter_photo`
  - truth: `Gizlilik: Bu belge yalnızca ilgilisine verilmiştir.`
  - read:  `Gerekli Belgeler`


*3 of 24 lines of the truth are not in the organised text exactly as written.*


### English

- `s_en_cols_photo`
  - truth: `8`
  - read:  `(nothing close: the line is missing)`

- `s_en_plain_table_photo`
  - truth: `For bulk orders please contact the sales office at sales@example.com.`
  - read:  `For bulk orders please contact the sales Office at sales@example.com.`

- `s_en_report_photo`
  - truth: `Northwind Logistics – Annual Review`
  - read:  `(nothing close: the line is missing)`

- `s_en_report_photo`
  - truth: `• Expand the cold-chain fleet by 20 vehicles.`
  - read:  `e Expand the cold-chain fleet by 20 vehicles.`

- `s_en_report_photo`
  - truth: `• Open two regional hubs before September.`
  - read:  `¢ Open two regional hubs before September.`

- `s_en_report_photo`
  - truth: `• Reduce fuel use per parcel by 5%.`
  - read:  `« Reduce fuel use per parcel by 5%.`

- `s_en_report_photo`
  - truth: `Confidential – not for distribution`
  - read:  `(nothing close: the line is missing)`


*7 of 33 lines of the truth are not in the organised text exactly as written.*
