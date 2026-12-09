# YDP mobile (Flutter)

Багийн Supabase backend дээр ажилладаг YDP хөтөлбөрийн мобайл апп. Дизайн (Stitch) өөрчлөгдөөгүй, зөвхөн өгөгдлийн давхарга жинхэнэ backend-тэй холбогдсон.

## Ажиллуулах
```bash
flutter pub get
flutter run
```
Өөр Supabase төсөл ашиглах бол:
```bash
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_xxx
```

## Нэвтрэх
Бүртгэлийг фаси/админ үүсгэнэ (апп дээр өөрөө бүртгүүлэх хэсэг байхгүй). И-мэйл эсвэл YDP ID + нууц үг, "Сурагч" / "Фаси" табыг бүртгэлийн эрхтэй тааруулна.

## Бүтэц
- `lib/services/` — Supabase үйлчилгээ (auth, course, data, extra/realtime/presence)
- `lib/screens/` — курс, хичээл, даалгавар, ирц (багийн бэлэн дэлгэц)
- `lib/*_page.dart` — дизайн хэвээр, data нь services-ээс
