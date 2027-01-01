part of '../../main.dart';

class SupabaseConfig {
  SupabaseConfig._();
  static const String projectUrl = 'https://zeofeqssuswzdttvwyzs.supabase.co';
  static const String publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  /// Read only the public publishable key injected by the CI build. Never
  /// embed a service_role/secret key in the mobile application.
  static bool get isConfigured {
    final uri = Uri.tryParse(projectUrl.trim());
    final key = publishableKey.trim();
    final validUrl = uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.host.endsWith('.supabase.co');
    final validPublicKey =
        key.startsWith('sb_publishable_') || key.startsWith('eyJ');
    return validUrl && validPublicKey;
  }
}
class AdminAccessService {
  AdminAccessService._();
  static Future<bool> isAdmin() async {
    if (!SupabaseConfig.isConfigured) return false;
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return false;
    try { return await Supabase.instance.client.rpc('is_app_admin') == true; }
    catch (e) { debugPrint('Admin access check failed: $e'); return false; }
  }
}

class SupabaseAuthService {
  SupabaseAuthService._();
  static final SupabaseAuthService instance = SupabaseAuthService._();
  SupabaseClient get _client => Supabase.instance.client;
  Future<void> signUp({required String name, required String email,
      required String password, required String role}) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim(), 'role': role},
    );
    if (response.user == null) {
      throw AuthException('Account create nahi ho saka. Dobara try karein.');
    }
  }
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(
      email: email.trim(), password: password,
    );
  }
  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }
  Future<void> signOut() => _client.auth.signOut();
}
const navy = Color(0xFF071B3B);
const blue = Color(0xFF0B2D60);
const gold = Color(0xFFE6B84A);
const cream = Color(0xFFFFF9EC);
// -----------------------------------------------------------------------------
// V11 DATA ARCHITECTURE
// Live member content and interactions are served by Supabase. Transient editor state is held in memory.
// -----------------------------------------------------------------------------
class AppConfig {
  AppConfig._();
  // Legacy repository compatibility flag; no sample records are seeded or presented.
  static const bool useDemoData = false;
  static String get dataMode => 'Backend Mode';
}
abstract class AppDataSource {
  String get modeName;
  bool get isDemo;
  RepositoryHub get repositories;
}
/// Backend data source. Published application data is read from Supabase.
class BackendDataSource implements AppDataSource {
  const BackendDataSource();
  @override String get modeName => 'Backend Mode';
  @override bool get isDemo => false;
  @override RepositoryHub get repositories => AppSessionRepositories.instance;
}
class AppData {
  AppData._();
  static const AppDataSource source = BackendDataSource();
}
// -----------------------------------------------------------------------------
// Session repository layer for transient profile-editor state; live content uses Supabase.
// -----------------------------------------------------------------------------
abstract class AppRepository<T> {
  List<T> getAll();
  void add(T item);
  void remove(T item);
  void clear();
}
/// Empty session repository for transient editor state; published records live in Supabase.
class InMemoryRepository<T> implements AppRepository<T> {
  final List<T> _items;
  InMemoryRepository([List<T>? initialItems])
      : _items = List<T>.from(initialItems ?? []);
  @override
  List<T> getAll() => _items;
  @override
  void add(T item) => _items.add(item);
  @override
  void remove(T item) => _items.remove(item);
  @override
  void clear() => _items.clear();
}
/// Notification record used by the repository layer.
class DemoNotificationData {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime createdAt;
  final String? relatedId;
  bool isRead;
  DemoNotificationData({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    DateTime? createdAt,
    this.relatedId,
    this.isRead = false,
  }) : createdAt = createdAt ?? DateTime.now();
}
/// Professional profile data contract for Demo/Backend implementations.
class ProfessionalProfileData {
  final String id;
  String name;
  String headline;
  String institution;
  String location;
  String about;
  List<String> skills;
  List<String> education;
  List<String> experience;
  List<String> publications;
  ProfessionalProfileData({
    required this.id,
    this.name = '',
    this.headline = '',
    this.institution = '',
    this.location = '',
    this.about = '',
    List<String>? skills,
    List<String>? education,
    List<String>? experience,
    List<String>? publications,
  })  : skills = List<String>.from(skills ?? []),
        education = List<String>.from(education ?? []),
        experience = List<String>.from(experience ?? []),
        publications = List<String>.from(publications ?? []);
}
/// Complete feature repository collection, now used by migrated V15 feature screens.
class RepositoryHub {
  final AppRepository<DemoPostData> posts;
  final AppRepository<DemoJob> jobs;
  final AppRepository<NetworkPerson> connections;
  final AppRepository<DemoChat> chats;
  final AppRepository<DemoNotificationData> notifications;
  final AppRepository<ProfessionalProfileData> profiles;
  RepositoryHub({
    required this.posts,
    required this.jobs,
    required this.connections,
    required this.chats,
    required this.notifications,
    required this.profiles,
  });
}
class AppSessionRepositoryHub extends RepositoryHub {
  AppSessionRepositoryHub()
      : super(
          posts: InMemoryRepository<DemoPostData>(),
          jobs: InMemoryRepository<DemoJob>(),
          connections: InMemoryRepository<NetworkPerson>(),
          chats: InMemoryRepository<DemoChat>(),
          notifications: InMemoryRepository<DemoNotificationData>(),
          profiles: InMemoryRepository<ProfessionalProfileData>(),
        );
}
class AppSessionRepositories {
  AppSessionRepositories._();
  static final RepositoryHub instance = AppSessionRepositoryHub();
}
/// Repository contract retained for transient session state.
abstract class BackendRepositoryHub extends RepositoryHub {
  BackendRepositoryHub({
    required super.posts,
    required super.jobs,
    required super.connections,
    required super.chats,
    required super.notifications,
    required super.profiles,
  });
}
/// Single access point for feature repositories during the active app session.
class AppRepositories {
  AppRepositories._();
  static RepositoryHub get instance => AppData.source.repositories;
}
/// Returns a session-local editor list, initialized only when needed.
List<T> _repositoryList<T>(AppRepository<T> repository, List<T> seed) {
  if (repository.getAll().isEmpty && seed.isNotEmpty) {
    for (final item in seed) { repository.add(item); }
  }
  return repository.getAll();
}
void _recordDemoNotification(String title, String message, String type) {
  // Notifications are created by trusted Supabase triggers, never fabricated locally.
}
List<DemoNotificationData> _notificationItems() => <DemoNotificationData>[];
// Shared key lets the existing tab screens open the main navigation drawer.
final GlobalKey<ScaffoldState> mainNavigationScaffoldKey = GlobalKey<ScaffoldState>();
// App-wide language preference, persisted with SharedPreferences.
final ValueNotifier<String> appLanguage = ValueNotifier<String>('हिन्दी');
String tr(String key) {
  final lang = appLanguage.value;
  if (lang == 'हिन्दी') return _hindiUi[key] ?? _hindiLabels[key] ?? _hindiExtraUi[key] ?? key;
  if (lang == 'संस्कृतम्') return _sanskritUi[key] ?? _sanskritLabels[key] ?? _sanskritExtraUi[key] ?? key;
  return _englishUi[key] ?? _englishLabels[key] ?? _englishExtraUi[key] ?? key;
}
;
;
;
// V28 complete UI label dictionaries. Names, dates, sample posts and user-entered
// content intentionally remain unchanged; these maps translate interface copy.
;
;
;

// Additional V28.3 translations for screens and controls that were previously
// rendered in a fixed language. Hindi remains the source text for these keys.
;
;
;

class LocalizedText extends StatelessWidget {
  final String message;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final double? textScaleFactor;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;
  const LocalizedText(
    this.message, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaleFactor,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  });
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: appLanguage,
    builder: (context, language, _) => Text(
      tr(message),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaleFactor: textScaleFactor,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    ),
  );
}
