# دليل رفع منصة «الدحيح (Al Daheeh)» على السيرفر (Server Deployment Handoff)

هذه النسخة نظيفة وخالية تماماً من أي أسرار محلية أو ملفات مؤقتة (`.env` والمفاتيح وملفات البناء مستبعدة للأمان).

---

## 1. المتطلبات على السيرفر (Linux VPS)
- Docker + Docker Compose v2
- دومين يشير إلى IP السيرفر (مع Reverse Proxy مثل Caddy أو Nginx لشهادة HTTPS)
- (اختياري لبناء Flutter على نفس الجهاز أو محلياً): Flutter SDK 3.47+

---

## 2. تجهيز مفاتيح JWT وملف `.env`

1. أنشئ مجلد مفاتيح JWT وولّد زوج مفاتيح **Ed25519** جديد خاص بالسيرفر:
   ```bash
   mkdir -p infra/keys
   openssl genpkey -algorithm ED25519 -out infra/keys/jwt-private.pem
   openssl pkey -in infra/keys/jwt-private.pem -pubout -out infra/keys/jwt-public.pem
   chmod 600 infra/keys/jwt-private.pem
   ```

2. انسخ `.env.example` إلى `.env` وعدّل القيم الأساسية التالية:
   ```bash
   cp .env.example .env
   ```
   أهم المتغيرات المطلوب ضبطها للإنتاج:
   - `APP_ENV=production`
   - `POSTGRES_PASSWORD=<كلمة مرور قوية>`
   - `DATABASE_URL=postgresql+asyncpg://student_app:<نفس_كلمة_المرور>@db:5432/student_learning`
   - `CORS_ORIGINS=["https://learn.example.com"]` *(دومين لوحة الأدمن)*
   - `ADMIN_COOKIE_SECURE=true`
   - `AUTH_RATE_LIMIT_BACKEND=database`
   - `TRUSTED_PROXY_CIDRS=["127.0.0.1/32"]` *(أو CIDR الخاص بـ Nginx/Caddy)*
   - **(اختياري — OCR محلي عربي/إنجليزي)**: `OCR_PROVIDER=tesseract` *(مثبّت جاهز داخل `Dockerfile.api` مع `ara+eng` و`poppler-utils`)*
   - **(اختياري — استعادة كلمة المرور)**: `MAIL_PROVIDER=smtp` مع بيانات SMTP.
   - **(اختياري — المساعد الذكي)**: `AI_PROVIDER=openrouter` مع `OPENROUTER_API_KEY`، أو `AI_PROVIDER=ollama` + `OLLAMA_MODEL`.

---

## 3. تشغيل الباك إند وقاعدة البيانات والـ Worker

```bash
docker compose --env-file .env -f infra/compose.prod.yaml up -d --build
```

تحقق من الجاهزية:
```bash
curl http://127.0.0.1:8000/api/v1/health/ready
# المتوقع: {"status":"ok","service":"Student Learning API","version":"0.1.0","database":"connected"}
```

---

## 4. إنشاء أول حساب أدمن
1. سجّل حساباً جديداً عبر التطبيق أو عبر `POST /api/v1/auth/register`.
2. امنحه صلاحية `admin` في قاعدة البيانات:
   ```bash
   docker compose --env-file .env -f infra/compose.prod.yaml exec db \
     psql -U student_app -d student_learning -c \
     "INSERT INTO user_roles (user_id, role_id)
      SELECT id, '00000000-0000-0000-0000-000000000002'
      FROM users WHERE email = 'admin@example.com'
      ON CONFLICT DO NOTHING;"
   ```

---

## 5. بناء لوحة الأدمن (`apps/admin`) ورفعها خلف HTTPS
على أي جهاز به Flutter:
```bash
cd apps/admin
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=https://learn.example.com/api/v1
```
ثم انسخ محتوى `apps/admin/build/web/` إلى السيرفر (مثلاً `/srv/al-daheeh-admin-web`) واستخدم `infra/Caddyfile.example` (أو ما يعادله في Nginx) لتقديم لوحة الأدمن وتمرير `/api/*` إلى `127.0.0.1:8000` على **نفس الدومين**.

---

## 6. بناء نسخة الإنتاج لتطبيق الطالب (`Release APK`)
1. أنشئ مفتاح التوقيع (`Keystore`) مرة واحدة واحتفظ بنسخة احتياطية آمنة منه:
   ```bash
   keytool -genkey -v -keystore al-daheeh-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias aldaheeh
   ```
2. مرّر متغيرات التوقيع ثم ابنِ الـ APK مربوطاً بدومين السيرفر:
   ```bash
   export ANDROID_KEYSTORE_PATH="/path/to/al-daheeh-release.jks"
   export ANDROID_KEYSTORE_PASSWORD="..."
   export ANDROID_KEY_ALIAS="aldaheeh"
   export ANDROID_KEY_PASSWORD="..."

   cd apps/mobile
   flutter pub get
   flutter build apk --release --dart-define=API_BASE_URL=https://learn.example.com/api/v1
   ```
   سيخرج ملف الـ APK النهائي الجاهز للتوزيع في:
   `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`

---

## 7. ملاحظات أمان وتشغيل مهمة
- راجع `docs/deployment.md` لقائمة بوابات الإطلاق التفصيلية.
- لا ترفع أبداً ملف `.env` أو `jwt-private.pem` أو `al-daheeh-release.jks` على أي مستودع عام.
- لا تكشف مجلد التخزين `app_storage` مباشرة عبر الويب؛ جميع الملفات تُقدّم عبر مسارات الـ API المحمية فقط.
