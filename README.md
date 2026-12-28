# My AI Studio

تطبيق Flutter عربي للمحادثة مع مزوّدي الذكاء الاصطناعي المتوافقين مع واجهة OpenAI أو Anthropic.

## التنزيل

تُنشر صفحة التنزيل تلقائيًا من GitHub Actions عند تحديث الفرع `main`. بعد أول نشر ناجح، يعرض سجل مهمة النشر رابط صفحة GitHub Pages. كما يرفق سير العمل ملف APK كـ artifact باسم `my-ai-studio-apk`.

## بناء APK محليًا

```sh
flutter create . --platforms=android --org com.personal
flutter pub get
flutter build apk --release
```

يتطلب التطبيق إدخال مفتاح API من داخل تبويب المزوّدين. لا تضع مفاتيح API في صفحة الموقع؛ تُخزّن المفاتيح التي يضيفها المستخدم محليًا على جهاز Android.
