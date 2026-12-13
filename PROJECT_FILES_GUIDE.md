# دليل ملفات مشروع Buyora

هذا الدليل يشرح الملفات المتتبعة في مستودع Buyora. الملفات داخل `build/` و`.dart_tool/` و`.idea/` و`work/` و`outputs/` وإعدادات الجهاز المحلية مستثناة من Git؛ هي ملفات مولدة أو خاصة بجهازك وليست مصدر التطبيق.

## خريطة سريعة

- `lib/main.dart` يبدأ التطبيق ويجهز Supabase ومزودي الحالة.
- `lib/core/` يحتوي الإعدادات المشتركة: التوجيه، الاتصال بقاعدة البيانات، الألوان والحركة.
- `lib/features/` يحتوي شاشات العميل والأدمن وتسجيل الدخول.
- `lib/models/` يحول بيانات قاعدة البيانات إلى كائنات يستخدمها التطبيق.
- `supabase/migrations/` ينشئ الجداول والسياسات ودوال قاعدة البيانات.
- `assets/` يحتوي هوية Buyora ومقاطع الحركة.
- مجلدات `android/` و`ios/` و`web/` و`windows/` و`macos/` و`linux/` تربط Flutter بكل نظام تشغيل.

## ملفات جذر المشروع

| الملف | أهميته وما يفعله |
| --- | --- |
| `.gitignore` | يمنع Git من رفع نواتج البناء، الملفات المؤقتة، الأسرار، وإعدادات الجهاز. |
| `.metadata` | بيانات Flutter عن المشروع والقناة وإصدارات الترحيل؛ يستخدمها Flutter لإدارة المشروع. |
| `README.md` | وصف المشروع، إعداد Supabase، خطوات التشغيل، الحساب الإداري ومراحل المشروع. |
| `PROJECT_FILES_GUIDE.md` | هذا الشرح لمسارات المشروع ووظيفة كل ملف. |
| `analysis_options.yaml` | قواعد فحص Dart وFlutter التي تعرض أخطاء الأسلوب والتحليل. |
| `pubspec.yaml` | اسم التطبيق وإصداره وحزم Dart والخطوط والأصول التي يضمّنها Flutter. |
| `pubspec.lock` | يثبت الإصدارات الدقيقة للحزم حتى يحصل المطورون على بيئة متقاربة عند `flutter pub get`. |

## كود Flutter: ملفات `lib/`

| الملف | أهميته وما يفعله |
| --- | --- |
| `lib/main.dart` | نقطة البداية: يهيئ Supabase إذا كانت إعداداته موجودة، ويسجل مزودي الحالة، ويشغل `MaterialApp.router` والثيم واللغتين. |
| `lib/core/constants/app_constants.dart` | ثوابت اسم التطبيق والعبارة التعريفية. |
| `lib/core/routing/app_router.dart` | يعرف مسارات التطبيق، يربط كل مسار بالشاشة المناسبة، ويحمي صفحات العميل والأدمن حسب حالة الدخول والدور. |
| `lib/core/services/supabase_client.dart` | يقرأ رابط Supabase ومفتاح النشر من `--dart-define` ويوفر عميل Supabase موحدًا. |
| `lib/core/services/supabase_data.dart` | أدوات عامة لتحويل أسماء الحقول بين Dart وPostgres، وإنشاء UUID، وقراءة الصفوف كمستندات أو streams. |
| `lib/core/theme/app_theme.dart` | ألوان Buyora، الثيم الفاتح والداكن، الخطوط، مظهر الأزرار والبطاقات والحقول وانتقالات الصفحات. |
| `lib/core/theme/app_motion.dart` | مدد الحركة ومنحنيات easing المشتركة حتى تبقى انتقالات التطبيق متناسقة. |
| `lib/core/errors/.gitkeep` | ملف فارغ يحفظ مجلد معالجة الأخطاء في Git؛ لا يحتوي تنفيذًا حاليًا. |
| `lib/core/utils/.gitkeep` | يحفظ مجلد الأدوات العامة؛ لا توجد أدوات إضافية فيه حاليًا. |
| `lib/core/services/.gitkeep` | يحفظ المجلد في Git؛ ملفات الخدمة الفعلية موجودة بجواره. |
| `lib/data/datasources/.gitkeep` | مجلد محجوز لمصادر بيانات مستقبلية؛ لا يحتوي كودًا حاليًا. |
| `lib/data/repositories/.gitkeep` | مجلد محجوز لمستودعات بيانات عامة مستقبلية؛ لا يحتوي كودًا حاليًا. |
| `lib/models/.gitkeep` | يحفظ مجلد النماذج؛ النماذج الحالية هي الملفات الأخرى في المجلد. |
| `lib/models/product_model.dart` | نموذج المنتج: يقرأ السعر والتقييم والصور والمخزون والفئة من صفوف Supabase ويتعامل مع القيم الناقصة. |
| `lib/models/user_model.dart` | نموذج المستخدم المسجل في التطبيق، ويضم المعرف والاسم والبريد ودور العميل أو الأدمن. |
| `lib/shared/providers/auth_session_provider.dart` | يحتفظ بحالة الجلسة والدور، ويبلغ التوجيه عند تسجيل الدخول أو الخروج. |
| `lib/shared/providers/language_provider.dart` | يحفظ اختيار العربية أو الإنجليزية محليًا، ويبدل اللغة ويحدث واجهة التطبيق. |
| `lib/shared/providers/theme_provider.dart` | يحفظ اختيار الثيم الفاتح أو الداكن أو ثيم النظام. |
| `lib/shared/utils/buyora_text.dart` | قاموس الترجمات العربية للنصوص التي تم توصيلها بالدالة `buyoraText`. |
| `lib/shared/widgets/brand_mark.dart` | يعرض علامة Buyora من ملفات الأصول مع رمز بديل إذا تعذر تحميل الصورة. |
| `lib/shared/widgets/entrance_animation.dart` | حركة دخول تدريجية للعناصر عند ظهورها على الشاشة. |
| `lib/shared/widgets/language_toggle_button.dart` | أيقونة تبديل اللغة المستخدمة في شاشات العميل والأدمن وتسجيل الدخول. |
| `lib/shared/widgets/.gitkeep` | يحفظ مجلد الودجات المشتركة في Git. |
| `lib/features/bootstrap/presentation/bootstrap_screen.dart` | شاشة البداية والتعريف بالعلامة وصفحات الترحيب قبل الانتقال إلى تصفح المتجر. |
| `lib/features/auth/data/.gitkeep` | يحفظ مجلد بيانات المصادقة؛ التنفيذ في `auth_repository.dart`. |
| `lib/features/auth/data/auth_repository.dart` | يتصل بـSupabase Auth لإنشاء الحساب وتسجيل الدخول والخروج وتحديث جلسة المستخدم والدور. |
| `lib/features/auth/providers/.gitkeep` | يحفظ مجلد مزودي حالة المصادقة. |
| `lib/features/auth/providers/auth_provider.dart` | يدير حالة عمليات تسجيل الدخول والتسجيل واستعادة كلمة المرور وGoogle ويبلغ الشاشات بالنتيجة. |
| `lib/features/auth/presentation/.gitkeep` | يحفظ مجلد واجهات المصادقة. |
| `lib/features/auth/presentation/auth_screens.dart` | شاشات الدخول وإنشاء الحساب واستعادة كلمة المرور وزر Google ورسائل نجاح أو خطأ المصادقة. |
| `lib/features/customer/presentation/customer_screens.dart` | معظم واجهات المتجر: غلاف التنقل السفلي، الرئيسية، الأقسام، البحث، المفضلة، الملف الشخصي وتفاصيل المنتج والتقييم. |
| `lib/features/customer/categories/.gitkeep` | مجلد محجوز لفصل شاشات الأقسام مستقبلًا؛ الشاشات الحالية داخل `customer_screens.dart`. |
| `lib/features/customer/home/.gitkeep` | مجلد محجوز لشاشة الرئيسية؛ الشاشة الحالية داخل `customer_screens.dart`. |
| `lib/features/customer/search/.gitkeep` | مجلد محجوز لشاشة البحث؛ الشاشة الحالية داخل `customer_screens.dart`. |
| `lib/features/customer/favorites/.gitkeep` | مجلد محجوز لشاشة المفضلة؛ الشاشة الحالية في ملف شاشات العميل. |
| `lib/features/customer/products/.gitkeep` | يحفظ مجلد خدمات المنتجات. |
| `lib/features/customer/products/product_repository.dart` | يجلب المنتجات والفئات من Supabase مع البحث والتصفية حسب الفئة. |
| `lib/features/customer/products/favorite_store.dart` | يراقب المفضلة المتزامنة مع حساب المستخدم ويعالج الإضافة والحذف وتغير حالة المصادقة. |
| `lib/features/customer/cart/.gitkeep` | يحفظ مجلد السلة والشراء. |
| `lib/features/customer/cart/cart_repository.dart` | يقرأ سلة المستخدم ويضيف المنتجات ويغير الكميات ويحذف العناصر مع التحقق من المخزون. |
| `lib/features/customer/cart/checkout_screens.dart` | شاشات السلة وإتمام الشراء وملخص الطلب ورسالة نجاح الطلب. |
| `lib/features/customer/checkout/.gitkeep` | يحفظ مجلد منطق إتمام الشراء. |
| `lib/features/customer/checkout/checkout_repository.dart` | يجهز عمليات إتمام الطلب ومعرفات الطلب الفريدة، ويرسل الطلب إلى دوال قاعدة البيانات. |
| `lib/features/customer/orders/.gitkeep` | يحفظ مجلد الطلبات. |
| `lib/features/customer/orders/order_repository.dart` | يجلب طلبات العميل والأدمن ويراقب تحديثات حالة الطلب. |
| `lib/features/customer/orders/order_screens.dart` | يعرض سجل الطلبات وتفاصيل الطلب وحالة التوصيل وخطوات تقدم الطلب. |
| `lib/features/customer/profile/.gitkeep` | يحفظ مجلد خدمات وواجهات الملف الشخصي. |
| `lib/features/customer/profile/profile_repository.dart` | عمليات بيانات الملف الشخصي والعناوين المحفوظة والتفضيلات والإشعارات والقسائم والمراجعات. |
| `lib/features/customer/profile/profile_section_screen.dart` | صفحات أقسام الحساب مثل العناوين، الدفع، الإشعارات، المراجعات، سجل المشاهدة والخصوصية. |
| `lib/features/admin/dashboard/.gitkeep` | يحفظ مجلد لوحة الأدمن. |
| `lib/features/admin/dashboard/dashboard_repository.dart` | يجمع مؤشرات لوحة التحكم مثل الإيرادات والطلبات والمنتجات والعملاء ومبيعات الأيام الأخيرة. |
| `lib/features/admin/dashboard/admin_dashboard_screen.dart` | واجهة لوحة الأدمن وبطاقات الإحصاءات ومخطط الإيرادات والطلبات الحديثة وروابط الأدوات. |
| `lib/features/admin/products/.gitkeep` | يحفظ مجلد إدارة المنتجات. |
| `lib/features/admin/products/admin_product_repository.dart` | عمليات الأدمن على المنتجات ورفع صور المنتجات إلى تخزين Supabase. |
| `lib/features/admin/products/product_management_screen.dart` | قائمة منتجات الإدارة والبحث وفتح نموذج الإضافة أو التعديل. |
| `lib/features/admin/products/product_form_screen.dart` | نموذج إضافة أو تعديل منتج وحقوله وصوره وسعره ومخزونه وفئته. |
| `lib/features/admin/categories/.gitkeep` | يحفظ مجلد إدارة الفئات. |
| `lib/features/admin/categories/category_management_screen.dart` | عرض الفئات وإضافتها وتعديلها وإدارة صورها وحالتها. |
| `lib/features/admin/customers/.gitkeep` | يحفظ مجلد إدارة العملاء. |
| `lib/features/admin/customers/customer_management_screen.dart` | قائمة حسابات العملاء والبحث فيها وعرض معلوماتهم وطلباتهم. |
| `lib/features/admin/orders/.gitkeep` | يحفظ مجلد إدارة الطلبات. |
| `lib/features/admin/orders/order_management_screen.dart` | البحث في الطلبات وتصفية حالتها وتحديث حالة الطلب من واجهة الأدمن. |
| `lib/features/admin/inventory/.gitkeep` | يحفظ مجلد المخزون. |
| `lib/features/admin/inventory/inventory_screen.dart` | متابعة كميات المنتجات والبحث وإظهار المنتجات منخفضة المخزون. |
| `lib/features/admin/analytics/.gitkeep` | مكان مخصص لتحليلات مستقلة مستقبلًا؛ المؤشرات الحالية في لوحة التحكم. |
| `lib/features/admin/presentation/admin_profile_screen.dart` | صفحة ملف الأدمن وخيارات حسابه ومظهر التطبيق. |

## Supabase: قاعدة البيانات والوظائف

شغّل ملفات الترحيل بالترتيب الزمني في مشروع Supabase جديد فارغ فقط. المشروع الحالي قد يكون مطبقًا عليه هذه الترحيلات بالفعل.

| الملف | أهميته وما يفعله |
| --- | --- |
| `supabase/migrations/202611050001_buyora_schema.sql` | المخطط الأساسي: الملفات الشخصية والفئات والمنتجات والمفضلة والسلة والقسائم والطلبات وسجلات المخزون؛ يضيف سياسات RLS ودور الأدمن ودوال المستخدم الجديد. |
| `supabase/migrations/202611050002_checkout_and_admin.sql` | دوال قاعدة البيانات الآمنة لإتمام الطلب وتحديث حالته وتعديل المخزون وقراءة إعدادات التوصيل. |
| `supabase/migrations/20261202053629_direct_checkout.sql` | دالة شراء مباشر لمنتج واحد دون إضافته إلى السلة أولًا، مع الحماية من تكرار الطلب والتحقق من المخزون والسعر. |
| `supabase/migrations/20261202070000_customer_profile_features.sql` | جداول العناوين وتفضيلات العميل والإشعارات ومراجعات المنتجات، وسياسات الوصول ودوال القسائم والتقييم وتحديث الحساب والعنوان الافتراضي. |
| `supabase/migrations/20261202090000_public_product_reviews.sql` | دالة تعرض مراجعات المنتج وإحصاءات عدد المقيّمين والتقييمات للزوار والعملاء. |
| `supabase/migrations/20261202100000_unrestricted_customer_feedback.sql` | مسار مراجعات العملاء الحالي: استقبال التقييمات والتعليقات، سياسات القراءة والكتابة، وإعادة حساب متوسط تقييم المنتج. |

## استيراد البيانات والملفات التجريبية

| الملف | أهميته وما يفعله |
| --- | --- |
| `tools/import_dummyjson.py` | سكربت Python يجلب كتالوج DummyJSON ويرفع الفئات والمنتجات إلى Supabase عبر REST API مع إعادة المحاولة. يحتاج بيانات Supabase السرية محليًا في PowerShell؛ لا تضعها داخل Flutter أو Git. |
| `test/product_model_test.dart` | يتحقق من تحويل بيانات المنتج بما فيها الأرقام والحقول الناقصة إلى `ProductModel`. |
| `test/checkout_repository_test.dart` | يتحقق من إنشاء معرفات طلبات UUID مختلفة لاستخدامها في منع تكرار إنشاء الطلب. |

## الصور والحركة

| الملف | الاستخدام |
| --- | --- |
| `assets/brand/buyora_app_icon.jpg` | نسخة صورة أيقونة Buyora الأصلية. |
| `assets/brand/buyora_launcher_icon.png` | أيقونة عالية الدقة لمشغلات التطبيقات. |
| `assets/brand/buyora_mark.png` | علامة Buyora التي يعرضها ويدجت `BrandMark`. |
| `assets/brand/buyora_platform_icon.png` | أصل صورة الأيقونة المستخدم لإنتاج نسخ المنصات. |
| `assets/motion/buyora_brand_intro.mp4` | فيديو مقدمة العلامة. |
| `assets/motion/buyora_brand_intro_preview.png` | صورة معاينة لفيديو المقدمة. |
| `assets/motion/buyora_brand_outro.mp4` | فيديو نهاية العلامة. |
| `assets/motion/buyora_flash_sale_preview.png` | معاينة تصميم حملة التخفيض. |
| `assets/motion/buyora_flash_sale_story_template.mp4` | قالب فيديو قصة التخفيضات. |

## إعدادات Android

هذه الملفات تجعل Flutter يبني التطبيق ويشغله على Android. أغلب ملفات Gradle وموارد Android القياسية هي إعدادات منصة وليست منطق المتجر.

| الملف | أهميته |
| --- | --- |
| `android/.gitignore` | يستثني ملفات Android المحلية والبناء من Git. |
| `android/settings.gradle.kts` | يعرّف إضافات Gradle ومجلدات وحدات المشروع. |
| `android/build.gradle.kts` | إعدادات Gradle العامة على مستوى مشروع Android. |
| `android/gradle.properties` | خصائص بناء Gradle وذاكرة JVM. |
| `android/gradle/wrapper/gradle-wrapper.properties` | يحدد نسخة Gradle التي يستخدمها المشروع. |
| `android/app/build.gradle.kts` | إعداد وحدة التطبيق، رقم الحزمة `com.buyora.buyora`، نسخة التطبيق وإعدادات Kotlin/Java. |
| `android/app/src/main/AndroidManifest.xml` | تعريف تطبيق Android، نقطة تشغيل Flutter، الأذونات والبيانات الوصفية. |
| `android/app/src/main/kotlin/com/buyora/buyora/MainActivity.kt` | نقطة دخول Android الأصلية التي تشغل `FlutterActivity`. |
| `android/app/src/main/res/drawable/launch_background.xml` | خلفية بدء التطبيق على Android. |
| `android/app/src/main/res/drawable-v21/launch_background.xml` | نسخة خلفية البدء للأجهزة التي تعمل بإصدارات Android الحديثة. |
| `android/app/src/main/res/values/colors.xml` | ألوان موارد Android المستخدمة في شاشة بدء التشغيل أو واجهة النظام. |
| `android/app/src/main/res/values/styles.xml` | نمط نافذة التطبيق وشاشة البداية في الوضع الفاتح. |
| `android/app/src/main/res/values-night/styles.xml` | نمط موارد Android الليلي. |
| `android/app/src/profile/AndroidManifest.xml` | إعدادات Manifest الخاصة ببناء Profile لتشخيص الأداء. |
| `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` | أيقونة Android بكثافة MDPI. |
| `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` | أيقونة Android بكثافة HDPI. |
| `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` | أيقونة Android بكثافة XHDPI. |
| `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` | أيقونة Android بكثافة XXHDPI. |
| `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` | أيقونة Android بكثافة XXXHDPI. |

## إعدادات iOS

| الملف | أهميته |
| --- | --- |
| `ios/.gitignore` | يستثني مخرجات Xcode والملفات المؤقتة الخاصة بـiOS. |
| `ios/Flutter/AppFrameworkInfo.plist` | بيانات إطار Flutter الذي يضمّن داخل تطبيق iOS. |
| `ios/Flutter/Debug.xcconfig` | إعدادات بناء Debug لربط إعدادات Flutter بـXcode. |
| `ios/Flutter/Release.xcconfig` | إعدادات بناء Release لربط إعدادات Flutter بـXcode. |
| `ios/Runner.xcodeproj/project.pbxproj` | مشروع Xcode الرئيسي: ملفات التطبيق وأهداف البناء والإعدادات. |
| `ios/Runner.xcodeproj/project.xcworkspace/contents.xcworkspacedata` | تعريف مساحة عمل Xcode التابعة لمشروع Runner. |
| `ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist` | تفضيلات فحص مساحة العمل المشتركة في Xcode. |
| `ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings` | إعدادات مساحة عمل Xcode المشتركة. |
| `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme` | مخطط البناء والتشغيل والاختبار في Xcode. |
| `ios/Runner.xcworkspace/contents.xcworkspacedata` | تعريف مساحة عمل iOS التي يفتحها Xcode. |
| `ios/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist` | تفضيلات فحص مساحة العمل. |
| `ios/Runner.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings` | الإعدادات المشتركة لمساحة عمل Runner. |
| `ios/Runner/AppDelegate.swift` | تهيئة التطبيق الأصلي وربط Flutter عند التشغيل على iOS. |
| `ios/Runner/SceneDelegate.swift` | إدارة مشاهد ونافذة تطبيق iOS. |
| `ios/Runner/Info.plist` | اسم التطبيق ومعرفه وإعدادات وبيانات iOS الوصفية. |
| `ios/Runner/Runner-Bridging-Header.h` | جسر رؤوس Objective-C الذي يسمح بربطها بكود Swift عند الحاجة. |
| `ios/Runner/Base.lproj/Main.storyboard` | تعريف واجهة نافذة التشغيل الأصلية لـiOS. |
| `ios/Runner/Base.lproj/LaunchScreen.storyboard` | شاشة الإطلاق الأصلية قبل ظهور واجهة Flutter. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json` | يربط صور أيقونة التطبيق بمقاسات iOS المطلوبة. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png` | أيقونة مقاس 20 نقطة بكثافة 1x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png` | أيقونة مقاس 20 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png` | أيقونة مقاس 20 نقطة بكثافة 3x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png` | أيقونة إعدادات مقاس 29 نقطة بكثافة 1x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png` | أيقونة إعدادات مقاس 29 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png` | أيقونة إعدادات مقاس 29 نقطة بكثافة 3x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png` | أيقونة نظام مقاس 40 نقطة بكثافة 1x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png` | أيقونة نظام مقاس 40 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png` | أيقونة نظام مقاس 40 نقطة بكثافة 3x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png` | أيقونة الشاشة الرئيسية 60 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png` | أيقونة الشاشة الرئيسية 60 نقطة بكثافة 3x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png` | أيقونة iPad مقاس 76 نقطة بكثافة 1x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png` | أيقونة iPad مقاس 76 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png` | أيقونة iPad Pro مقاس 83.5 نقطة بكثافة 2x. |
| `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png` | الأيقونة الكبيرة المستخدمة في App Store. |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/Contents.json` | يربط صور شاشة الإطلاق بمقاساتها. |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png` | صورة شاشة الإطلاق الأصلية. |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png` | صورة شاشة الإطلاق بكثافة 2x. |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png` | صورة شاشة الإطلاق بكثافة 3x. |
| `ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md` | ملاحظة Flutter الافتراضية حول أصول صورة شاشة الإطلاق. |
| `ios/RunnerTests/RunnerTests.swift` | نقطة بدء لاختبارات المضيف الأصلية في Xcode. |

## إعدادات macOS

| الملف | أهميته |
| --- | --- |
| `macos/.gitignore` | يستثني مخرجات Xcode والملفات المحلية لـmacOS. |
| `macos/Flutter/Flutter-Debug.xcconfig` | إعدادات ربط Flutter ببناء Debug على macOS. |
| `macos/Flutter/Flutter-Release.xcconfig` | إعدادات ربط Flutter ببناء Release على macOS. |
| `macos/Flutter/GeneratedPluginRegistrant.swift` | تسجيل إضافات Flutter الأصلية في تطبيق macOS؛ يُولد تلقائيًا. |
| `macos/Runner.xcodeproj/project.pbxproj` | مشروع Xcode الخاص بتطبيق macOS. |
| `macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme` | مخطط تشغيل وبناء Runner في Xcode. |
| `macos/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist` | إعدادات فحص مساحة عمل Xcode. |
| `macos/Runner.xcworkspace/contents.xcworkspacedata` | تعريف مساحة عمل التطبيق. |
| `macos/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist` | إعداد فحص مساحة العمل. |
| `macos/Runner/AppDelegate.swift` | نقطة التهيئة الأصلية لتطبيق Flutter على macOS. |
| `macos/Runner/MainFlutterWindow.swift` | ينشئ نافذة macOS ويضع محرك Flutter داخلها. |
| `macos/Runner/Base.lproj/MainMenu.xib` | تعريف قوائم التطبيق الأصلية في macOS. |
| `macos/Runner/Info.plist` | اسم التطبيق ومعرفه وإعدادات macOS الوصفية. |
| `macos/Runner/DebugProfile.entitlements` | صلاحيات تطبيق Debug/Profile على macOS. |
| `macos/Runner/Release.entitlements` | صلاحيات تطبيق Release على macOS. |
| `macos/Runner/Configs/AppInfo.xcconfig` | اسم التطبيق ورقم الإصدار ومعرف الحزمة. |
| `macos/Runner/Configs/Debug.xcconfig` | إعدادات بناء Debug الخاصة بـRunner. |
| `macos/Runner/Configs/Release.xcconfig` | إعدادات بناء Release الخاصة بـRunner. |
| `macos/Runner/Configs/Warnings.xcconfig` | إعدادات تحذيرات مترجم Xcode. |
| `macos/RunnerTests/RunnerTests.swift` | نقطة بدء اختبارات المضيف الأصلية في Xcode. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json` | وصف صور أيقونة تطبيق macOS. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_16.png` | أيقونة 16 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_32.png` | أيقونة 32 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_64.png` | أيقونة 64 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_128.png` | أيقونة 128 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png` | أيقونة 256 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_512.png` | أيقونة 512 بكسل. |
| `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png` | أيقونة 1024 بكسل. |

## إعدادات Linux

| الملف | أهميته |
| --- | --- |
| `linux/.gitignore` | يستثني ملفات بناء Linux المحلية. |
| `linux/CMakeLists.txt` | إعداد مشروع CMake الرئيسي لتطبيق Linux. |
| `linux/flutter/CMakeLists.txt` | ربط مكتبات Flutter وإضافاته ببناء Linux. |
| `linux/flutter/generated_plugin_registrant.cc` | يسجل إضافات Flutter المكتوبة بـC++؛ ملف مولد. |
| `linux/flutter/generated_plugin_registrant.h` | تعريفات التسجيل المولدة للإضافات. |
| `linux/flutter/generated_plugins.cmake` | قائمة إضافات Flutter المولدة التي يضمّنها CMake. |
| `linux/runner/CMakeLists.txt` | إعداد بناء برنامج Runner الأصلي. |
| `linux/runner/main.cc` | نقطة بدء تطبيق Linux. |
| `linux/runner/my_application.cc` | إنشاء تطبيق GTK وربط نافذته بمحرك Flutter. |
| `linux/runner/my_application.h` | تعريف واجهة كائن تطبيق GTK. |

## إعدادات Windows

| الملف | أهميته |
| --- | --- |
| `windows/.gitignore` | يستثني ملفات بناء Windows المحلية. |
| `windows/CMakeLists.txt` | إعداد CMake الرئيسي لتطبيق Windows. |
| `windows/flutter/CMakeLists.txt` | يربط Flutter وإضافاته بمشروع Windows. |
| `windows/flutter/generated_plugin_registrant.cc` | يسجل الإضافات الأصلية المولدة. |
| `windows/flutter/generated_plugin_registrant.h` | تعريف التسجيل المولد لإضافات Windows. |
| `windows/flutter/generated_plugins.cmake` | قائمة الإضافات التي يضيفها CMake. |
| `windows/runner/CMakeLists.txt` | إعداد بناء ملف التطبيق الأصلي. |
| `windows/runner/main.cpp` | نقطة بدء برنامج Windows. |
| `windows/runner/flutter_window.cpp` | ينشئ نافذة Windows ويعرض محرك Flutter فيها. |
| `windows/runner/flutter_window.h` | تعريف نافذة Flutter لنظام Windows. |
| `windows/runner/win32_window.cpp` | تفاصيل إنشاء نافذة Win32 والتعامل معها. |
| `windows/runner/win32_window.h` | تعريف واجهة نافذة Win32. |
| `windows/runner/utils.cpp` | دوال مساعدة للتطبيق الأصلي على Windows. |
| `windows/runner/utils.h` | تعريفات الدوال المساعدة لـWindows. |
| `windows/runner/resource.h` | أرقام موارد Windows المستخدمة في ملف الموارد. |
| `windows/runner/Runner.rc` | موارد التطبيق مثل معلومات النسخة والأيقونة. |
| `windows/runner/resources/app_icon.ico` | أيقونة تطبيق Windows. |
| `windows/runner/runner.exe.manifest` | بيانات تشغيل Windows مثل مستوى التوافق والهوية المرئية. |

## إعدادات Web

| الملف | أهميته |
| --- | --- |
| `web/index.html` | صفحة HTML التي تحمل تطبيق Flutter Web وتحدد العنوان والأيقونة. |
| `web/manifest.json` | بيانات تثبيت التطبيق كـPWA، اسمه وأيقوناته وألوانه. |
| `web/favicon.png` | أيقونة التبويب في المتصفح. |
| `web/icons/Icon-192.png` | أيقونة Web/PWA بمقاس 192 بكسل. |
| `web/icons/Icon-512.png` | أيقونة Web/PWA بمقاس 512 بكسل. |
| `web/icons/Icon-maskable-192.png` | نسخة قابلة للقص حسب شكل أيقونة النظام بمقاس 192. |
| `web/icons/Icon-maskable-512.png` | نسخة قابلة للقص حسب شكل أيقونة النظام بمقاس 512. |

## مجلدات فارغة محفوظة في Git

كل ملف `.gitkeep` في القائمة التالية فارغ، ووظيفته إبقاء مجلد العمل في المستودع حتى قبل إضافة ملفات إليه: `lib/data/datasources/`، `lib/data/repositories/`، `lib/features/admin/analytics/`، `lib/features/admin/categories/`، `lib/features/admin/customers/`، `lib/features/admin/dashboard/`، `lib/features/admin/inventory/`، `lib/features/admin/orders/`، `lib/features/admin/products/`، `lib/features/auth/data/`، `lib/features/auth/presentation/`، `lib/features/auth/providers/`، `lib/features/customer/cart/`، `lib/features/customer/categories/`، `lib/features/customer/checkout/`، `lib/features/customer/favorites/`، `lib/features/customer/home/`، `lib/features/customer/orders/`، `lib/features/customer/products/`، `lib/features/customer/profile/`، `lib/features/customer/search/`، `lib/shared/widgets/`.

## مسار الطلب باختصار

الشاشة في `features/` تستقبل فعل المستخدم، ثم تستدعي Repository الخاص بالميزة. المستودع يستخدم `SupabaseConfig.client` أو أدوات `supabase_data.dart`، وتتحقق سياسات RLS ودوال SQL من صلاحيات المستخدم وتنفذ التغييرات. تتحول النتائج إلى نماذج مثل `ProductModel`، ثم يعيد Flutter بناء الشاشة عند تحديث Provider أو Stream.
