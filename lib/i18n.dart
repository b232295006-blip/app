import 'package:flutter/material.dart' as m;
import 'package:shared_preferences/shared_preferences.dart';

/// Аппын хэл (MN / EN). Хадгалагдсан сонголтыг төхөөрөмж дээр санана.
class Lang extends m.ChangeNotifier {
  Lang._();
  static final Lang instance = Lang._();

  bool _en = false;
  bool get isEn => _en;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _en = p.getString('lang') == 'en';
    } catch (_) {}
  }

  Future<void> setEn(bool v) async {
    if (v == _en) return;
    _en = v;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('lang', v ? 'en' : 'mn');
    } catch (_) {}
  }
}

/// Монгол текстийг одоогийн хэл рүү хөрвүүлнэ. Олдохгүй бол эх текстээ буцаана.
String tr(String s) {
  if (!Lang.instance.isEn) return s;
  final direct = _en[s];
  if (direct != null) return direct;
  for (final r in _rules) {
    final mt = r.$1.firstMatch(s);
    if (mt != null) return r.$2(mt);
  }
  return s;
}

/// Flutter-ийн `Text`-ийг орлох widget: ижил параметртэй, гэхдээ текстээ
/// хөрвүүлж харуулна. const хэвээр ашиглагдана.
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : textSpan = null;

  const Text.rich(
    this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : data = null;

  final String? data;
  final m.InlineSpan? textSpan;
  final m.TextStyle? style;
  final m.StrutStyle? strutStyle;
  final m.TextAlign? textAlign;
  final m.TextDirection? textDirection;
  final m.Locale? locale;
  final bool? softWrap;
  final m.TextOverflow? overflow;
  final m.TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final m.TextWidthBasis? textWidthBasis;
  final m.TextHeightBehavior? textHeightBehavior;
  final m.Color? selectionColor;

  @override
  m.Widget build(m.BuildContext context) {
    if (textSpan != null) {
      return m.Text.rich(
        textSpan!,
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        textDirection: textDirection,
        locale: locale,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: semanticsLabel,
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
        selectionColor: selectionColor,
      );
    }
    return m.Text(
      tr(data ?? ''),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

typedef _Rule = (RegExp, String Function(Match));

String _g(Match m, int i) => m.group(i) ?? '';

final List<_Rule> _rules = [
  (RegExp(r'^Хадгалахад алдаа гарлаа: (.*)$', dotAll: true), (m) => 'Could not save: ${_g(m, 1)}'),
  (RegExp(r'^(\d+) мин өмнө$'), (m) => '${_g(m, 1)} min ago'),
  (RegExp(r'^(\d+) цагийн өмнө$'), (m) => '${_g(m, 1)} h ago'),
  (RegExp(r'^(\d+) өдрийн өмнө$'), (m) => '${_g(m, 1)} d ago'),
  (RegExp(r'^(.*) хэсэгт нууцаар илгээгдлээ\.$'), (m) => 'Sent anonymously to ${_g(m, 1)}.'),
  (RegExp(r'^Чатны хэсэг · (\d+) онлайн$'), (m) => 'Chat room · ${_g(m, 1)} online'),
  (RegExp(r'^(.*) \((.*)\) · Онлайн$'), (m) => '${_g(m, 1)} (${tr(_g(m, 2))}) · Online'),
  (RegExp(r'^(\d+) хичээл үлдсэн$'), (m) => '${_g(m, 1)} lessons left'),
  (RegExp(r'^Сайн уу, (.*)$'), (m) => 'Hi, ${_g(m, 1)}'),
  (RegExp(r'^Өглөөний мэнд, (.*)$'), (m) => 'Good morning, ${_g(m, 1)}'),
  (RegExp(r'^Өдрийн мэнд, (.*)$'), (m) => 'Good afternoon, ${_g(m, 1)}'),
  (RegExp(r'^Оройн мэнд, (.*)$'), (m) => 'Good evening, ${_g(m, 1)}'),
  (RegExp(r'^(\d+) өдөр дараалан$'), (m) => '${_g(m, 1)}-day streak'),
  (RegExp(r'^Шилдэг: (\d+) өдөр · (\d+)/(\d+) тэмдэг$'), (m) => 'Best: ${_g(m, 1)} days · ${_g(m, 2)}/${_g(m, 3)} badges'),
  (RegExp(r'^Явц: (\d+)%$'), (m) => 'Progress: ${_g(m, 1)}%'),
  (RegExp(r'^(\d+) дедлайн$'), (m) => '${_g(m, 1)} deadlines'),
  (RegExp(r'^(\d+) / (\d+) хичээл · (.*)$'), (m) => '${_g(m, 1)} / ${_g(m, 2)} lessons · ${tr(_g(m, 3))}'),
  (RegExp(r'^(\d+) шинэ$'), (m) => '${_g(m, 1)} new'),
  (RegExp(r'^(\d+) онлайн$'), (m) => '${_g(m, 1)} online'),
  (RegExp(r'^(\d+) хичээл$'), (m) => '${_g(m, 1)} lessons'),
  (RegExp(r'^Идэвхтэй · (\d+)%$'), (m) => 'Active · ${_g(m, 1)}%'),
  (RegExp(r'^(\d+)/(\d+) хичээл · (\d+)%$'), (m) => '${_g(m, 1)}/${_g(m, 2)} lessons · ${_g(m, 3)}%'),
  (RegExp(r'^Алдаа: (.*)$', dotAll: true), (m) => 'Error: ${_g(m, 1)}'),
  (RegExp(r'^Топаки \((\d+)\)$'), (m) => 'Topics (${_g(m, 1)})'),
  (RegExp(r'^Сэргээх холбоосыг (.*) хаяг руу илгээлээ\.$'), (m) => 'Reset link sent to ${_g(m, 1)}.'),
  (RegExp(r'^Илгээхэд алдаа гарлаа: (.*)$', dotAll: true), (m) => 'Could not send: ${_g(m, 1)}'),
  (RegExp(r'^Даалгавар олдсонгүй\.\n(.*)$', dotAll: true), (m) => 'Assignment not found.\n${_g(m, 1)}'),
  (RegExp(r'^Хичээл олдсонгүй\.\n(.*)$', dotAll: true), (m) => 'Lesson not found.\n${_g(m, 1)}'),
  (RegExp(r'^Хугацаа: (.*)$'), (m) => 'Due: ${_g(m, 1)}'),
  (RegExp(r'^Дүн: (.*)$'), (m) => 'Grade: ${_g(m, 1)}'),
  (RegExp(r'^Илгээсэн даалгаврууд \((\d+)\)$'), (m) => 'Submitted assignments (${_g(m, 1)})'),
  (RegExp(r'^Нэвтэрч чадсангүй: (.*)$', dotAll: true), (m) => 'Could not sign in: ${_g(m, 1)}'),
  (RegExp(r'^Энэ бүртгэл "(.*)" эрхгүй байна\.$'), (m) => 'This account does not have the "${tr(_g(m, 1))}" role.'),
  (RegExp(r'^Алдаа гарлаа: (.*)$', dotAll: true), (m) => 'Something went wrong: ${_g(m, 1)}'),
  (RegExp(r'^Supabase-тэй холбогдож чадсангүй\.\n(.*)$', dotAll: true), (m) => 'Could not connect to Supabase.\n${_g(m, 1)}'),
];

const Map<String, String> _en = {
  'Ерөнхий': 'General',
  'Яаралтай': 'Urgent',
  'Үйл явдал': 'Event',
  'Хуваарь': 'Schedule',
  'Документ': 'Document',
  'Видео': 'Video',
  'Линк': 'Link',
  'Файлыг уншиж чадсангүй.': 'Could not read the file.',
  'Файл сонгоход алдаа гарлаа.': 'Error while picking the file.',
  'Зөвхөн админ болон фаси мэдээлэл нэмэх эрхтэй.': 'Only admins and facilitators can add content.',
  'Гарчиг болон тайлбарыг бүрэн оруулна уу.': 'Please fill in both the title and the description.',
  'Файл хавсарга, эсвэл тайлбарт http(s) линк бич.': 'Attach a file, or put an http(s) link in the description.',
  'Амжилттай нэмэгдлээ.': 'Added successfully.',
  'Шинэ оруулах': 'New post',
  'Төрөл сонгох': 'Choose type',
  'Мэдээлэл': 'News',
  'Материал': 'Material',
  'Гарчиг': 'Title',
  'Мэдээллийн гарчиг...': 'News title...',
  'Хичээлийн сэдэв / гарчиг...': 'Lesson topic / title...',
  'Тайлбар / Агуулга': 'Description / Content',
  'Дэлгэрэнгүй мэдээлэл бичнэ үү...': 'Write the details...',
  'Файл хавсаргах (заавал биш)': 'Attach a file (optional)',
  'Файл хасах': 'Remove file',
  'Нийтлэх': 'Publish',
  'Дөнгөж сая': 'Just now',
  '#Санал': '#Feedback',
  'Ачаалж чадсангүй. Доош татаж дахин оролдоно уу.': 'Could not load. Pull down to try again.',
  'Сэтгэлийн үгээ эхлээд бичээрэй.': 'Write your message first.',
  'Илгээж чадсангүй. Дахин оролдоно уу.': 'Could not send. Please try again.',
  'Feedback линк хадгалагдлаа.': 'Feedback link saved.',
  'Хадгалж чадсангүй.': 'Could not save.',
  'Feedback линк буруу байна.': 'The feedback link is invalid.',
  'Нээж чадсангүй.': 'Could not open.',
  'Feedback линк тохируулаагүй байна.': 'The feedback link is not set up.',
  'Хөтөлбөрийн талаарх санал, сэтгэгдлээ манай форм дээр үлдээгээрэй.': 'Leave your thoughts about the program on our form.',
  'Feedback өгөх': 'Give feedback',
  'Линк хадгалах': 'Save link',
  'Ачаалж байна...': 'Loading...',
  'Одоогоор бичлэг алга.': 'No entries yet.',
  'Нууцаар': 'Anonymous',
  '100% Нууц': '100% Anonymous',
  'Сэтгэлийн үгээ нэрээ нууцлан бичээрэй...': 'Write what is on your mind, anonymously...',
  'Нууцаар илгээх': 'Send anonymously',
  'Админ': 'Admin',
  'Фаси': 'Facilitator',
  'Сурагч': 'Student',
  'Хэрэглэгч': 'User',
  'Зурвас ачаалж чадсангүй.': 'Could not load messages.',
  'Өнөөдөр': 'Today',
  'Зурвас алга. Эхний зурвасаа бичээрэй!': 'No messages yet. Write the first one!',
  'Шууд чат': 'Direct chat',
  'Зурвас бичих...': 'Write a message...',
  'Хэрэглэгчдийг ачаалж чадсангүй. Доош татаж дахин оролдоно уу.': 'Could not load users. Pull down to try again.',
  'Онлайн': 'Online',
  'Офлайн': 'Offline',
  'Илгээж чадсангүй.': 'Could not send.',
  'Зурвас алга. Эхлээд бичээрэй!': 'No messages yet. Write something!',
  'Хэрэглэгч олдсонгүй.': 'No users found.',
  'Нэр эсвэл үүргээр хайх...': 'Search by name or role...',
  'Хичээл удахгүй нэмэгдэнэ': 'Lessons coming soon',
  'Мэдээлэл ачаалж чадсангүй. Доош татаж дахин оролдоно уу.': 'Could not load data. Pull down to try again.',
  'Шинэ мэдэгдэл байхгүй байна.': 'No new notifications.',
  'Топаки': 'Topics',
  'Идэвхийн үзүүлэлт': 'Activity',
  'Чат': 'Chat',
  'Ахиц': 'Progress',
  'Ирц': 'Attendance',
  'Ирц бүртгэл': 'Attendance',
  'Ойрын дедлайн': 'Upcoming deadlines',
  'Дууссан · 100%': 'Completed · 100%',
  'Шинэ · 0%': 'New · 0%',
  'Шинэ топак': 'New topic',
  'Нэр': 'Name',
  'Тайлбар (заавал биш)': 'Description (optional)',
  'Нүүр зураг сонгох': 'Choose cover image',
  'Болих': 'Cancel',
  'Үүсгэх': 'Create',
  'Устгах уу?': 'Delete?',
  'Устгах': 'Delete',
  'Устгаж чадсангүй.': 'Could not delete.',
  'Холбоос буруу байна.': 'The link is invalid.',
  'Нээх': 'Open',
  'Топак хайх...': 'Search topics...',
  'Материал хайх...': 'Search materials...',
  'Сурах': 'Learn',
  'Шинэ материал нэмэгдлээ.': 'New material added.',
  'Нэмэх': 'Add',
  'Одоогоор топак алга.': 'No topics yet.',
  'Илэрц олдсонгүй.': 'No results found.',
  'Одоогоор материал алга.': 'No materials yet.',
  'И-мэйл эсвэл ID болон нууц үгээ оруулна уу.': 'Enter your email or ID and your password.',
  'Нууц үг сэргээх': 'Reset password',
  'И-мэйл хаяг': 'Email address',
  'Илгээх': 'Send',
  'Илгээж чадсангүй. И-мэйлээ шалгаад дахин оролдоно уу.': 'Could not send. Check your email and try again.',
  'И-мэйл эсвэл ID': 'Email or ID',
  'И-мэйл эсвэл YDP ID': 'Email or YDP ID',
  'Нууц үг': 'Password',
  'Нууц үгээ мартсан уу?': 'Forgot your password?',
  'Нэвтрэх': 'Sign in',
  'Эсвэл': 'Or',
  'Google нэвтрэлтийг дараа холбоно.': 'Google sign-in will be connected later.',
  'Apple нэвтрэлтийг дараа холбоно.': 'Apple sign-in will be connected later.',
  'YDP Монгол · 18–25 насны оюутнуудад': 'YDP Mongolia · for students aged 18–25',
  'Бүгд': 'All',
  'Мэдээ хайх...': 'Search news...',
  'Мэдээлэл алга.': 'No news yet.',
  'Зураг 2MB-аас бага байх ёстой.': 'The image must be smaller than 2MB.',
  'Профайлын зураг шинэчлэгдлээ.': 'Profile picture updated.',
  'Зураг оруулахад алдаа гарлаа.': 'Error while uploading the image.',
  'Нэрээ оруулна уу.': 'Please enter your name.',
  'Утасны дугаар буруу байна.': 'The phone number is invalid.',
  'Мэдээлэл хадгалагдлаа.': 'Information saved.',
  'Хадгалахад алдаа гарлаа.': 'Could not save.',
  'Профайлын зураг': 'Profile picture',
  'Зураг нэмэх': 'Add photo',
  'Зураг солих': 'Change photo',
  'Шинэ нууц үгээ хоёр удаа зөв оруулна уу.': 'Enter the new password correctly twice.',
  'Нууц үг хамгийн багадаа 6 тэмдэгт байна.': 'The password must be at least 6 characters.',
  'Нууц үг хоорондоо таарахгүй байна.': 'The passwords do not match.',
  'Нууц үг амжилттай шинэчлэгдлээ.': 'Password updated.',
  'Нууц үг солиход алдаа гарлаа.': 'Could not change the password.',
  'Системээс гарах': 'Sign out',
  'Та системээс гарахдаа итгэлтэй байна уу?': 'Are you sure you want to sign out?',
  'Гарах': 'Sign out',
  'Профайл': 'Profile',
  '+ Зураг нэмэх': '+ Add photo',
  'Курсийн ахиц': 'Course progress',
  'Одоогоор курс алга.': 'No courses yet.',
  'Хувийн мэдээлэл': 'Personal info',
  'Овог нэр': 'Full name',
  'И-мэйл': 'Email',
  'Утас': 'Phone',
  'Хадгалж байна...': 'Saving...',
  'Хадгалах': 'Save',
  'Нууц үг солих': 'Change password',
  'Шинэ нууц үг': 'New password',
  'Нууц үг давтах': 'Repeat password',
  'Шинэчлэх': 'Update',
  'Хариулт эсвэл файл оруулна уу.': 'Enter an answer or attach a file.',
  'Даалгавар амжилттай илгээгдлээ!': 'Assignment submitted!',
  'Даалгавар': 'Assignment',
  'Хугацаа дууссан': 'Overdue',
  'Илгээсэн даалгавар': 'Submitted assignment',
  'Файл харах': 'View file',
  'Шалгагдаж байна...': 'Being reviewed...',
  'Багшийн тайлбар:': 'Teacher\'s comment:',
  'Даалгавар илгээх': 'Submit assignment',
  'Хариултаа бичнэ үү...': 'Write your answer...',
  'Илгээж байна...': 'Sending...',
  'Ирсэн': 'Present',
  'Ирээгүй': 'Absent',
  'Хоцорсон': 'Late',
  'Энэ хуудас зөвхөн фаси-д зориулагдсан.': 'This page is for facilitators only.',
  'Сурагч байхгүй.': 'No students.',
  'Шинэ хичээл': 'New lesson',
  'Дараалал': 'Order',
  'Агуулга (Markdown)': 'Content (Markdown)',
  'Файл хавсаргах': 'Attach a file',
  'Шинэ даалгавар': 'New assignment',
  'Даалгаврын нэр': 'Assignment name',
  'Хугацаа сонгох': 'Pick due date',
  'Дүн өгөх': 'Grade',
  'Дүн (0-100)': 'Grade (0-100)',
  'Тайлбар': 'Comment',
  'Явц': 'Progress',
  'Хичээлүүд': 'Lessons',
  'Хичээл нэмэгдээгүй байна.': 'No lessons added yet.',
  'Хичээл устгах уу?': 'Delete this lesson?',
  'Даалгавар байхгүй байна.': 'No assignments.',
  'Удахгүй дуусна': 'Due soon',
  'Шалгагдаж байна': 'Under review',
  'Даалгавар устгах уу?': 'Delete this assignment?',
  'Хичээл': 'Lesson',
  'Хавсралт файл': 'Attachment',
  'Татах': 'Download',
  '✓ Дууссан — Буцаах': '✓ Completed — Undo',
  'Дууссан гэж тэмдэглэх': 'Mark as completed',
  'ID олдсонгүй. И-мэйл эсвэл зөв ID оруулна уу.': 'ID not found. Enter an email or a valid ID.',
  'Ирээдүйгээ\nхамтдаа бүтээе': 'Let\'s build\nthe future together',
  'Залуучуудын хөгжил, сургалт, нөхөрлөлийн\nнэгдсэн орон зайд тавтай морил.': 'Welcome to a shared space for youth\ndevelopment, learning and friendship.',
  'Ур чадвараа\nөдөр бүр ахиул': 'Grow your skills\nevery day',
  'Богино хичээл, даалгавар болон хамтын\nхөтөлбөрүүдээр өөрийгөө сорь.': 'Challenge yourself with short lessons,\nassignments and group programs.',
  'Шинэ найзуудтай\nнэг баг бол': 'Join a team\nwith new friends',
  '18–25 насны залуучуудтай санал бодлоо\nхуваалцаж, хамтдаа урагшил.': 'Share ideas with young people aged 18–25\nand move forward together.',
  '18–25 нас': 'Ages 18–25',
  'Эхлэх': 'Get started',
  'Үргэлжлүүлэх': 'Continue',
  'Тийм': 'Yes',
  // Профайлын хэлний хэсэг
  'Хэл': 'Language',
  'Сайн уу! Өнөөдөр нэг хичээл хийцгээе 💪': 'Hi! Let\'s do one lesson today 💪',
  'Чи сайн явж байна, үргэлжлүүл! 🔥': 'You\'re doing great, keep going! 🔥',
  'Дедлайнаа бүү март ⏰': 'Don\'t forget your deadlines ⏰',
  'Нэг алхам бүр чухал ✨': 'Every step counts ✨',
  'Эхний хичээл': 'First lesson',
  '3 өдөр': '3 days',
  '7 өдөр': '7 days',
  '5 хичээл': '5 lessons',
  '100% дууссан': '100% done',
  'Миний мэдээлэл': 'My info',
  'Тохиргоо': 'Settings',
  'Курс': 'Courses',
};
