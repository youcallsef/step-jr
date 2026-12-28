// step jr — عداد خطوات بـ9 مستويات
// ملف Dart واحد. كل الشغل الأصلي (الحساس، الودجت، الإشعار، المشاركة) في Kotlin.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ======================= إعدادات المشروع =======================
const String kSupabaseUrl = 'https://scdbzdxwdkfbtrkpzjir.supabase.co';
const String kSupabaseKey = 'sb_publishable_hYiqr3zlxD3w-iAMamkrQg_KaBm0Z1s';
const String kGoogleServerClientId =
    '754587568122-e7s93eog5t3bv8tt75i2s0mlhedbtpjr.apps.googleusercontent.com';

/// تشغيل وضع العرض للتجربة/لقطات الشاشة فقط (بدون شبكة).
const bool kDemo = bool.fromEnvironment('STEPJR_DEMO');

// ======================= اللغة =======================
class L {
  static bool en = false;
  static String t(String ar, String enText) => L.en ? enText : ar;
}

String two(int n) => n.toString().padLeft(2, '0');

String nf(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

String dayKeyOf(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

String arDate(DateTime d) {
  const arMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];
  const enMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  if (L.en) return '${enMonths[d.month - 1]} ${d.day}, ${d.year}';
  return '${d.day} ${arMonths[d.month - 1]} ${d.year}';
}

// ======================= المستويات =======================
class JrLevel {
  final int steps;
  final String ar;
  final String en;
  final String unlockAr;
  final String unlockEn;
  const JrLevel(this.steps, this.ar, this.en, this.unlockAr, this.unlockEn);
}

const List<JrLevel> kLevels = <JrLevel>[
  JrLevel(1500, 'البداية', 'Start',
      'بطاقة إحصائيات اليوم: خطواتك ومسافتك', "Today's stats card: steps and distance"),
  JrLevel(3000, 'تسخين', 'Warm-up',
      'تعديل الهدف اليومي براحتك', 'Set your own daily goal'),
  JrLevel(6000, 'خطوة ثابتة', 'Steady',
      'سلسلة الأيام وتقويم الأسبوع', 'Day streak and week calendar'),
  JrLevel(10000, 'نفس طويل', 'Long breath',
      'ثيم «غروب ذهبي» جديد', 'New "Golden Sunset" theme'),
  JrLevel(12500, 'قبل القمة', 'Before the peak',
      'رسم بياني لآخر ٧ أيام', 'Last 7 days chart'),
  JrLevel(15000, 'القمة الأولى', 'First peak',
      'ثيم «قمة» بلمعة أفتح', '"Peak" theme with a brighter shine'),
  JrLevel(20000, 'مستوى النخبة', 'Elite',
      'شارة النخبة وإطار البروفايل', 'Elite badge and profile frame'),
  JrLevel(30000, 'أسطورة الخطوات VIP', 'Steps Legend VIP',
      'ثيم «أسطورة» وجدار الإنجازات', '"Legend" theme and achievements wall'),
  JrLevel(100000, 'مرعب سرعة', 'Speed Freak',
      'ثيم «سرعة» الكامل: أشكال متحركة وألوان جديدة',
      'Full "Speed" theme: animated shapes and new colors'),
];

int levelIndexFor(int steps) {
  int idx = 0;
  for (int i = 0; i < kLevels.length; i++) {
    if (steps >= kLevels[i].steps) idx = i;
  }
  return idx; // 0 = لم يصل 1500 بعد
}

int levelNumberFor(int steps) => steps >= kLevels.first.steps
    ? levelIndexFor(steps) + 1
    : 0;

// ======================= الألوان والثيم =======================
class JrPalette {
  final List<Color> gold;
  final List<Color> accent;
  final bool animatedShapes;
  final String nameAr;
  final String nameEn;
  const JrPalette(this.gold, this.accent, this.animatedShapes, this.nameAr, this.nameEn);
}

const JrPalette palClassic = JrPalette(
  [Color(0xFFFFFFFF), Color(0xFFBFE0FF), Color(0xFF4B87C9)],
  [Color(0xFF0F2438), Color(0xFF05101C)],
  false,
  'أزرق كلاسيك',
  'Classic Blue',
);

const JrPalette palSunset = JrPalette(
  [Color(0xFFEAF6FF), Color(0xFF7FC4FF), Color(0xFF2C79C7)],
  [Color(0xFF102A44), Color(0xFF05101C)],
  false,
  'أزرق سماوي',
  'Sky Blue',
);

const JrPalette palPeak = JrPalette(
  [Color(0xFFFFFFFF), Color(0xFFDCEEFF), Color(0xFF8FBBE8)],
  [Color(0xFF12263C), Color(0xFF05101C)],
  false,
  'أبيض جليدي',
  'Ice White',
);

const JrPalette palLegend = JrPalette(
  [Color(0xFFF2FAFF), Color(0xFF8FBBE8), Color(0xFF3C6E9E)],
  [Color(0xFF0D2B47), Color(0xFF05101C)],
  false,
  'أزرق ملكي',
  'Royal Blue',
);

const JrPalette palSpeed = JrPalette(
  [Color(0xFFFFFFFF), Color(0xFF7DF9FF), Color(0xFF4D8BFF)],
  [Color(0xFF08192B), Color(0xFF05101C)],
  true,
  'سرعة',
  'Speed',
);

JrPalette paletteForLevel(int unlockedLevel) {
  if (unlockedLevel >= 9) return palSpeed;
  if (unlockedLevel >= 8) return palLegend;
  if (unlockedLevel >= 6) return palPeak;
  if (unlockedLevel >= 4) return palSunset;
  return palClassic;
}

const Color kBg = Color(0xFF05101C);
const Color kCard = Color(0xFF0D2138);
const Color kLine = Color(0xFF1E3F5F);

// ======================= الجسر الأصلي (Kotlin) =======================
class Native {
  static const MethodChannel _ch = MethodChannel('stepjr/native');

  static Future<int> steps() async {
    try {
      final v = await _ch.invokeMethod<int>('steps');
      return v ?? -1;
    } catch (_) {
      return -1;
    }
  }

  static Future<bool> hasActivity() async {
    try {
      return await _ch.invokeMethod<bool>('hasActivityPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestActivity() async {
    try {
      return await _ch.invokeMethod<bool>('requestActivityPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasNotifications() async {
    try {
      return await _ch.invokeMethod<bool>('hasNotificationPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestNotifications() async {
    try {
      return await _ch.invokeMethod<bool>('requestNotificationPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveState(Map<String, dynamic> m) async {
    try {
      await _ch.invokeMethod('saveState', m);
    } catch (_) {}
  }

  static Future<void> updateWidget() async {
    try {
      await _ch.invokeMethod('updateWidget');
    } catch (_) {}
  }

  static Future<void> shareImage(Uint8List png, String text) async {
    try {
      await _ch.invokeMethod('shareImage', {
        'bytes': base64Encode(png),
        'text': text,
      });
    } catch (_) {}
  }

  static Future<void> scheduleEvening(int hour, int minute, bool on) async {
    try {
      await _ch.invokeMethod('scheduleEvening', {
        'hour': hour,
        'minute': minute,
        'on': on,
      });
    } catch (_) {}
  }
}

// ======================= مزودو الـAI =======================
class AiPreset {
  final String id;
  final String name;
  final String base;
  final String model;
  final bool gemini;
  const AiPreset(this.id, this.name, this.base, this.model, this.gemini);
}

const List<AiPreset> kAiPresets = <AiPreset>[
  AiPreset('openai', 'OpenAI', 'https://api.openai.com/v1/chat/completions', 'gpt-4o-mini', false),
  AiPreset('gemini', 'Google Gemini', 'https://generativelanguage.googleapis.com/v1beta/models', 'gemini-2.5-flash', true),
  AiPreset('groq', 'Groq', 'https://api.groq.com/openai/v1/chat/completions', 'llama-3.3-70b-versatile', false),
  AiPreset('openrouter', 'OpenRouter', 'https://openrouter.ai/api/v1/chat/completions', 'openai/gpt-4o-mini', false),
  AiPreset('deepseek', 'DeepSeek', 'https://api.deepseek.com/chat/completions', 'deepseek-chat', false),
  AiPreset('mistral', 'Mistral', 'https://api.mistral.ai/v1/chat/completions', 'mistral-small-latest', false),
  AiPreset('custom', 'مخصص (OpenAI-compatible)', '', '', false),
];

// ======================= تخزين آمن =======================
/// بيحفظ في SharedPreferences، ولو البلجن مش متاح أو وقع بيحفظ في الذاكرة.
/// عمره ما بيرمي exception، عشان أي فشل في الحفظ ما يوقفش الواجهة.
class Store {
  SharedPreferences? _sp;
  final Map<String, Object?> _mem = <String, Object?>{};

  Future<void> open() async {
    try {
      _sp = await SharedPreferences.getInstance();
    } catch (_) {
      _sp = null;
    }
  }

  T? _get<T>(String key) {
    final m = _mem[key];
    if (m is T) return m;
    try {
      final v = _sp?.get(key);
      if (v is T) return v;
    } catch (_) {}
    return null;
  }

  bool? getBool(String k) => _get<bool>(k);
  int? getInt(String k) => _get<int>(k);
  double? getDouble(String k) => _get<double>(k);
  String? getString(String k) => _get<String>(k);

  void setBool(String k, bool v) {
    _mem[k] = v;
    try {
      _sp?.setBool(k, v);
    } catch (_) {}
  }

  void setInt(String k, int v) {
    _mem[k] = v;
    try {
      _sp?.setInt(k, v);
    } catch (_) {}
  }

  void setDouble(String k, double v) {
    _mem[k] = v;
    try {
      _sp?.setDouble(k, v);
    } catch (_) {}
  }

  void setString(String k, String v) {
    _mem[k] = v;
    try {
      _sp?.setString(k, v);
    } catch (_) {}
  }
}

String friendlyError(Object e) {
  final s = e.toString();
  if (s.contains('Invalid login credentials')) {
    return L.t('الإيميل أو الباسورد غلط.', 'Wrong email or password.');
  }
  if (s.contains('already registered') || s.contains('already been registered')) {
    return L.t('الإيميل ده متسجل قبل كده، سجل دخول.', 'This email is already registered. Sign in.');
  }
  if (s.contains('Password should be') || (s.contains('password') && s.contains('6'))) {
    return L.t('الباسورد لازم ٦ حروف على الأقل.', 'Password must be at least 6 characters.');
  }
  if (s.contains('SocketException') ||
      s.contains('Failed host lookup') ||
      s.contains('ClientException') ||
      s.contains('TimeoutException') ||
      s.contains('connection')) {
    return L.t('مفيش نت. وصّل النت وجرب تاني.', 'No internet. Connect and try again.');
  }
  if (s.contains('offline')) {
    return L.t('مش قادرين نوصل بالسيرفر. اتأكد من النت، أو كمّل من غير حساب.',
        "We can't reach the server. Check your internet, or continue without an account.");
  }
  if (s.contains('canceled')) {
    return L.t('اتلغى التسجيل.', 'Sign-in cancelled.');
  }
  return L.t('حصلت مشكلة، جرب تاني.', 'Something went wrong. Try again.');
}

void showMsg(BuildContext context, String text) {
  try {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      duration: const Duration(seconds: 3),
    ));
  } catch (_) {}
}

// ======================= حالة التطبيق =======================
enum SyncState { idle, syncing, ok, offline }

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState i = AppState._();

  final Store store = Store();
  bool localMode = false;
  bool ready = false;
  bool welcomeDone = false;

  // بيانات الحساب
  String firstName = '';
  String lastName = '';
  double bestDistanceM = 0;
  int totalSteps = 0;
  int unlockedLevel = 0;
  int dailyGoal = 8000;
  bool notifyOn = true;
  int notifyHour = 20;
  bool profileDone = false;

  // العدّ
  int todaySteps = 0;
  int cumulative = -1;
  String dayKey = '';
  Map<String, int> history = <String, int>{};

  // الحساب/المزامنة
  bool signedIn = false;
  String userEmail = '';
  String userId = '';
  SyncState sync = SyncState.idle;
  String? lastSync;

  // مفاتيح الـAI
  Map<String, String> keys = <String, String>{};
  String keyProvider = '';
  String keyModel = '';
  String keyBase = '';

  bool sensorOk = true;
  bool needSetup = false;

  int _pendingCelebration = 0;

  int get levelNumber => unlockedLevel;
  JrPalette get palette => paletteForLevel(unlockedLevel);
  String get fullName => ('$firstName $lastName').trim();
  double get todayDistanceKm => (todaySteps * 0.762) / 1000.0;
  int get nextLevelSteps {
    for (final l in kLevels) {
      if (todaySteps < l.steps) return l.steps;
    }
    return kLevels.last.steps;
  }

  int get streak {
    int s = 0;
    DateTime d = DateTime.now();
    for (int i = 0; i < 400; i++) {
      final k = dayKeyOf(d);
      final v = (k == dayKey) ? todaySteps : (history[k] ?? 0);
      if (v >= 500) {
        s++;
        d = d.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return s;
  }

  // ---------------- التهيئة ----------------
  Future<void> init() async {
    try {
      await store.open();
      _readPrefs();
    } catch (_) {}
    if (kDemo) {
      _seedDemo();
      ready = true;
      notifyListeners();
      return;
    }
    ready = true;
    notifyListeners();
    try {
      await _restoreSession();
    } catch (_) {}
    Timer.periodic(const Duration(seconds: 45), (_) {
      refreshSteps();
      if (signedIn) syncNow(silent: true);
    });
    refreshSteps();
  }

  void _readPrefs() {
    L.en = store.getBool('lang_en') ?? false;
    welcomeDone = store.getBool('welcome') ?? false;
    firstName = store.getString('first') ?? '';
    lastName = store.getString('last') ?? '';
    bestDistanceM = store.getDouble('best_m') ?? 0;
    totalSteps = store.getInt('total') ?? 0;
    unlockedLevel = store.getInt('level') ?? 0;
    dailyGoal = store.getInt('goal') ?? 8000;
    notifyOn = store.getBool('notify') ?? true;
    notifyHour = store.getInt('notify_hour') ?? 20;
    profileDone = store.getBool('profile_done') ?? false;
    todaySteps = store.getInt('today') ?? 0;
    cumulative = store.getInt('cumulative') ?? -1;
    dayKey = store.getString('day') ?? dayKeyOf(DateTime.now());
    lastSync = store.getString('last_sync');
    keyProvider = store.getString('key_provider') ?? '';
    keyModel = store.getString('key_model') ?? '';
    keyBase = store.getString('key_base') ?? '';
    final h = store.getString('history');
    if (h != null) {
      try {
        final m = jsonDecode(h) as Map<String, dynamic>;
        history = m.map((k, v) => MapEntry(k, (v as num).toInt()));
      } catch (_) {}
    }
    final ks = store.getString('keys');
    if (ks != null) {
      try {
        final m = jsonDecode(ks) as Map<String, dynamic>;
        keys = m.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }
  }

  void _seedDemo() {
    firstName = 'يوسف';
    lastName = 'سامح';
    userEmail = 'youssef@example.com';
    userId = 'demo-user';
    signedIn = true;
    profileDone = true;
    welcomeDone = true;
    bestDistanceM = 12480;
    totalSteps = 486320;
    unlockedLevel = 6;
    dailyGoal = 10000;
    todaySteps = 8450;
    dayKey = dayKeyOf(DateTime.now());
    final now = DateTime.now();
    for (int i = 1; i <= 7; i++) {
      history[dayKeyOf(now.subtract(Duration(days: i)))] =
          [9800, 11250, 6400, 15200, 7300, 10100, 12500][i - 1];
    }
    sync = SyncState.ok;
    lastSync = L.t('من دقيقة', 'a minute ago');
  }

  Future<void> afterSupabaseReady() async {
    await _restoreSession();
    notifyListeners();
  }

  Future<void> _restoreSession() async {
    try {
      final s = Supabase.instance.client.auth.currentSession;
      if (s != null) {
        signedIn = true;
        userId = s.user.id;
        userEmail = s.user.email ?? '';
        notifyListeners();
        await pullProfile();
      }
    } catch (_) {}
  }

  // ---------------- العدّ ----------------
  Future<void> refreshSteps() async {
    if (kDemo) return;
    try {
      var c = await Native.steps();
      if (c < 0) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        c = await Native.steps();
      }
      if (c < 0) {
        sensorOk = false;
        notifyListeners();
        return;
      }
      sensorOk = true;
      final today = dayKeyOf(DateTime.now());
      if (dayKey != today) {
        history[dayKey] = todaySteps;
        dayKey = today;
        todaySteps = 0;
        cumulative = c;
      } else if (cumulative < 0 || c < cumulative) {
        cumulative = c;
      } else {
        final d = c - cumulative;
        if (d > 0) {
          todaySteps += d;
          totalSteps += d;
          cumulative = c;
        }
      }
      history[dayKey] = todaySteps;
      final dist = todayDistanceKm * 1000;
      if (dist > bestDistanceM) bestDistanceM = dist;
      _checkLevel();
      saveLocal();
      pushWidget();
    } catch (_) {
      sensorOk = false;
    }
    notifyListeners();
  }

  void _checkLevel() {
    final n = levelNumberFor(todaySteps);
    if (n > unlockedLevel) {
      _pendingCelebration = n;
      unlockedLevel = n;
    }
  }

  int takeCelebration() {
    final v = _pendingCelebration;
    _pendingCelebration = 0;
    return v;
  }

  void pushWidget() {
    try {
      Native.saveState({
        'today': todaySteps,
        'goal': dailyGoal,
        'level': unlockedLevel,
        'name': firstName,
        'cumulative': cumulative,
        'day': dayKey,
        'notify': notifyOn,
        'hour': notifyHour,
      });
      Native.updateWidget();
    } catch (_) {}
  }

  /// الحفظ عمره ما بيرمي exception، ومش بيتوقف عليه أي تنقل في الواجهة.
  void saveLocal() {
    try {
      store.setBool('lang_en', L.en);
      store.setBool('welcome', welcomeDone);
      store.setString('first', firstName);
      store.setString('last', lastName);
      store.setDouble('best_m', bestDistanceM);
      store.setInt('total', totalSteps);
      store.setInt('level', unlockedLevel);
      store.setInt('goal', dailyGoal);
      store.setBool('notify', notifyOn);
      store.setInt('notify_hour', notifyHour);
      store.setBool('profile_done', profileDone);
      store.setInt('today', todaySteps);
      store.setInt('cumulative', cumulative);
      store.setString('day', dayKey);
      store.setString('history', jsonEncode(history));
      store.setString('keys', jsonEncode(keys));
      store.setString('key_provider', keyProvider);
      store.setString('key_model', keyModel);
      store.setString('key_base', keyBase);
      final ls = lastSync;
      if (ls != null) store.setString('last_sync', ls);
    } catch (_) {}
  }

  // ---------------- الحساب ----------------
  Future<void> signInEmail(String email, String password) async {
    await ensureSupabase();
    final res = await Supabase.instance.client.auth
        .signInWithPassword(email: email.trim(), password: password);
    await _afterAuth(res.user);
  }

  Future<void> signUpEmail(String email, String password) async {
    await ensureSupabase();
    final res = await Supabase.instance.client.auth
        .signUp(email: email.trim(), password: password);
    await _afterAuth(res.user);
  }

  Future<void> signInGoogle() async {
    await ensureSupabase();
    final gsi = GoogleSignIn.instance;
    await gsi.initialize(serverClientId: kGoogleServerClientId);
    final account = await gsi.authenticate(scopeHint: const ['email', 'profile']);
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw Exception(L.t('جوجل مارجّعش توكن. جرب تاني.', 'Google returned no token. Try again.'));
    }
    String? accessToken;
    try {
      final az = await account.authorizationClient
          .authorizationForScopes(const ['email', 'profile']);
      accessToken = az?.accessToken;
    } catch (_) {}
    final res = await Supabase.instance.client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    await _afterAuth(res.user);
  }

  Future<void> _afterAuth(User? user) async {
    if (user == null) {
      throw Exception(L.t('مش عارفين نسجل دخول. جرب تاني.', 'Could not sign in. Try again.'));
    }
    signedIn = true;
    localMode = false;
    userId = user.id;
    userEmail = user.email ?? '';
    notifyListeners();
    try {
      await pullProfile();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> pullProfile() async {
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (row == null) {
        needSetup = true;
        profileDone = false;
      } else {
        needSetup = false;
        profileDone = true;
        final rf = (row['first_name'] ?? '') as String;
        final rl = (row['last_name'] ?? '') as String;
        final rb = ((row['best_distance'] ?? 0) as num).toDouble();
        final rt = ((row['total_steps'] ?? 0) as num).toInt();
        final rv = ((row['level'] ?? 0) as num).toInt();
        if (rf.isNotEmpty) firstName = rf;
        if (rl.isNotEmpty) lastName = rl;
        if (rb > bestDistanceM) bestDistanceM = rb;
        if (rt > totalSteps) totalSteps = rt;
        if (rv > unlockedLevel) unlockedLevel = rv;
        saveLocal();
      }
      sync = SyncState.ok;
      lastSync = L.t('دلوقتي', 'just now');
    } catch (_) {
      sync = SyncState.offline;
      if (firstName.isEmpty) {
        needSetup = true;
        profileDone = false;
      }
    }
    notifyListeners();
  }

  Future<void> syncNow({bool silent = false}) async {
    if (!signedIn || kDemo) return;
    if (!silent) {
      sync = SyncState.syncing;
      notifyListeners();
    }
    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': userId,
        'first_name': firstName,
        'last_name': lastName,
        'best_distance': bestDistanceM,
        'total_steps': totalSteps,
        'level': unlockedLevel,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      sync = SyncState.ok;
      lastSync = L.t('دلوقتي', 'just now');
      saveLocal();
    } catch (_) {
      sync = SyncState.offline;
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    signedIn = false;
    localMode = false;
    userId = '';
    userEmail = '';
    notifyListeners();
  }

  // ---------------- إعدادات ----------------
  void setLanguage(bool isEn) {
    L.en = isEn;
    notifyListeners();
    saveLocal();
  }

  void setGoal(int g) {
    dailyGoal = g.clamp(1000, 60000);
    notifyListeners();
    saveLocal();
    pushWidget();
  }

  void setNotify(bool on, {int? hour}) {
    notifyOn = on;
    if (hour != null) notifyHour = hour;
    notifyListeners();
    saveLocal();
    try {
      Native.scheduleEvening(notifyHour, 0, notifyOn);
    } catch (_) {}
  }

  void saveProfile(String f, String l, double bestKm) {
    firstName = f.trim();
    lastName = l.trim();
    if (bestKm > 0) bestDistanceM = bestKm * 1000;
    profileDone = true;
    needSetup = false;
    notifyListeners();
    saveLocal();
    pushWidget();
    syncNow();
  }

  void saveKey(String providerId, String key, String model, String base) {
    keys[providerId] = key.trim();
    keyProvider = providerId;
    keyModel = model.trim();
    keyBase = base.trim();
    notifyListeners();
    saveLocal();
  }

  void removeKey(String providerId) {
    keys.remove(providerId);
    if (keyProvider == providerId) {
      keyProvider = keys.isNotEmpty ? keys.keys.first : '';
    }
    notifyListeners();
    saveLocal();
  }

  String get systemPrompt {
    final lv = unlockedLevel >= 1 ? kLevels[unlockedLevel - 1] : null;
    return 'أنت مساعد تطبيق step jr لمتابعة المشي. المستخدم اسمه ${fullName.isEmpty ? "صاحب التطبيق" : fullName}. '
        'بياناته الآن: خطوات اليوم ${nf(todaySteps)} من هدف ${nf(dailyGoal)}، '
        'المستوى ${unlockedLevel >= 1 ? "$unlockedLevel (${lv!.ar})" : "لسه مفتوحش"}، '
        'إجمالي الخطوات ${nf(totalSteps)}، أفضل مسافة ${(bestDistanceM / 1000).toStringAsFixed(2)} كم، '
        'سلسلة الأيام ${streak}. '
        'رد بالعامية المصرية، قصير ومفيد، ومن غير مقدمات. لو سأل عن نشاطه جاوب من الأرقام دي.';
  }

  void notifyAll() => notifyListeners();
}

// ======================= خدمة الـAI =======================
class AiService {
  static Future<String> ask(List<Map<String, String>> msgs, AppState app) async {
    final body = <Map<String, String>>[
      {'role': 'system', 'content': app.systemPrompt},
      ...msgs,
    ];
    final kp = app.keyProvider;
    final key = app.keys[kp] ?? '';
    if (kp.isNotEmpty && key.isNotEmpty) {
      try {
        final r = await _keyed(app, kp, key, body);
        if (r.trim().isNotEmpty) return r.trim();
      } catch (_) {}
    }
    try {
      final r = await _pollinationsPost(body);
      if (r.trim().isNotEmpty) return r.trim();
    } catch (_) {}
    try {
      final r = await _pollinationsGet(body);
      if (r.trim().isNotEmpty) return r.trim();
    } catch (_) {}
    return _local(app, msgs.isEmpty ? '' : (msgs.last['content'] ?? ''));
  }

  static Future<String> _pollinationsPost(List<Map<String, String>> body) async {
    final res = await http
        .post(
          Uri.parse('https://text.pollinations.ai/openai'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'model': 'openai', 'messages': body}),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = j['choices'] as List?;
    if (choices == null || choices.isEmpty) throw Exception('empty');
    final m = (choices.first as Map)['message'] as Map?;
    return (m?['content'] ?? '').toString();
  }

  static Future<String> _pollinationsGet(List<Map<String, String>> body) async {
    final sb = StringBuffer();
    for (final m in body) {
      sb.writeln('${m['role']}: ${m['content']}');
    }
    sb.writeln('assistant:');
    final url = 'https://text.pollinations.ai/${Uri.encodeComponent(sb.toString())}';
    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
    return res.body;
  }

  static Future<String> _keyed(
      AppState app, String providerId, String key, List<Map<String, String>> body) async {
    final preset = kAiPresets.firstWhere(
      (p) => p.id == providerId,
      orElse: () => kAiPresets.firstWhere((p) => p.id == 'custom'),
    );
    final model = app.keyModel.isNotEmpty ? app.keyModel : preset.model;
    final base = app.keyBase.isNotEmpty ? app.keyBase : preset.base;
    final isGemini = preset.gemini && providerId == 'gemini' && app.keyBase.isEmpty;
    if (isGemini) {
      final url = '$base/$model:generateContent?key=$key';
      final contents = <Map<String, dynamic>>[];
      String? sys;
      for (final m in body) {
        if (m['role'] == 'system') {
          sys = m['content'];
        } else {
          contents.add({
            'role': m['role'] == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': m['content']}
            ],
          });
        }
      }
      final payload = <String, dynamic>{'contents': contents};
      if (sys != null) {
        payload['systemInstruction'] = {
          'parts': [
            {'text': sys}
          ]
        };
      }
      final res = await http
          .post(Uri.parse(url),
              headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final cands = j['candidates'] as List?;
      if (cands == null || cands.isEmpty) throw Exception('empty');
      final parts = ((cands.first as Map)['content'] as Map?)?['parts'] as List?;
      return ((parts?.first as Map?)?['text'] ?? '').toString();
    }
    final res = await http
        .post(
          Uri.parse(base),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $key',
          },
          body: jsonEncode({'model': model, 'messages': body}),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = j['choices'] as List?;
    if (choices == null || choices.isEmpty) throw Exception('empty');
    final m = (choices.first as Map)['message'] as Map?;
    return (m?['content'] ?? '').toString();
  }

  /// يجرب المفتاح قبل ما يتحفظ. بيرجع رسالة جاهزة للعرض.
  static Future<String?> testKey(String providerId, String key, String model, String base) async {
    final app = AppState.i;
    final oldP = app.keyProvider, oldK = app.keys[providerId], oldM = app.keyModel, oldB = app.keyBase;
    app.keyProvider = providerId;
    app.keys[providerId] = key;
    app.keyModel = model;
    app.keyBase = base;
    try {
      final r = await _keyed(app, providerId, key, [
        {'role': 'user', 'content': 'قول: تمام'}
      ]).timeout(const Duration(seconds: 35));
      return r.trim().isEmpty ? L.t('المفتاح رد فاضي. اتأكد من الموديل.', 'The key returned nothing. Check the model.') : null;
    } catch (e) {
      return L.t('المفتاح مش شغال. اتأكد منه.', 'The key does not work. Check it.');
    } finally {
      app.keyProvider = oldP;
      if (oldK == null) {
        app.keys.remove(providerId);
      } else {
        app.keys[providerId] = oldK;
      }
      app.keyModel = oldM;
      app.keyBase = oldB;
    }
  }

  static String _local(AppState app, String q) {
    final s = q.toLowerCase();
    bool has(List<String> w) => w.any((x) => s.contains(x));
    final n = nf(app.todaySteps);
    final g = nf(app.dailyGoal);
    if (has(['خطو', 'step', 'مشي', 'مشيت'])) {
      final left = (app.dailyGoal - app.todaySteps);
      final lvl = app.unlockedLevel >= 1 ? kLevels[app.unlockedLevel - 1] : null;
      return L.t(
        'مشيت النهاردة $n خطوة من هدف $g، ومسافتك ${app.todayDistanceKm.toStringAsFixed(2)} كم. '
            '${left > 0 ? "باقي ${nf(left)} خطوة على الهدف." : "وصلت الهدف، عاش! 🏅"} '
            '${lvl != null ? "مستواك: ${lvl.ar}." : ""}',
        'You walked $n steps today out of a $g goal, ${app.todayDistanceKm.toStringAsFixed(2)} km. '
            '${left > 0 ? "${nf(left)} steps left to the goal." : "Goal reached! 🏅"} '
            '${lvl != null ? "Your level: ${lvl.en}." : ""}',
      );
    }
    if (has(['مستوى', 'level', 'مرحل'])) {
      if (app.unlockedLevel == 0) {
        return L.t('لسه محتاج ١٥٠٠ خطوة تفتح أول مستوى (البداية).', 'Walk 1,500 steps to unlock the first level (Start).');
      }
      final lvl = kLevels[app.unlockedLevel - 1];
      return L.t('مستواك الحالي ${app.unlockedLevel} — ${lvl.ar}. اللي فتحه: ${lvl.unlockAr}.',
          'Your level is ${app.unlockedLevel} — ${lvl.en}. Unlocked: ${lvl.unlockEn}.');
    }
    if (has(['هدف', 'goal'])) {
      return L.t('هدفك اليومي $g خطوة. باقي ${nf(math.max(0, app.dailyGoal - app.todaySteps))} خطوة.',
          'Your daily goal is $g steps. ${nf(math.max(0, app.dailyGoal - app.todaySteps))} to go.');
    }
    if (has(['مساف', 'distance', 'كم'])) {
      return L.t(
          'مسافتك النهاردة ${app.todayDistanceKm.toStringAsFixed(2)} كم، وأحسن مسافة ليك ${(app.bestDistanceM / 1000).toStringAsFixed(2)} كم.',
          'Today: ${app.todayDistanceKm.toStringAsFixed(2)} km. Best: ${(app.bestDistanceM / 1000).toStringAsFixed(2)} km.');
    }
    if (has(['سلسل', 'streak', 'أيام', 'ايام'])) {
      return L.t('سلسلة الأيام بتاعتك ${app.streak} يوم.', 'Your streak is ${app.streak} days.');
    }
    return L.t(
      'النت مش راضي يوصل دلوقتي. اسألني عن خطواتك أو مستواك أو هدفك وأنا أجاوبك من بياناتك على طول.',
      "I can't reach the network right now. Ask me about your steps, level or goal and I'll answer from your own data.",
    );
  }
}

// ======================= عناصر الواجهة =======================
class JrBg extends StatelessWidget {
  final Widget child;
  final bool glow;
  const JrBg({super.key, required this.child, this.glow = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2440), Color(0xFF05101C), Color(0xFF0B2A47)],
        ),
      ),
      child: Stack(
        children: [
          if (glow)
            Positioned(
              top: -180,
              left: -60,
              right: -60,
              child: IgnorePointer(
                child: Container(
                  height: 380,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF8EC5FF).withValues(alpha: 0.16),
                        const Color(0xFF8EC5FF).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class GoldText extends StatelessWidget {
  final String text;
  final double size;
  final FontWeight weight;
  final TextAlign align;
  final List<Color>? colors;
  const GoldText(this.text,
      {super.key, this.size = 20, this.weight = FontWeight.w800, this.align = TextAlign.center, this.colors});

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors ?? p.gold,
      ).createShader(r),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(fontSize: size, fontWeight: weight, height: 1.2, color: Colors.white),
      ),
    );
  }
}

class JrCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final Gradient? gradient;
  final Color? border;
  const JrCard({super.key, required this.child, this.pad = const EdgeInsets.all(16), this.gradient, this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: pad,
      decoration: BoxDecoration(
        gradient: gradient ??
            const LinearGradient(colors: [Color(0xFF102A44), Color(0xFF0A1B2D)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border ?? const Color(0x449FD4FF), width: 1),
      ),
      child: child,
    );
  }
}

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outline;
  final IconData? icon;
  final double height;
  const GoldButton(this.label, {super.key, this.onTap, this.outline = false, this.icon, this.height = 54});

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    final radius = BorderRadius.circular(height / 2);
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: outline ? p.gold[1] : const Color(0xFF06182B)),
          const SizedBox(width: 8),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: outline ? p.gold[1] : const Color(0xFF06182B),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null
          ? null
          : () {
              try {
                onTap!();
              } catch (_) {}
            },
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: outline ? null : LinearGradient(colors: p.gold),
          borderRadius: radius,
          border: outline ? Border.all(color: p.gold[1].withValues(alpha: 0.6), width: 1.2) : null,
          boxShadow: outline
              ? null
              : [
                  BoxShadow(
                    color: p.gold[1].withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  )
                ],
        ),
        child: content,
      ),
    );
  }
}

class JrField extends StatelessWidget {
  final TextEditingController c;
  final String hint;
  final bool obscure;
  final TextInputType? type;
  final int lines;
  const JrField(this.c, this.hint,
      {super.key, this.obscure = false, this.type, this.lines = 1});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: c,
      obscureText: obscure,
      keyboardType: type,
      maxLines: lines,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 14),
        filled: true,
        fillColor: const Color(0xFF0F2438),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0x449FD4FF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF8EC5FF), width: 1.4),
        ),
      ),
    );
  }
}

class JrAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool back;
  final List<Widget>? actions;
  const JrAppBar(this.title, {super.key, this.back = true, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: back
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF8EC5FF)),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: GoldText(title, size: 18),
      actions: actions,
    );
  }
}

// ======================= نقطة البداية =======================
bool supabaseReady = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // التطبيق بيفتح على طول؛ السيرفر بيكمل تحميل في الخلفية فمفيش شاشة معلقة.
  try {
    await AppState.i.init();
  } catch (_) {}
  runApp(const StepJrApp());
  if (!kDemo) unawaited(_initSupabase());
}

Future<void> _initSupabase() async {
  try {
    await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseKey)
        .timeout(const Duration(seconds: 20));
    supabaseReady = true;
  } catch (_) {
    supabaseReady = false;
  }
  try {
    await AppState.i.afterSupabaseReady();
  } catch (_) {}
}

/// أي عملية على السيرفر بتستنى لحد ٢٠ ثانية إن السيرفر لسه بيحمل.
Future<void> ensureSupabase() async {
  if (kDemo) return;
  if (supabaseReady) return;
  final sw = Stopwatch()..start();
  while (!supabaseReady && sw.elapsed < const Duration(seconds: 20)) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  if (!supabaseReady) throw Exception('offline');
}

class StepJrApp extends StatefulWidget {
  const StepJrApp({super.key});
  @override
  State<StepJrApp> createState() => _StepJrAppState();
}

class _StepJrAppState extends State<StepJrApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppState.i.refreshSteps();
      if (AppState.i.signedIn) AppState.i.syncNow(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.i,
      builder: (context, _) {
        return MaterialApp(
          title: 'step jr',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: kBg,
            fontFamily: null,
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF8EC5FF),
              secondary: Color(0xFF2D6CA8),
              surface: kCard,
            ),
            snackBarTheme: const SnackBarThemeData(
              backgroundColor: Color(0xFF122B44),
              contentTextStyle: TextStyle(color: Colors.white),
              behavior: SnackBarBehavior.floating,
            ),
          ),
          builder: (context, child) => Directionality(
            textDirection: L.en ? TextDirection.ltr : TextDirection.rtl,
            child: Material(
              color: Colors.transparent,
              child: DefaultTextStyle(
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  decoration: TextDecoration.none,
                  decorationColor: Colors.transparent,
                ),
                child: Scaffold(
                  backgroundColor: kBg,
                  resizeToAvoidBottomInset: true,
                  body: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          home: const RootGate(),
        );
      },
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    // لازم AnimatedBuilder هنا: الشاشة الجذرية بتتبني بـ const، فلو استنينا
    // إعادة بناء MaterialApp بس، التغيير مش هيوصل للشجرة والشاشة هتفضل واقفة.
    return AnimatedBuilder(
      animation: AppState.i,
      builder: (context, _) {
        final a = AppState.i;
        if (!a.ready) {
          return const JrBg(
            child: Center(child: GoldText('step jr', size: 26)),
          );
        }
        if (!a.welcomeDone) return WelcomePage();
        if (!a.signedIn && !a.localMode) return AuthPage();
        if (!a.profileDone) return SetupPage();
        return HomePage();
      },
    );
  }
}

// ======================= الترحيب =======================
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    return JrBg(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: p.gold),
                  boxShadow: [
                    BoxShadow(color: p.gold[1].withValues(alpha: 0.35), blurRadius: 40, spreadRadius: 4),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF04101C)),
                    child: const Center(child: GoldText('JR', size: 42, weight: FontWeight.w900)),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              const GoldText('step jr', size: 40, weight: FontWeight.w900),
              const SizedBox(height: 10),
              Text(
                L.t('كل خطوة بتفرق', 'Every step counts'),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 15),
              ),
              const SizedBox(height: 40),
              const Spacer(flex: 3),
              GoldButton(
                L.t('ابدأ', 'Start'),
                onTap: () {
                  AppState.i.welcomeDone = true;
                  AppState.i.notifyAll();
                  AppState.i.saveLocal();
                },
              ),
              const SizedBox(height: 18),
              Text(
                L.t('بتسجل حسابك عشان بياناتك تفضل معاك لو غيرت الموبايل.',
                    'You sign in so your data stays with you if you change phones.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.38), fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= تسجيل الدخول =======================
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await f();
    } catch (e) {
      setState(() {
        _err = _friendly(e);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendly(Object e) => friendlyError(e);

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    return JrBg(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: p.gold),
                  ),
                  child: Center(
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF04101C)),
                      child: const Center(child: GoldText('JR', size: 24)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              GoldText(L.t('سجل حسابك', 'Create your account'), size: 24),
              const SizedBox(height: 8),
              Text(
                L.t('بياناتك بتتحفظ في حسابك، فلو غيرت الموبايل ترجع تلاقيها.',
                    'Your data is saved to your account, so it is there if you change phones.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 26),
              GestureDetector(
                onTap: _busy
                    ? null
                    : () => _run(() async {
                          await AppState.i.signInGoogle();
                        }),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F7F7),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                        child: const Center(
                          child: Text('G',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        L.t('التسجيل بجوجل', 'Continue with Google'),
                        style: const TextStyle(
                            color: Color(0xFF1F1F1F), fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(child: Divider(color: Color(0x449FD4FF))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(L.t('أو', 'or'),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12)),
                  ),
                  const Expanded(child: Divider(color: Color(0x449FD4FF))),
                ],
              ),
              const SizedBox(height: 20),
              JrField(_email, L.t('الإيميل', 'Email'), type: TextInputType.emailAddress),
              const SizedBox(height: 12),
              JrField(_pass, L.t('الباسورد', 'Password'), obscure: true),
              if (_err != null) ...[
                const SizedBox(height: 12),
                Text(_err!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 13)),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          AppState.i.localMode = true;
                          AppState.i.notifyAll();
                        },
                  child: Text(
                    L.t('كمّل من غير حساب دلوقتي (بياناتك على الموبايل بس)',
                        'Continue without an account for now (data stays on this phone)'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF8EC5FF), fontSize: 12.5),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              GoldButton(
                _busy
                    ? L.t('لحظة...', 'One moment...')
                    : (_signup ? L.t('إنشاء حساب', 'Create account') : L.t('تسجيل الدخول', 'Sign in')),
                onTap: _busy
                    ? null
                    : () => _run(() async {
                          if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
                            throw Exception('empty');
                          }
                          if (_signup) {
                            await AppState.i.signUpEmail(_email.text, _pass.text);
                          } else {
                            await AppState.i.signInEmail(_email.text, _pass.text);
                          }
                        }),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _busy ? null : () => setState(() => _signup = !_signup),
                child: Text(
                  _signup
                      ? L.t('عندك حساب؟ سجل دخول', 'Have an account? Sign in')
                      : L.t('معندكش حساب؟ اعمل واحد', "No account? Create one"),
                  style: const TextStyle(color: Color(0xFF8EC5FF), fontSize: 13.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= بيانات البروفايل =======================
class SetupPage extends StatefulWidget {
  const SetupPage({super.key});
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _first = TextEditingController(text: AppState.i.firstName);
  final _last = TextEditingController(text: AppState.i.lastName);
  final _best = TextEditingController(
      text: AppState.i.bestDistanceM > 0 ? (AppState.i.bestDistanceM / 1000).toStringAsFixed(1) : '');
  bool _busy = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _best.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JrBg(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              GoldText(L.t('بياناتك', 'Your details'), size: 24),
              const SizedBox(height: 8),
              Text(
                L.t('اكتبهم مرة واحدة، وهيفضلوا معاك على حسابك.',
                    'Fill these in once. They stay with your account.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
              ),
              const SizedBox(height: 26),
              JrField(_first, L.t('الاسم', 'First name')),
              const SizedBox(height: 12),
              JrField(_last, L.t('اسم العيلة', 'Family name')),
              const SizedBox(height: 12),
              JrField(_best, L.t('أحسن مسافة مشيها (كم)', 'Best distance walked (km)'),
                  type: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 24),
              GoldButton(
                _busy ? L.t('بيتحفظ...', 'Saving...') : L.t('حفظ وابدأ', 'Save and start'),
                onTap: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        final best = double.tryParse(_best.text.trim().replaceAll(',', '.')) ?? 0;
                        try {
                          AppState.i.saveProfile(_first.text, _last.text, best);
                        } catch (e) {
                          if (mounted) showMsg(context, friendlyError(e));
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= حلقة التقدم =======================
class RingPainter extends CustomPainter {
  final double progress;
  final List<Color> gold;
  final bool shapes;
  final int level;
  RingPainter(this.progress, this.gold, this.shapes, this.level);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 14;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..color = const Color(0xFF16324E),
    );
    if (shapes) {
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = gold[1].withValues(alpha: 0.35);
      canvas.drawCircle(c, r + 12, glow);
      final sh = Paint()..color = gold[0].withValues(alpha: 0.25);
      for (int i = 0; i < 8; i++) {
        final a = (math.pi * 2 / 8) * i + 0.4;
        final p = Offset(c.dx + math.cos(a) * (r + 12), c.dy + math.sin(a) * (r + 12));
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(a);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -3, 6, 6), const Radius.circular(1.5)),
          sh,
        );
        canvas.restore();
      }
    }
    final sweep = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: math.pi * 1.5,
      colors: [gold[2], gold[1], gold[0], gold[1]],
      stops: const [0.0, 0.35, 0.75, 1.0],
    ).createShader(rect);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..strokeCap = StrokeCap.round
          ..shader = sweep,
      );
    }
    for (int i = 0; i < kLevels.length; i++) {
      final a = -math.pi / 2 + (math.pi * 2 / kLevels.length) * i;
      final p = Offset(c.dx + math.cos(a) * (r + 26), c.dy + math.sin(a) * (r + 26));
      canvas.drawCircle(
        p,
        2.6,
        Paint()..color = i < level ? gold[1] : const Color(0xFF2C5478),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RingPainter old) =>
      old.progress != progress || old.level != level || old.shapes != shapes;
}

// ======================= الرئيسية =======================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _permAsked = false;
  bool _activityOk = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await AppState.i.refreshSteps();
      _afterTick();
    });
    _checkPerm();
  }

  Future<void> _checkPerm() async {
    final ok = await Native.hasActivity();
    if (mounted) setState(() => _activityOk = ok || kDemo);
    if (!ok && !kDemo && !_permAsked) {
      _permAsked = true;
      final granted = await Native.requestActivity();
      if (mounted) setState(() => _activityOk = granted);
      if (granted) await AppState.i.refreshSteps();
    }
    if (!kDemo) await Native.requestNotifications();
  }

  void _afterTick() {
    final lvl = AppState.i.takeCelebration();
    if (lvl > 0 && mounted) {
      Navigator.of(context).push(
        PageRouteBuilder(
          opaque: true,
          pageBuilder: (_, __, ___) => CelebrationPage(level: lvl),
          transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppState.i;
    final p = a.palette;
    final progress = a.dailyGoal == 0 ? 0.0 : (a.todaySteps / a.dailyGoal).clamp(0.0, 1.0);
    final lvl = a.unlockedLevel >= 1 ? kLevels[a.unlockedLevel - 1] : null;

    return JrBg(
      child: SafeArea(
        child: RefreshIndicator(
          color: p.gold[1],
          backgroundColor: kCard,
          onRefresh: () async {
            await a.refreshSteps();
            _afterTick();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: p.gold),
                    ),
                    child: Center(
                      child: Text(
                        a.firstName.isEmpty ? 'JR' : a.firstName.characters.first,
                        style: const TextStyle(
                            color: const Color(0xFF06182B), fontWeight: FontWeight.w900, fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.firstName.isEmpty
                              ? L.t('أهلاً', 'Welcome')
                              : L.t('أهلاً يا ${a.firstName}', 'Hi ${a.firstName}'),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          arDate(DateTime.now()),
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  _IconChip(
                    icon: Icons.military_tech_outlined,
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const LevelsPage())),
                  ),
                  const SizedBox(width: 8),
                  _IconChip(
                    icon: Icons.settings_outlined,
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const SettingsPage())),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (!_activityOk) _permCard(p),
              const SizedBox(height: 6),
              Center(
                child: SizedBox(
                  width: 262,
                  height: 262,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(262, 262),
                        painter: RingPainter(progress, p.gold, p.animatedShapes, a.unlockedLevel),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 6),
                          GoldText(nf(a.todaySteps), size: 52, weight: FontWeight.w900),
                          Text(
                            L.t('خطوة النهاردة', 'steps today'),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55), fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF122B44),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0x559FD4FF)),
                            ),
                            child: Text(
                              L.t('الهدف ${nf(a.dailyGoal)}', 'goal ${nf(a.dailyGoal)}'),
                              style: TextStyle(color: p.gold[1], fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      p.gold[1].withValues(alpha: 0.18),
                      p.gold[1].withValues(alpha: 0.05),
                    ]),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: p.gold[1].withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.workspace_premium, size: 16, color: p.gold[1]),
                      const SizedBox(width: 6),
                      Text(
                        lvl == null
                            ? L.t('لسه مفتوحش مستوى', 'No level yet')
                            : L.t('المستوى ${a.unlockedLevel} — ${lvl.ar}',
                                'Level ${a.unlockedLevel} — ${lvl.en}'),
                        style: TextStyle(
                            color: p.gold[0], fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _nextLevelCard(a, p),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      p,
                      icon: Icons.straighten,
                      value: '${a.todayDistanceKm.toStringAsFixed(2)}',
                      unit: L.t('كم النهاردة', 'km today'),
                      locked: a.unlockedLevel < 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stat(
                      p,
                      icon: Icons.directions_walk,
                      value: nf(a.totalSteps),
                      unit: L.t('إجمالي الخطوات', 'total steps'),
                      locked: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _stat(
                      p,
                      icon: Icons.local_fire_department,
                      value: '${a.streak}',
                      unit: L.t('يوم متواصل', 'day streak'),
                      locked: a.unlockedLevel < 3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (a.unlockedLevel >= 5) _chart(a, p),
              const SizedBox(height: 16),
              GoldButton(
                L.t('اسأل step jr', 'Ask step jr'),
                icon: Icons.auto_awesome,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const ChatPage())),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GoldButton(
                      L.t('شارك إنجازك', 'Share'),
                      outline: true,
                      height: 48,
                      icon: Icons.share_outlined,
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const SharePage())),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GoldButton(
                      L.t('المستويات', 'Levels'),
                      outline: true,
                      height: 48,
                      icon: Icons.emoji_events_outlined,
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const LevelsPage())),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              JrCard(
                pad: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.widgets_outlined, size: 20, color: p.gold[1]),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        L.t('ضيف ودجت «خطواتك» على الشاشة الرئيسية من ودجتس الموبايل.',
                            'Add the "خطواتك" widget to your home screen from your phone widgets.'),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                            height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permCard(JrPalette p) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: JrCard(
          border: const Color(0x66FF8A80),
          child: Column(
            children: [
              Text(
                L.t('محتاجين إذن النشاط عشان نعد خطواتك',
                    'We need activity permission to count your steps'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              const SizedBox(height: 10),
              GoldButton(
                L.t('اسمح', 'Allow'),
                height: 42,
                onTap: () async {
                  final ok = await Native.requestActivity();
                  if (mounted) setState(() => _activityOk = ok);
                  await AppState.i.refreshSteps();
                },
              ),
            ],
          ),
        ),
      );

  Widget _nextLevelCard(AppState a, JrPalette p) {
    final next = a.nextLevelSteps;
    final left = math.max(0, next - a.todaySteps);
    final prev = a.unlockedLevel >= 1 ? kLevels[a.unlockedLevel - 1].steps : 0;
    final span = math.max(1, next - prev);
    final frac = ((a.todaySteps - prev) / span).clamp(0.0, 1.0);
    return JrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                L.t('المستوى اللي جاي', 'Next level'),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12),
              ),
              const Spacer(),
              Text(
                L.t('باقي ${nf(left)} خطوة', '${nf(left)} to go'),
                style: TextStyle(color: p.gold[1], fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: frac.toDouble(),
              minHeight: 8,
              backgroundColor: const Color(0xFF16324E),
              valueColor: AlwaysStoppedAnimation<Color>(p.gold[1]),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            L.t('الهدف ${nf(next)} خطوة', 'target ${nf(next)} steps'),
            style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _stat(JrPalette p,
      {required IconData icon,
      required String value,
      required String unit,
      required bool locked}) {
    return JrCard(
      pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          Icon(locked ? Icons.lock_outline : icon,
              size: 18,
              color: locked ? Colors.white24 : p.gold[1]),
          const SizedBox(height: 8),
          locked
              ? Text(L.t('مقفول', 'Locked'),
                  style: const TextStyle(color: Colors.white30, fontSize: 12))
              : GoldText(value, size: 17, weight: FontWeight.w800),
          const SizedBox(height: 3),
          Text(
            unit,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _chart(AppState a, JrPalette p) {
    final now = DateTime.now();
    final days = List<DateTime>.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final vals = days
        .map((d) => d.day == now.day && dayKeyOf(d) == a.dayKey ? a.todaySteps : (a.history[dayKeyOf(d)] ?? 0))
        .toList();
    final maxV = math.max(a.dailyGoal, vals.fold<int>(1, (m, v) => math.max(m, v)));
    return JrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(L.t('آخر ٧ أيام', 'Last 7 days'),
              style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
          const SizedBox(height: 14),
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final h = (vals[i] / maxV) * 78;
                final isToday = i == 6;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: math.max(4, h),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: isToday
                                  ? p.gold
                                  : [p.gold[1].withValues(alpha: 0.35), p.gold[1].withValues(alpha: 0.15)],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconChip extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconChip({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF0F2438),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0x449FD4FF)),
        ),
        child: Icon(icon, size: 19, color: const Color(0xFF8EC5FF)),
      ),
    );
  }
}

// ======================= الاحتفال =======================
class CelebrationPage extends StatefulWidget {
  final int level;
  const CelebrationPage({super.key, required this.level});
  @override
  State<CelebrationPage> createState() => _CelebrationPageState();
}

class _CelebrationPageState extends State<CelebrationPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    final lvl = kLevels[widget.level - 1];
    return JrBg(
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                ...List.generate(22, (i) {
                  final a = (math.pi * 2 / 22) * i;
                  final t = _c.value;
                  final dist = 40 + t * (150 + (i % 5) * 26);
                  return Positioned(
                    left: 180 + math.cos(a) * dist,
                    top: 300 + math.sin(a) * dist,
                    child: Opacity(
                      opacity: (1 - t).clamp(0.0, 1.0),
                      child: Container(
                        width: i.isEven ? 7 : 5,
                        height: i.isEven ? 7 : 5,
                        decoration: BoxDecoration(
                          shape: i % 3 == 0 ? BoxShape.circle : BoxShape.rectangle,
                          color: p.gold[i % 3],
                        ),
                      ),
                    ),
                  );
                }),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: Tween<double>(begin: 0.6, end: 1).animate(
                            CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
                        child: Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: p.gold),
                            boxShadow: [
                              BoxShadow(
                                  color: p.gold[1].withValues(alpha: 0.5),
                                  blurRadius: 50,
                                  spreadRadius: 8)
                            ],
                          ),
                          child: const Center(
                            child: Icon(Icons.emoji_events, size: 54, color: const Color(0xFF06182B)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      GoldText(L.t('مبروك!', 'Congrats!'), size: 34, weight: FontWeight.w900),
                      const SizedBox(height: 10),
                      Text(
                        L.t('وصلت للمستوى ${widget.level}', 'You reached level ${widget.level}'),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      GoldText(lvl.ar, size: 26),
                      const SizedBox(height: 30),
                      GoldButton(
                        L.t('شوف اللي فتحته', 'See what you unlocked'),
                        onTap: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => CongratsPage(level: widget.level)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class CongratsPage extends StatelessWidget {
  final int level;
  const CongratsPage({super.key, required this.level});
  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    final lvl = kLevels[level - 1];
    return JrBg(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              GoldText(L.t('المستوى ${level}', 'Level $level'), size: 15),
              const SizedBox(height: 6),
              GoldText(lvl.ar, size: 30, weight: FontWeight.w900),
              const SizedBox(height: 6),
              Text(
                L.t('${nf(lvl.steps)} خطوة', '${nf(lvl.steps)} steps'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: level,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final l = kLevels[i];
                    return JrCard(
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: p.gold),
                            ),
                            child: Center(
                              child: Text('${i + 1}',
                                  style: const TextStyle(
                                      color: const Color(0xFF06182B),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  L.en ? l.en : l.ar,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  L.en ? l.unlockEn : l.unlockAr,
                                  style: TextStyle(
                                      color: p.gold[1], fontSize: 12.5, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.check_circle, size: 18, color: p.gold[1]),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              GoldButton(
                L.t('يلا نكمل', "Let's keep going"),
                onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= المستويات =======================
class LevelsPage extends StatelessWidget {
  const LevelsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final a = AppState.i;
    final p = a.palette;
    return JrBg(
      child: SafeArea(
        child: Column(
          children: [
            const JrAppBar('المستويات'),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                itemCount: kLevels.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final l = kLevels[i];
                  final n = i + 1;
                  final open = a.unlockedLevel >= n;
                  final current = a.unlockedLevel == n;
                  return GestureDetector(
                    onTap: () {
                      if (kDemo) {
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => CongratsPage(level: n)));
                      } else {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: kCard,
                          shape: const RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.vertical(top: Radius.circular(24))),
                          builder: (_) => Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GoldText(L.en ? l.en : l.ar, size: 20),
                                const SizedBox(height: 8),
                                Text(
                                  L.t('${nf(l.steps)} خطوة في اليوم', '${nf(l.steps)} steps a day'),
                                  style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  L.en ? l.unlockEn : l.unlockAr,
                                  style: TextStyle(color: p.gold[1], fontSize: 14, height: 1.5),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  open
                                      ? L.t('مفتوح عندك ✅', 'Unlocked ✅')
                                      : L.t('مقفول — محتاج ${nf(l.steps)} خطوة في يوم',
                                          'Locked — needs ${nf(l.steps)} steps in a day'),
                                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        gradient: current
                            ? LinearGradient(colors: [
                                p.gold[1].withValues(alpha: 0.22),
                                const Color(0xFF0A1B2D)
                              ])
                            : const LinearGradient(
                                colors: [Color(0xFF102A44), Color(0xFF0A1B2D)]),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: current
                                ? p.gold[1].withValues(alpha: 0.8)
                                : const Color(0x339FD4FF)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: open
                                  ? LinearGradient(colors: p.gold)
                                  : const LinearGradient(
                                      colors: [Color(0xFF183751), Color(0xFF183751)]),
                            ),
                            child: Center(
                              child: open
                                  ? Text('$n',
                                      style: const TextStyle(
                                          color: const Color(0xFF06182B),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 17))
                                  : const Icon(Icons.lock_outline,
                                      size: 19, color: Colors.white38),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        L.en ? l.en : l.ar,
                                        style: TextStyle(
                                          color: open ? Colors.white : Colors.white54,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      nf(l.steps),
                                      style: TextStyle(
                                          color: open ? p.gold[1] : Colors.white30,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  L.en ? l.unlockEn : l.unlockAr,
                                  style: TextStyle(
                                      color: open
                                          ? Colors.white.withValues(alpha: 0.6)
                                          : Colors.white24,
                                      fontSize: 12,
                                      height: 1.35),
                                ),
                              ],
                            ),
                          ),
                          if (current)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(Icons.bolt, size: 18, color: p.gold[1]),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= الشات =======================
class ChatMsg {
  final String role;
  String text;
  ChatMsg(this.role, this.text);
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMsg> _msgs = <ChatMsg>[];
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    final a = AppState.i;
    _msgs.add(ChatMsg(
      'assistant',
      L.t(
        'أنا step jr. مشيت النهاردة ${nf(a.todaySteps)} خطوة من ${nf(a.dailyGoal)}. '
            'اسألني عن خطواتك أو مستواك أو هدفك، أو أي حاجة تانية.',
        "I'm step jr. You've walked ${nf(a.todaySteps)} of ${nf(a.dailyGoal)} steps today. "
            'Ask me about your steps, level or goal, or anything else.',
      ),
    ));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _typing) return;
    _input.clear();
    setState(() {
      _msgs.add(ChatMsg('user', text));
      _typing = true;
    });
    _jump();
    final history = _msgs
        .where((m) => m.role != 'assistant' || m != _msgs.first)
        .map((m) => {'role': m.role, 'content': m.text})
        .toList();
    String reply;
    try {
      reply = await AiService.ask(history, AppState.i);
    } catch (_) {
      reply = AiService._local(AppState.i, text);
    }
    if (!mounted) return;
    setState(() {
      _typing = false;
      _msgs.add(ChatMsg('assistant', reply));
    });
    _jump();
  }

  void _jump() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
            duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppState.i.palette;
    return JrBg(
      child: SafeArea(
        child: Column(
          children: [
            const JrAppBar('step jr'),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: _msgs.length + (_typing ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= _msgs.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: kCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x339FD4FF)),
                        ),
                        child: Text(L.t('بيكتب...', 'typing...'),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
                      ),
                    );
                  }
                  final m = _msgs[i];
                  final mine = m.role == 'user';
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78),
                      decoration: BoxDecoration(
                        gradient: mine ? LinearGradient(colors: p.gold) : null,
                        color: mine ? null : kCard,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(mine ? 18 : 5),
                          bottomRight: Radius.circular(mine ? 5 : 18),
                        ),
                        border: mine ? null : Border.all(color: const Color(0x339FD4FF)),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(
                          color: mine ? const Color(0xFF06182B) : Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                          height: 1.55,
                          fontWeight: mine ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  _chip(L.t('خطواتي النهاردة؟', 'My steps today?')),
                  _chip(L.t('مستواي إيه؟', 'What is my level?')),
                  _chip(L.t('باقي كام على الهدف؟', 'How far to the goal?')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: JrField(_input, L.t('اكتب سؤالك...', 'Type your question...')),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: p.gold),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: const Icon(Icons.send_rounded, color: const Color(0xFF06182B), size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: () => _send(label),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF0F2438),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x449FD4FF)),
            ),
            child: Center(
              child: Text(label,
                  style: TextStyle(
                      color: AppState.i.palette.gold[1],
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
}

// ======================= الإعدادات =======================
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.i,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final a = AppState.i;
    final p = a.palette;
    return JrBg(
      child: SafeArea(
        child: Column(
          children: [
            const JrAppBar('الإعدادات'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
                children: [
                  JrCard(
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: p.gold)),
                          child: Center(
                            child: Text(
                              a.firstName.isEmpty ? 'JR' : a.firstName.characters.first,
                              style: const TextStyle(
                                  color: const Color(0xFF06182B),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.fullName.isEmpty ? 'step jr' : a.fullName,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(
                                a.userEmail.isEmpty ? L.t('مش مسجل', 'Not signed in') : a.userEmail,
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (a.unlockedLevel >= 7)
                          Icon(Icons.verified, color: p.gold[1], size: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(L.t('النسخة الاحتياطية', 'Backup')),
                  JrCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              a.sync == SyncState.ok
                                  ? Icons.cloud_done_outlined
                                  : a.sync == SyncState.offline
                                      ? Icons.cloud_off_outlined
                                      : Icons.cloud_queue_outlined,
                              size: 18,
                              color: a.sync == SyncState.offline
                                  ? const Color(0xFFFF8A80)
                                  : p.gold[1],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                a.sync == SyncState.ok
                                    ? L.t('بياناتك محفوظة على حسابك', 'Your data is saved to your account')
                                    : a.sync == SyncState.offline
                                        ? L.t('مفيش نت — هنرفع أول ما النت يرجع',
                                            'No internet — it uploads when it comes back')
                                        : L.t('بيتزامن...', 'Syncing...'),
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        if (a.lastSync != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            L.t('آخر نسخة: ${a.lastSync}', 'Last backup: ${a.lastSync}'),
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.35), fontSize: 11.5),
                          ),
                        ],
                        const SizedBox(height: 12),
                        GoldButton(
                          L.t('اعمل نسخة دلوقتي', 'Back up now'),
                          height: 44,
                          onTap: () async {
                            await a.syncNow();
                            if (context.mounted) {
                              showMsg(
                                  context,
                                  a.sync == SyncState.ok
                                      ? L.t('تم الحفظ ✅', 'Saved ✅')
                                      : L.t('مفيش نت، هنحاول تاني', 'No internet, will retry'));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(L.t('الهدف اليومي', 'Daily goal')),
                  JrCard(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(L.t('هدفك', 'Your goal'),
                                style: const TextStyle(color: Colors.white70, fontSize: 13)),
                            GoldText(nf(a.dailyGoal), size: 18),
                          ],
                        ),
                        Slider(
                          value: a.dailyGoal.toDouble().clamp(1000, 30000),
                          min: 1000,
                          max: 30000,
                          divisions: 58,
                          activeColor: p.gold[1],
                          inactiveColor: const Color(0xFF1E3F5F),
                          onChanged: a.unlockedLevel < 2
                              ? null
                              : (v) => setState(() => a.dailyGoal = v.round()),
                          onChangeEnd: (v) => a.setGoal(v.round()),
                        ),
                        if (a.unlockedLevel < 2)
                          Text(
                            L.t('تعديل الهدف بيفتح عند المستوى ٢ (تسخين)',
                                'Changing the goal unlocks at level 2 (Warm-up)'),
                            style: const TextStyle(color: Colors.white30, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(L.t('الإشعار المسائي', 'Evening reminder')),
                  JrCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                L.t('فكرني لو لسه بعيد عن الهدف',
                                    'Remind me if I am far from the goal'),
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ),
                            Switch(
                              value: a.notifyOn,
                              activeThumbColor: p.gold[1],
                              onChanged: (v) => a.setNotify(v),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [18, 19, 20, 21, 22].map((h) {
                            final sel = a.notifyHour == h;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => a.setNotify(a.notifyOn, hour: h),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  padding: const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    gradient: sel ? LinearGradient(colors: p.gold) : null,
                                    color: sel ? null : const Color(0xFF0F2438),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: sel
                                            ? Colors.transparent
                                            : const Color(0x449FD4FF)),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$h:00',
                                      style: TextStyle(
                                        color: sel ? const Color(0xFF06182B) : Colors.white60,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(L.t('اللغة', 'Language')),
                  JrCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: GoldButton(
                            'عربي',
                            outline: L.en,
                            height: 44,
                            onTap: () => a.setLanguage(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GoldButton(
                            'English',
                            outline: !L.en,
                            height: 44,
                            onTap: () => a.setLanguage(true),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(L.t('الذكاء الاصطناعي', 'AI')),
                  GestureDetector(
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const ApiKeysPage())),
                    child: JrCard(
                      child: Row(
                        children: [
                          Icon(Icons.key_outlined, size: 18, color: p.gold[1]),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(L.t('مفاتيح المزودين', 'Provider keys'),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text(
                                  a.keys.isEmpty
                                      ? L.t('شغال بالمزود المجاني', 'Using the free provider')
                                      : L.t('مضاف ${a.keys.length} مفتاح',
                                          '${a.keys.length} key(s) added'),
                                  style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.45),
                                      fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_left, color: Colors.white38, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (kDemo) ...[
                    _section('معاينة'),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const CelebrationPage(level: 9))),
                      child: JrCard(
                        child: Row(
                          children: [
                            Icon(Icons.celebration_outlined, size: 18, color: p.gold[1]),
                            const SizedBox(width: 10),
                            const Text('شاشة الاحتفال (وضع العرض)',
                                style: TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  GoldButton(
                    L.t('تسجيل الخروج', 'Sign out'),
                    outline: true,
                    height: 46,
                    onTap: () async {
                      await a.signOut();
                    },
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text('step jr 1.0.0',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.25), fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: Text(
          title,
          style: TextStyle(
              color: AppState.i.palette.gold[1],
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3),
        ),
      );
}

// ======================= مفاتيح الـAI =======================
class ApiKeysPage extends StatelessWidget {
  const ApiKeysPage({super.key});

  @override
  Widget build(BuildContext context) {
    final a = AppState.i;
    final p = a.palette;
    return JrBg(
      child: SafeArea(
        child: Column(
          children: [
            const JrAppBar('مفاتيح المزودين'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  Text(
                    L.t('التطبيق شغال بمزود مجاني من غير مفتاح. لو ضفت مفتاح، هيستخدمه بدل المجاني.',
                        'The app works with a free keyless provider. If you add a key, it uses that instead.'),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5), fontSize: 12.5, height: 1.6),
                  ),
                  const SizedBox(height: 16),
                  ...kAiPresets.map((preset) {
                    final has = (a.keys[preset.id] ?? '').isNotEmpty;
                    final active = a.keyProvider == preset.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: () => _edit(context, preset),
                        child: JrCard(
                          border: active ? p.gold[1].withValues(alpha: 0.7) : null,
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF0F2438),
                                  border: Border.all(color: const Color(0x449FD4FF)),
                                ),
                                child: Icon(Icons.vpn_key_outlined,
                                    size: 17, color: has ? p.gold[1] : Colors.white38),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(preset.name,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 3),
                                    Text(
                                      has
                                          ? (active
                                              ? L.t('مستخدم دلوقتي', 'In use now')
                                              : L.t('مفتاح محفوظ', 'Key saved'))
                                          : L.t('مفيش مفتاح', 'No key'),
                                      style: TextStyle(
                                          color: has
                                              ? p.gold[1]
                                              : Colors.white.withValues(alpha: 0.35),
                                          fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (has)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18, color: Colors.white38),
                                  onPressed: () => a.removeKey(preset.id),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context, AiPreset preset) {
    final keyC = TextEditingController(text: AppState.i.keys[preset.id] ?? '');
    final modelC = TextEditingController(
        text: AppState.i.keyProvider == preset.id ? AppState.i.keyModel : '');
    final baseC = TextEditingController(
        text: AppState.i.keyProvider == preset.id ? AppState.i.keyBase : '');
    bool busy = false;
    String? err;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSt) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GoldText(preset.name, size: 18),
              const SizedBox(height: 14),
              JrField(keyC, L.t('المفتاح', 'API key'), obscure: true),
              const SizedBox(height: 10),
              JrField(modelC, L.t('الموديل (اختياري)', 'Model (optional)')),
              if (preset.id == 'custom') ...[
                const SizedBox(height: 10),
                JrField(baseC, L.t('رابط الـendpoint', 'Endpoint URL')),
              ],
              if (err != null) ...[
                const SizedBox(height: 10),
                Text(err!, style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 12.5)),
              ],
              const SizedBox(height: 16),
              GoldButton(
                busy ? L.t('بيجرب...', 'Testing...') : L.t('اختبر واحفظ', 'Test and save'),
                onTap: busy
                    ? null
                    : () async {
                        setSt(() {
                          busy = true;
                          err = null;
                        });
                        final msg = await AiService.testKey(
                            preset.id, keyC.text.trim(), modelC.text.trim(), baseC.text.trim());
                        if (msg != null) {
                          setSt(() {
                            busy = false;
                            err = msg;
                          });
                          return;
                        }
                        try {
                          AppState.i.saveKey(preset.id, keyC.text.trim(),
                              modelC.text.trim(), baseC.text.trim());
                        } catch (e) {
                          setSt(() {
                            busy = false;
                            err = friendlyError(e);
                          });
                          return;
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ======================= صورة الإنجاز =======================
class SharePage extends StatefulWidget {
  const SharePage({super.key});
  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  final GlobalKey _cardKey = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final ctx = _cardKey.currentContext;
      final boundary = ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final ui.Image img = await boundary.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final bytes = data.buffer.asUint8List();
      final a = AppState.i;
      await Native.shareImage(
        bytes,
        L.t(
          'مشيت ${nf(a.todaySteps)} خطوة النهاردة — مستوى ${a.unlockedLevel} في step jr 🏅',
          'I walked ${nf(a.todaySteps)} steps today — level ${a.unlockedLevel} on step jr 🏅',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(L.t('مش عارفين نجهز الصورة، جرب تاني.', 'Could not build the image, try again.')),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppState.i;
    final p = a.palette;
    final lvl = a.unlockedLevel >= 1 ? kLevels[a.unlockedLevel - 1] : null;
    return JrBg(
      child: SafeArea(
        child: Column(
          children: [
            const JrAppBar('صورة الإنجاز'),
            Expanded(
              child: Center(
                child: RepaintBoundary(
                  key: _cardKey,
                  child: Container(
                    width: 320,
                    height: 440,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0A2440), Color(0xFF0D2B47), Color(0xFF04101C)],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: p.gold[1].withValues(alpha: 0.6), width: 1.4),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -60,
                          right: -40,
                          child: Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [
                                p.gold[1].withValues(alpha: 0.28),
                                p.gold[1].withValues(alpha: 0),
                              ]),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(colors: p.gold)),
                                    child: const Center(
                                      child: Text('JR',
                                          style: TextStyle(
                                              color: const Color(0xFF06182B),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GoldText('step jr', size: 17),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                L.t('خطوات النهاردة', 'Steps today'),
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55), fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              GoldText(nf(a.todaySteps), size: 62, weight: FontWeight.w900, align: TextAlign.start),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: [
                                    p.gold[1].withValues(alpha: 0.22),
                                    p.gold[1].withValues(alpha: 0.05)
                                  ]),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: p.gold[1].withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  lvl == null
                                      ? L.t('بداية الرحلة', 'Just started')
                                      : L.t('المستوى ${a.unlockedLevel} — ${lvl.ar}',
                                          'Level ${a.unlockedLevel} — ${lvl.en}'),
                                  style: TextStyle(
                                      color: p.gold[0],
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      arDate(DateTime.now()),
                                      style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.4),
                                          fontSize: 11.5),
                                    ),
                                  ),
                                  Text(
                                    a.fullName.isEmpty ? 'JR' : a.fullName,
                                    style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.4),
                                        fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: GoldButton(
                _busy ? L.t('بيتجهز...', 'Preparing...') : L.t('شارك الصورة', 'Share the image'),
                icon: Icons.ios_share,
                onTap: _busy ? null : _share,
              ),
            ),
          ],
        ),
      ),
    );
  }
}