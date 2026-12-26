import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// V30: Sanskrit Professional Network — final feature polish, unified navigation and community networking experience.
// Built on V28; Sanskrit AI Assistant and Events & Competitions remain included.
// Launcher icon source: assets/sanskrit_network_logo.png (configured in pubspec.yaml).
// Supabase credentials are intentionally blank. Demo data remains active until the final connection step.
// Demo is active. Feature repositories are separated from UI for future migration. Existing sample interactions remain local/in-memory and reset
// when the app restarts. BackendDataSource is a future integration boundary.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.projectUrl,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }
  runApp(const SanskritNetworkApp());
}

/// Add the Supabase Project URL and publishable key only at the final connection step.
/// Never put a service_role/secret key in a Flutter app.
class SupabaseConfig {
  SupabaseConfig._();
  static const String projectUrl = 'YOUR_SUPABASE_PROJECT_URL';
  static const String publishableKey = 'YOUR_SUPABASE_PUBLISHABLE_KEY';
  static bool get isConfigured =>
      projectUrl.startsWith('https://') &&
      publishableKey.isNotEmpty &&
      !publishableKey.startsWith('YOUR_');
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
// UI screens should depend on AppDataSource, not directly on Firebase/API code.
// For this demo build, DemoDataSource is active. Supabase is the selected backend; switch only after connection and repository migration.
// Existing V9/V10 screens are intentionally preserved in this version.
// -----------------------------------------------------------------------------

class AppConfig {
  AppConfig._();

  // Keep true until Supabase project, SQL schema, RLS, and feature repositories are verified.
  static const bool useDemoData = true;

  static String get dataMode => useDemoData ? 'Demo Mode' : 'Backend Mode';
}

abstract class AppDataSource {
  String get modeName;
  bool get isDemo;
  RepositoryHub get repositories;
}

/// Active local/demo data source. No network or database connection.
class DemoDataSource implements AppDataSource {
  const DemoDataSource();

  @override
  String get modeName => 'Demo Mode';

  @override
  bool get isDemo => true;

  @override
  RepositoryHub get repositories => DemoRepositories.instance;
}

/// Supabase backend boundary. It is deliberately not selected until credentials,
/// schema, and Row Level Security policies have been installed and verified.
class BackendDataSource implements AppDataSource {
  const BackendDataSource();

  @override
  String get modeName => 'Backend Mode';

  @override
  bool get isDemo => false;

  @override
  RepositoryHub get repositories => throw UnimplementedError(
        'Supabase repositories are prepared for the next migration step; keep Demo Mode active.',
      );
}

/// One app-wide data-source selector. Demo remains active in V11.
class AppData {
  AppData._();

  static final AppDataSource source = AppConfig.useDemoData
      ? const DemoDataSource()
      : const BackendDataSource();
}


// -----------------------------------------------------------------------------
// V15 REPOSITORY LAYER (UI integration expanded from V14)
// Repositories keep data operations separate from widgets/screens.
// V12 keeps the existing V9/V10 UI behavior intact; these repositories are
// the clean integration point for moving each feature from demo to backend.
// No extra package or pubspec.yaml change is required.
// -----------------------------------------------------------------------------

abstract class AppRepository<T> {
  List<T> getAll();
  void add(T item);
  void remove(T item);
  void clear();
}

/// In-memory repository for Demo Mode. Data resets when the app process ends.
class InMemoryRepository<T> implements AppRepository<T> {
  final List<T> _items;
  InMemoryRepository([List<T>? initialItems])
      : _items = List<T>.from(initialItems ?? const []);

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
  bool isRead;

  DemoNotificationData({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    DateTime? createdAt,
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
  })  : skills = List<String>.from(skills ?? const []),
        education = List<String>.from(education ?? const []),
        experience = List<String>.from(experience ?? const []),
        publications = List<String>.from(publications ?? const []);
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

class DemoRepositoryHub extends RepositoryHub {
  DemoRepositoryHub()
      : super(
          posts: InMemoryRepository<DemoPostData>(),
          jobs: InMemoryRepository<DemoJob>(),
          connections: InMemoryRepository<NetworkPerson>(),
          chats: InMemoryRepository<DemoChat>(),
          notifications: InMemoryRepository<DemoNotificationData>(),
          profiles: InMemoryRepository<ProfessionalProfileData>(),
        );
}

class DemoRepositories {
  DemoRepositories._();
  static final RepositoryHub instance = DemoRepositoryHub();
}

/// Backend repository collection must supply all six feature repositories
/// before Backend Mode can be enabled.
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

/// Returns the shared mutable demo list, seeding it only on first use.
List<T> _repositoryList<T>(AppRepository<T> repository, List<T> seed) {
  if (repository.getAll().isEmpty && seed.isNotEmpty) {
    for (final item in seed) { repository.add(item); }
  }
  return repository.getAll();
}

void _recordDemoNotification(String title, String message, String type) {
  AppRepositories.instance.notifications.add(DemoNotificationData(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    title: title, message: message, type: type,
  ));
}

List<DemoNotificationData> _notificationItems() => _repositoryList<DemoNotificationData>(
  AppRepositories.instance.notifications, [
    DemoNotificationData(id: 'seed-connection', title: 'नई connection request', message: 'आदित्य मिश्रा ने connection request भेजी', type: 'connection'),
    DemoNotificationData(id: 'seed-like', title: 'आपकी पोस्ट पसंद की गई', message: 'डॉ. आर्या शर्मा ने आपकी पोस्ट पसंद की', type: 'like'),
    DemoNotificationData(id: 'seed-job', title: 'नई नौकरी', message: 'संस्कृत शोध सहायक की नई नौकरी उपलब्ध है', type: 'job'),
  ],
);


// Shared key lets the existing tab screens open the main navigation drawer.
final GlobalKey<ScaffoldState> mainNavigationScaffoldKey = GlobalKey<ScaffoldState>();

// V24: one app-wide language preference (demo-session scope until local storage is added).
final ValueNotifier<String> appLanguage = ValueNotifier<String>('हिन्दी');
String tr(String key) {
  final lang = appLanguage.value;
  if (lang == 'हिन्दी') return _hindiLabels[key] ?? key;
  if (lang == 'संस्कृतम्') return _sanskritLabels[key] ?? key;
  return _englishLabels[key] ?? key;
}
const Map<String, String> _hindiLabels = {
  'Home Feed':'होम फ़ीड','Connections':'सम्बन्ध','My Profile & Portfolio':'मेरी प्रोफ़ाइल और पोर्टफोलियो','Messages':'संदेश','Jobs & Opportunities':'नौकरियाँ और अवसर','Saved Posts':'सहेजी गई पोस्ट','Settings':'सेटिंग्स','About the Platform':'मंच के बारे में','Notifications':'सूचनाएँ','App Language':'ऐप की भाषा','Choose Language':'भाषा चुनें','Choose your preferred language':'अपनी पसंदीदा भाषा चुनें','Continue':'आगे बढ़ें','Recent conversations':'हाल की बातचीत','unread':'अपठित','chats':'चैट','Edit message':'संदेश संपादित करें','Reply':'जवाब दें','Delete for me':'मेरे लिए हटाएँ','Delete for everyone':'सबके लिए हटाएँ','Cancel':'रद्द करें','Long press for options':'विकल्पों के लिए देर तक दबाएँ','Edit Post':'पोस्ट संपादित करें','Save':'सहेजें','Comments':'टिप्पणियाँ','Comment':'टिप्पणी','Share Post':'पोस्ट साझा करें','Logout (Demo)':'लॉगआउट (डेमो)','Privacy':'गोपनीयता','Preferences':'प्राथमिकताएँ','Like':'पसंद','Share':'साझा करें','Photo':'फ़ोटो','Video':'वीडियो','Article':'लेख','Event':'कार्यक्रम','Comment भेजें':'टिप्पणी भेजें','नई पोस्ट बनाएँ':'नई पोस्ट बनाएँ','आज आप क्या साझा करना चाहेंगे?':'आज आप क्या साझा करना चाहेंगे?'
};
const Map<String, String> _englishLabels = {
  'Home Feed':'Home Feed','Connections':'Connections','My Profile & Portfolio':'My Profile & Portfolio','Messages':'Messages','Jobs & Opportunities':'Jobs & Opportunities','Saved Posts':'Saved Posts','Settings':'Settings','About the Platform':'About the Platform','Notifications':'Notifications','App Language':'App Language','Choose Language':'Choose Language','Choose your preferred language':'Choose your preferred language','Continue':'Continue','Recent conversations':'Recent conversations','unread':'unread','chats':'chats','Edit message':'Edit message','Reply':'Reply','Delete for me':'Delete for me','Delete for everyone':'Delete for everyone','Cancel':'Cancel','Long press for options':'Long press for options','Edit Post':'Edit Post','Save':'Save','Comments':'Comments','Comment':'Comment','Share Post':'Share Post','Logout (Demo)':'Logout (Demo)','Privacy':'Privacy','Preferences':'Preferences','Like':'Like','Share':'Share','Photo':'Photo','Video':'Video','Article':'Article','Event':'Event','Comment भेजें':'Send Comment','नई पोस्ट बनाएँ':'Create a post','आज आप क्या साझा करना चाहेंगे?':'What would you like to share today?'
};
const Map<String, String> _sanskritLabels = {
  'Home Feed':'मुख्यप्रवाहः','Connections':'सम्बन्धाः','My Profile & Portfolio':'मम परिचयः','Messages':'सन्देशाः','Jobs & Opportunities':'कार्यावसराः','Saved Posts':'सञ्चितलेखाः','Settings':'व्यवस्थाः','About the Platform':'मञ्चविषये','Notifications':'सूचनाः','App Language':'अनुप्रयोगभाषा','Choose Language':'भाषां चिनुत','Choose your preferred language':'स्वप्रियभाषां चिनुत','Continue':'अग्रे गच्छतु','Recent conversations':'अद्यतनसंवादाः','unread':'अपठितम्','chats':'संवादाः','Edit message':'सन्देशं सम्पादयतु','Reply':'प्रत्युत्तरं ददातु','Delete for me':'मम कृते निष्कासयतु','Delete for everyone':'सर्वेषां कृते निष्कासयतु','Cancel':'निरस्यतु','Long press for options':'विकल्पार्थं दीर्घं स्पृशतु','Edit Post':'लेखं सम्पादयतु','Save':'रक्षतु','Comments':'टिप्पण्यः','Comment':'टिप्पणी','Share Post':'लेखं वितरतु','Logout (Demo)':'निर्गमनम्','Privacy':'गोपनीयता','Preferences':'प्राथमिकताः','Like':'रोचते','Share':'वितरतु','Photo':'चित्रम्','Video':'चलच्चित्रम्','Article':'लेखः','Event':'कार्यक्रमः','Comment भेजें':'टिप्पणीं प्रेषयतु','नई पोस्ट बनाएँ':'नूतनं लेखं रचयतु','आज आप क्या साझा करना चाहेंगे?':'अद्य किं साझा कर्तुम् इच्छसि?'
};

class SanskritNetworkApp extends StatelessWidget {
  const SanskritNetworkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Sanskrit Professional Network',
    builder: (context, child) => ValueListenableBuilder<String>(valueListenable: appLanguage, builder: (context, language, _) => child ?? const SizedBox.shrink()),
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: navy, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Colors.black12)),
      ),
    ),
    home: const SplashScreen(),
  );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  late final Animation<double> scale = CurvedAnimation(parent: controller, curve: Curves.easeOutBack);
  @override void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () { if (mounted) { final signedIn = SupabaseConfig.isConfigured && Supabase.instance.client.auth.currentSession != null; Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => signedIn ? const MainNavigation() : const LanguageScreen())); } });
  }
  @override void dispose() { controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    body: Container(width: double.infinity, decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, blue, Color(0xFF061329)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        ScaleTransition(scale: scale, child: Container(margin: const EdgeInsets.symmetric(horizontal: 32), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: gold.withOpacity(.2), blurRadius: 28)]), child: Image.asset('assets/sanskrit_network_logo.png'))),
        const SizedBox(height: 24),
        const Text('संस्कृत व्यावसायिक मंच', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8), const Text('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 16)),
        const SizedBox(height: 30), const CircularProgressIndicator(color: gold),
      ])),
    ),
  );
}

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override State<LanguageScreen> createState() => _LanguageScreenState();
}
class _LanguageScreenState extends State<LanguageScreen> {
  String selected = appLanguage.value;
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 22), Center(child: Image.asset('assets/sanskrit_network_logo.png', height: 185)),
      const SizedBox(height: 24), Text(selected == 'English' ? 'Choose your language' : selected == 'हिन्दी' ? 'अपनी भाषा चुनें' : 'भाषां चिनुत', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 5), Text(tr('Choose your preferred language'), style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 20),
      ...['संस्कृतम्', 'हिन्दी', 'English'].map((language) => Padding(padding: const EdgeInsets.only(bottom: 11), child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: selected == language ? gold : Colors.black12, width: selected == language ? 2 : 1)),
        tileColor: selected == language ? navy : Colors.white,
        leading: Icon(selected == language ? Icons.radio_button_checked : Icons.radio_button_off, color: selected == language ? gold : navy),
        title: Text(language, style: TextStyle(color: selected == language ? Colors.white : navy, fontWeight: FontWeight.w600)),
        onTap: () => setState(() => selected = language),
      ))),
      const Spacer(),
      SizedBox(width: double.infinity, height: 52, child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: navy),
        onPressed: () { appLanguage.value = selected; Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())); },
        child: Text(tr('Continue') + '  →', style: TextStyle(fontSize: 17)),
      )),
    ]))),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool register = false;
  bool busy = false;
  String role = 'विद्यार्थी';

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _password.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!SupabaseConfig.isConfigured) {
      _showMessage('Supabase अभी connect नहीं है। फिलहाल Demo Login जारी रहेगा।');
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation()));
      return;
    }
    if (_email.text.trim().isEmpty || _password.text.isEmpty ||
        (register && _name.text.trim().isEmpty)) {
      _showMessage('कृपया सभी जरूरी जानकारी भरें।'); return;
    }
    setState(() => busy = true);
    try {
      if (register) {
        await SupabaseAuthService.instance.signUp(
          name: _name.text, email: _email.text,
          password: _password.text, role: role,
        );
        _showMessage('Account बन गया। Email confirmation enabled हो तो inbox check करें।');
        if (Supabase.instance.client.auth.currentSession != null && mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation()));
        }
      } else {
        await SupabaseAuthService.instance.signIn(email: _email.text, password: _password.text);
        if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation()));
      }
    } on AuthException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Login error: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (!SupabaseConfig.isConfigured) {
      _showMessage('Password reset Supabase connect hone ke baad chalega.'); return;
    }
    if (_email.text.trim().isEmpty) {
      _showMessage('Pehle email address likhein.'); return;
    }
    try {
      await SupabaseAuthService.instance.sendPasswordReset(_email.text);
      _showMessage('Password reset email bhej diya gaya hai.');
    } on AuthException catch (e) { _showMessage(e.message); }
    catch (e) { _showMessage('Reset error: $e'); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sanskrit Network')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const Text('स्वागतम्!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 6), const Text('संस्कृत-जगत के professionals से जुड़ें।'),
      const SizedBox(height: 22),
      SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('Login')), ButtonSegment(value: true, label: Text('Register'))], selected: {register}, onSelectionChanged: (s) => setState(() => register = s.first)),
      const SizedBox(height: 20),
      if (register) ...[
        const Text('अपनी भूमिका चुनें', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 9),
        Wrap(spacing: 7, children: ['विद्यार्थी','शिक्षक','शोधकर्ता','आचार्य','लेखक','अन्य'].map((r) => ChoiceChip(label: Text(r), selected: role == r, onSelected: (_) => setState(() => role = r))).toList()),
        const SizedBox(height: 14),
        TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline))),
        const SizedBox(height: 12),
      ],
      TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.alternate_email))),
      const SizedBox(height: 12),
      TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
      if (!register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: busy ? null : _forgotPassword, child: const Text('Forgot password?'))),
      const SizedBox(height: 16),
      SizedBox(height: 52, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: busy ? null : _submit, child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(register ? 'Create Account' : 'Login'))),
      const SizedBox(height: 12),
      if (!SupabaseConfig.isConfigured)
        const Text('Supabase connection last step mein karenge. Abhi app Demo Mode mein chalega; real account create/login active nahi hai.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
      if (SupabaseConfig.isConfigured)
        const Text('Secure account powered by Supabase Auth.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
    ]),
  );
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override State<MainNavigation> createState() => _MainNavigationState();
}
class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  late final pages = [
    const HomeFeedScreen(),
    const ConnectionsScreen(),
    const ProfessionalProfileScreen(),
    const MessagesScreen(),
    const JobsScreen(),
  ];

  void _openSettings() {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  Widget _drawerItem(IconData icon, String title, int destination) => ListTile(
    leading: Icon(icon, color: navy), title: Text(title, style: const TextStyle(color: navy, fontWeight: FontWeight.w600)),
    selected: index == destination, selectedTileColor: gold.withOpacity(.18),
    onTap: () { setState(() => index = destination); Navigator.pop(context); },
  );

  @override Widget build(BuildContext context) => Scaffold(
    key: mainNavigationScaffoldKey,
    drawer: Drawer(
      backgroundColor: cream,
      child: SafeArea(child: Column(children: [
        Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(20, 22, 20, 20), decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, blue])),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 62, height: 62, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.menu_book_rounded, color: navy, size: 38)),
            const SizedBox(height: 12), const Text('Sanskrit Professional Network', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 3), const Text('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 12)),
          ])),
        const SizedBox(height: 8),
        _drawerItem(Icons.home_outlined, tr('Home Feed'), 0),
        _drawerItem(Icons.people_outline, tr('Connections'), 1),
        _drawerItem(Icons.person_outline, tr('My Profile & Portfolio'), 2),
        _drawerItem(Icons.chat_bubble_outline, tr('Messages'), 3),
        _drawerItem(Icons.work_outline, tr('Jobs & Opportunities'), 4),
        ListTile(
          leading: const Icon(Icons.hub_outlined, color: navy),
          title: const Text('Networking Dashboard', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: const Text('आपकी community activity का overview'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const NetworkingDashboardScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.person_add_alt_1_outlined, color: navy),
          title: const Text('Connection Requests', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: const Text('Received और sent requests manage करें'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionRequestsScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_outlined, color: navy),
          title: const Text('Sanskrit Community Directory', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: const Text('Universities, colleges और institutions खोजें'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const SanskritInstitutionDirectoryScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome, color: navy),
          title: const Text('Sanskrit AI Assistant', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: const Text('व्याकरण • अनुवाद • श्लोक • अध्ययन'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const SanskritAIAssistantScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.bookmark_outline, color: navy),
          title: Text(tr('Saved Posts'), style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedPostsScreen()));
          },
        ),
        const Divider(height: 22),
        ListTile(leading: const Icon(Icons.settings_outlined, color: navy), title: Text(tr('Settings'), style: TextStyle(color: navy, fontWeight: FontWeight.w600)), onTap: _openSettings),
        ListTile(leading: const Icon(Icons.info_outline, color: navy), title: Text(tr('About the Platform'), style: TextStyle(color: navy, fontWeight: FontWeight.w600)), onTap: () {
          Navigator.pop(context);
          showAboutDialog(context: context, applicationName: 'Sanskrit Professional Network', applicationVersion: 'V30 Sanskrit Professional Network', children: const [Text('संस्कृत जगत के विद्यार्थियों, शिक्षकों, शोधकर्ताओं और संस्थानों को जोड़ने का एक मंच।')]);
        }),
        const Spacer(),
        const Padding(padding: EdgeInsets.all(14), child: Text('Version 30 • Sanskrit Professional Network', style: TextStyle(color: Colors.black45, fontSize: 11))),
      ])),
    ),
    body: IndexedStack(index: index, children: pages),
    bottomNavigationBar: NavigationBarTheme(
      data: NavigationBarThemeData(labelTextStyle: MaterialStateProperty.all(const TextStyle(fontSize: 10, fontWeight: FontWeight.w600))),
      child: NavigationBar(
        selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i),
        backgroundColor: Colors.white, indicatorColor: gold.withOpacity(.25),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Connections'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'Messages'),
          NavigationDestination(icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: 'Jobs'),
        ],
      ),
    ),
  );
}


class CommunityEvent {
  final String title, organizer, category, date, location, description;
  CommunityEvent(this.title, this.organizer, this.category, this.date, this.location, this.description);
}

class EventsCompetitionsScreen extends StatefulWidget {
  const EventsCompetitionsScreen({super.key});
  @override State<EventsCompetitionsScreen> createState() => _EventsCompetitionsScreenState();
}

class _EventsCompetitionsScreenState extends State<EventsCompetitionsScreen> {
  String filter = 'सभी';
  final List<CommunityEvent> events = [
    CommunityEvent('राष्ट्रीय संस्कृत संगोष्ठी', 'भारतीय संस्कृत अध्ययन परिषद्', 'सम्मेलन', '15 जनवरी 2027', 'नई दिल्ली / Hybrid', 'संस्कृत भाषा, साहित्य और समकालीन शोध पर विद्वानों का संवाद।'),
    CommunityEvent('संस्कृत सम्भाषण प्रतियोगिता', 'संस्कृत भारती – युवा प्रकोष्ठ', 'प्रतियोगिता', '22 जनवरी 2027', 'Online', 'विद्यालय, महाविद्यालय और सामान्य प्रतिभागियों के लिए खुली प्रतियोगिता।'),
    CommunityEvent('पाण्डुलिपि अध्ययन कार्यशाला', 'शोध एवं पाण्डुलिपि केंद्र', 'कार्यशाला', '02 फरवरी 2027', 'वाराणसी', 'पाण्डुलिपि पढ़ने, लिप्यंतरण और संदर्भ-सूची बनाने का परिचय।'),
    CommunityEvent('गीता पाठ एवं व्याख्यान', 'संस्कृत अध्ययन मंडल', 'व्याख्यान', '10 फरवरी 2027', 'Online', 'भगवद्गीता के चयनित श्लोकों पर सामूहिक पाठ और चर्चा।'),
  ];
  final Set<String> interested = {};
  @override Widget build(BuildContext context) {
    final visible = events.where((e) => filter == 'सभी' || e.category == filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Events & Competitions', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('संस्कृत जगत के कार्यक्रमों से जुड़ें', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)), SizedBox(height: 5), Text('सम्मेलन, संगोष्ठी, कार्यशालाएँ, व्याख्यान और प्रतियोगिताएँ एक ही जगह।', style: TextStyle(color: Colors.white70))])),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: ['सभी', 'सम्मेलन', 'प्रतियोगिता', 'कार्यशाला', 'व्याख्यान'].map((v) => ChoiceChip(label: Text(v), selected: filter == v, selectedColor: gold.withOpacity(.35), onSelected: (_) => setState(() => filter = v))).toList()),
        const SizedBox(height: 12),
        ...visible.map((e) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 11), child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Chip(label: Text(e.category), backgroundColor: gold.withOpacity(.20)), const Spacer(), const Icon(Icons.event, color: navy, size: 18), const SizedBox(width: 5), Text(e.date, style: const TextStyle(fontSize: 11, color: navy, fontWeight: FontWeight.w600))]),
          Text(e.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 4), Text(e.organizer, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 8), Text(e.description),
          const SizedBox(height: 8), Row(children: [const Icon(Icons.location_on_outlined, size: 16, color: blue), const SizedBox(width: 4), Expanded(child: Text(e.location, style: const TextStyle(fontSize: 12, color: Colors.black54))), FilledButton.tonal(onPressed: () => setState(() { if (interested.contains(e.title)) { interested.remove(e.title); } else { interested.add(e.title); } }), child: Text(interested.contains(e.title) ? 'Interested ✓' : 'I’m Interested'))]),
        ])))),
        const Padding(padding: EdgeInsets.only(top: 6), child: Text('नोट: ये नमूना कार्यक्रम हैं। वास्तविक आयोजनों, पंजीकरण और अपडेट के लिए backend/event publisher integration आवश्यक होगा।', style: TextStyle(fontSize: 11, color: Colors.black54))),
      ]),
    );
  }
}

class SanskritAIAssistantScreen extends StatefulWidget {
  const SanskritAIAssistantScreen({super.key});
  @override State<SanskritAIAssistantScreen> createState() => _SanskritAIAssistantScreenState();
}

class _SanskritAIAssistantScreenState extends State<SanskritAIAssistantScreen> {
  final TextEditingController input = TextEditingController();
  final List<Map<String, String>> conversation = [];
  bool busy = false;
  final List<String> prompts = ['“विद्या ददाति विनयम्” का अर्थ बताइए', 'राम शब्द का प्रथमा विभक्ति रूप बताइए', '“नमस्ते” का संस्कृत में प्रयोग समझाइए', 'इस वाक्य का हिन्दी में अनुवाद करें'];
  String _answer(String q) {
    final t = q.toLowerCase();
    if (t.contains('विद्या ददाति विनयम्') || t.contains('vidya dadati')) return 'अर्थ: विद्या विनय प्रदान करती है।\nभावार्थ: सच्चा ज्ञान व्यक्ति में नम्रता और शिष्टता विकसित करता है।\nयह एक प्रसिद्ध संस्कृत सूक्ति है।';
    if (t.contains('राम') && (t.contains('विभक्ति') || t.contains('रूप'))) return 'राम शब्द (अकारान्त पुल्लिङ्ग) के प्रथमा रूप:\nएकवचन — रामः\nद्विवचन — रामौ\nबहुवचन — रामाः';
    if (t.contains('नमस्ते')) return '“नमस्ते” अभिवादन का शब्द है। इसका भाव है — आपको नमस्कार। संस्कृत में यह सम्मानपूर्वक अभिवादन के लिए प्रयुक्त होता है।';
    if (t.contains('अनुवाद') || t.contains('translate')) return 'कृपया वह पूरा वाक्य साझा करें जिसका अनुवाद चाहिए। मैं इस preview में सीमित उदाहरणों के आधार पर सहायता कर सकता हूँ।';
    if (t.contains('व्याकरण') || t.contains('grammar')) return 'संस्कृत व्याकरण में वर्ण, सन्धि, समास, शब्दरूप, धातुरूप, कारक और वाक्यरचना जैसे प्रमुख विषय आते हैं। अपना विशिष्ट प्रश्न लिखें।';
    if (t.contains('श्लोक') || t.contains('shlok')) return 'श्लोक का पाठ या प्रारम्भिक शब्द भेजें। मैं उपलब्ध उदाहरणों के आधार पर अर्थ और भावार्थ समझाने का प्रयास करूँगा।';
    return 'आपका प्रश्न प्राप्त हुआ। यह Sanskrit AI Assistant का प्रारम्भिक preview है; अभी वास्तविक AI model/API connect नहीं है, इसलिए हर प्रश्न का विश्वसनीय उत्तर देना संभव नहीं। कृपया संस्कृत व्याकरण, शब्दरूप, श्लोक-अर्थ या अनुवाद से जुड़ा कोई छोटा उदाहरण पूछें।';
  }
  void send([String? suggested]) {
    final q = (suggested ?? input.text).trim();
    if (q.isEmpty || busy) return;
    setState(() { busy = true; conversation.add({'role':'user','text':q}); input.clear(); });
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() { conversation.add({'role':'assistant','text':_answer(q)}); busy = false; });
    });
  }
  @override void dispose() { input.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sanskrit AI Assistant', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(tooltip: 'Clear chat', onPressed: () => setState(() => conversation.clear()), icon: const Icon(Icons.delete_outline))]),
    body: Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(14, 8, 14, 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)), child: const Row(children: [Icon(Icons.auto_awesome, color: gold, size: 30), SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('संस्कृत ज्ञान सहायक', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)), Text('व्याकरण • शब्दार्थ • श्लोक • अनुवाद', style: TextStyle(color: Colors.white70, fontSize: 12))]))])),
      if (conversation.isEmpty) Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [const Text('नमस्कार! आज आप क्या जानना चाहते हैं?', style: TextStyle(color: navy, fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 7), const Text('नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।'), const SizedBox(height: 16), ...prompts.map((p) => Card(color: Colors.white, child: ListTile(leading: const Icon(Icons.lightbulb_outline, color: navy), title: Text(p, style: const TextStyle(fontSize: 13)), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: () => send(p))))]))
      else Expanded(child: ListView.builder(padding: const EdgeInsets.all(14), itemCount: conversation.length + (busy ? 1 : 0), itemBuilder: (context, i) { if (i == conversation.length) return const Padding(padding: EdgeInsets.all(12), child: Align(alignment: Alignment.centerLeft, child: CircularProgressIndicator())); final m = conversation[i]; final mine = m['role'] == 'user'; return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(constraints: const BoxConstraints(maxWidth: 310), margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: mine ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: mine ? null : Border.all(color: Colors.black12)), child: Text(m['text']!, style: TextStyle(color: mine ? Colors.white : navy, height: 1.4)))); })),
      Container(padding: EdgeInsets.fromLTRB(12, 9, 12, MediaQuery.of(context).padding.bottom + 10), color: Colors.white, child: Row(children: [Expanded(child: TextField(controller: input, minLines: 1, maxLines: 4, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'अपना संस्कृत प्रश्न लिखें...', contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)))), const SizedBox(width: 8), IconButton.filled(onPressed: busy ? null : () => send(), style: IconButton.styleFrom(backgroundColor: navy, foregroundColor: gold), icon: const Icon(Icons.send))])),
      const Padding(padding: EdgeInsets.fromLTRB(14, 0, 14, 8), child: Text('Preview mode: अभी वास्तविक AI सेवा connect नहीं है। उत्तर सीमित demo examples पर आधारित हैं; शास्त्रीय/शैक्षणिक उपयोग से पहले स्रोत से जाँचें।', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.black54))),
    ]),
  );
}

class DemoChat {
  final String name, role;
  String lastMessage, time;
  final int unread;
  final Color avatarColor;
  /// Demo-only presence state; real presence requires the connected backend.
  final bool isOnline;
  final List<ChatMessage> messages = [];
  DemoChat(this.name, this.role, this.lastMessage, this.time, this.unread, this.avatarColor, {this.isOnline = false});
}

class ChatMessage {
  String text;
  final String time;
  final bool mine;
  /// Demo receipt states: false/false = sent, true/false = delivered, true/true = read.
  bool delivered;
  bool read;
  bool deletedForEveryone;
  String? replyTo;
  ChatMessage(this.text, this.time, this.mine,
      {this.delivered = false, this.read = false,
      this.deletedForEveryone = false, this.replyTo});
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  String query = '';
  final chats = _repositoryList<DemoChat>(AppRepositories.instance.chats, [
    DemoChat('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक • BHU', 'शोधपत्र का संदर्भ भेज रही हूँ।', '10:42', 2, const Color(0xFF315A86), isOnline: true),
    DemoChat('आदित्य मिश्रा', 'शोधार्थी • दिल्ली विश्वविद्यालय', 'धन्यवाद! बहुत उपयोगी जानकारी है।', '09:18', 0, const Color(0xFF8A5A36), isOnline: true),
    DemoChat('प्रो. मीरा नायर', 'प्राध्यापक • केन्द्रीय संस्कृत विश्वविद्यालय', 'कल की संगोष्ठी के विषय में...', 'कल', 1, const Color(0xFF6B568D), isOnline: false),
    DemoChat('आचार्य विवेक शास्त्री', 'आचार्य • हरिद्वार', 'ॐ नमः। कक्षा का समय निश्चित है।', 'सोम', 0, const Color(0xFF47745B), isOnline: true),
    DemoChat('काव्या जोशी', 'अनुवादक एवं लेखिका', 'आपका अनुवाद बहुत अच्छा लगा।', 'रवि', 0, const Color(0xFF9A5872), isOnline: false),
    DemoChat('डॉ. स्नेहा रेड्डी', 'सहायक प्राध्यापक • हैदराबाद', 'कार्यशाला की रूपरेखा भेज दी है।', 'सोम', 1, const Color(0xFF477A8A), isOnline: true),
    DemoChat('राघव त्रिपाठी', 'विद्यार्थी • वाराणसी', 'क्या आप व्याकरण की पुस्तक सुझा सकते हैं?', 'रवि', 0, const Color(0xFF8A7440), isOnline: false),
    DemoChat('भारतीय संस्कृत शोध परिषद्', 'शोध संस्था', 'आपका पेपर प्राप्त हुआ।', 'शुक्र', 0, const Color(0xFF596B85), isOnline: false),
  ]);

  @override Widget build(BuildContext context) {
    final visible = chats.where((c) => '${c.name} ${c.role}'.toLowerCase().contains(query.toLowerCase())).toList();
    final unreadTotal = chats.fold<int>(0, (sum, c) => sum + c.unread);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'Menu', onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
        title: const Text('सन्देशाः', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(padding: const EdgeInsets.only(right: 16), child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: gold.withOpacity(.25), borderRadius: BorderRadius.circular(18)),
              child: Text('$unreadTotal unread', style: const TextStyle(color: navy, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          )),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 6, 15, 12),
          child: TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(hintText: 'बातचीत या व्यक्ति खोजें...', prefixIcon: Icon(Icons.search)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
          child: Row(children: [
            const Expanded(child: Text('हाल की बातचीत', style: TextStyle(color: navy, fontSize: 17, fontWeight: FontWeight.bold))),
            Text('${visible.length} chats', style: const TextStyle(color: Colors.black45, fontSize: 12)),
          ]),
        ),
        Expanded(child: visible.isEmpty
          ? const Center(child: Text('कोई बातचीत नहीं मिली।'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
              itemBuilder: (context, index) {
                final chat = visible[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  leading: GestureDetector(
                    onTap: () => _openPublicProfileFromAnywhere(context, name: chat.name, role: chat.role),
                    child: Stack(clipBehavior: Clip.none, children: [
                      CircleAvatar(radius: 26, backgroundColor: chat.avatarColor, child: Text(chat.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold))),
                      if (chat.isOnline) Positioned(right: -1, bottom: -1, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: const Color(0xFF22C55E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
                    ]),
                  ),
                  title: InkWell(
                    onTap: () => _openPublicProfileFromAnywhere(context, name: chat.name, role: chat.role),
                    child: Text(chat.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
                  ),
                  subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(chat.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: chat.unread > 0 ? navy : Colors.black54, fontWeight: chat.unread > 0 ? FontWeight.w600 : FontWeight.normal))),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(chat.time, style: const TextStyle(fontSize: 11, color: Colors.black45)),
                    const SizedBox(height: 6),
                    if (chat.unread > 0) Container(width: 20, height: 20, alignment: Alignment.center, decoration: const BoxDecoration(color: navy, shape: BoxShape.circle), child: Text('${chat.unread}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                  ]),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DemoChatScreen(chat: chat))),
                );
              },
            )),
      ]),
    );
  }
}

class DemoChatScreen extends StatefulWidget {
  final DemoChat chat;
  const DemoChatScreen({super.key, required this.chat});
  @override State<DemoChatScreen> createState() => _DemoChatScreenState();
}

class _DemoChatScreenState extends State<DemoChatScreen> {
  final controller = TextEditingController();
  final scrollController = ScrollController();
  late final List<ChatMessage> messages;
  ChatMessage? replyingTo;
  ChatMessage? editingMessage;

  @override void initState() {
    super.initState();
    if (widget.chat.messages.isEmpty) {
      widget.chat.messages.addAll([
        ChatMessage('नमस्ते! संस्कृत शोध मंच पर आपका स्वागत है।', '10:30', false),
        ChatMessage('नमस्ते। मैं आपके शोधकार्य के बारे में जानना चाहता/चाहती हूँ।', '10:33', true),
        ChatMessage(widget.chat.lastMessage, widget.chat.time, false),
      ]);
    }
    messages = widget.chat.messages;
  }

  @override void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    final sentAt = TimeOfDay.now().format(context);
    final outgoing = ChatMessage(text, sentAt, true, replyTo: replyingTo?.text);
    setState(() {
      if (editingMessage != null) {
        editingMessage!.text = text;
        editingMessage = null;
      } else {
        messages.add(outgoing);
      }
      replyingTo = null;
      widget.chat.lastMessage = text;
      widget.chat.time = sentAt;
      _recordDemoNotification('नया संदेश', '${widget.chat.name} के साथ बातचीत में संदेश भेजा।', 'message');
      controller.clear();
    });
    // Simulated receipts for the demo. Supabase realtime will replace these timers later.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted || !messages.contains(outgoing)) return;
      setState(() => outgoing.delivered = true);
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted || !messages.contains(outgoing)) return;
      setState(() { outgoing.delivered = true; outgoing.read = true; });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _showMessageActions(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          if (message.mine && !message.deletedForEveryone)
            ListTile(leading: const Icon(Icons.edit_outlined, color: navy), title: Text(tr('Edit message')), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { editingMessage = message; replyingTo = null; controller.text = message.text; });
            }),
          if (!message.deletedForEveryone)
            ListTile(leading: const Icon(Icons.reply, color: navy), title: Text(tr('Reply')), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { replyingTo = message; editingMessage = null; });
            }),
          ListTile(leading: const Icon(Icons.delete_outline, color: Colors.deepOrange), title: Text(tr('Delete for me')), onTap: () {
            Navigator.pop(sheetContext);
            setState(() {
              messages.remove(message);
              if (messages.isEmpty) { widget.chat.lastMessage = ''; }
              else { widget.chat.lastMessage = messages.last.text; }
            });
          }),
          if (message.mine && !message.deletedForEveryone)
            ListTile(leading: const Icon(Icons.delete_forever_outlined, color: Colors.red), title: Text(tr('Delete for everyone')), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { message.text = 'यह संदेश हटा दिया गया'; message.deletedForEveryone = true; message.replyTo = null; });
            }),
          ListTile(leading: const Icon(Icons.close), title: Text(tr('Cancel')), onTap: () => Navigator.pop(sheetContext)),
        ]),
      ),
    );
  }

  void _showEmojiPicker() {
    const emojiGroups = <String, List<String>>{
      'हास्य / Funny': ['😂','🤣','😄','😜','🤭','😎','🙃','🤓'],
      'प्रेम / Love': ['❤️','😍','🥰','😘','💕','💐','🌹','💖'],
      'प्रसन्नता / Happy': ['😊','😁','😇','🎉','✨','🌞','🙌','🥳'],
      'दुःख / Sad': ['😢','😭','🥺','😔','💔','🫂'],
      'भक्ति / Devotion': ['🙏','🕉️','🔱','🪔','📿','🌺','ॐ'],
      'ज्ञान / Study': ['📚','📖','🧠','✍️','🎓','🔍','🪷'],
      'आश्चर्य / Surprise': ['😮','🤔','😲','🤯','🙄','😱'],
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .55,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: emojiGroups.entries.map((group) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(group.key, style: const TextStyle(color: navy, fontWeight: FontWeight.bold))),
                Wrap(spacing: 8, runSpacing: 8, children: group.value.map((emoji) => InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () { controller.text += emoji; controller.selection = TextSelection.collapsed(offset: controller.text.length); Navigator.pop(sheetContext); },
                  child: Padding(padding: const EdgeInsets.all(8), child: Text(emoji, style: const TextStyle(fontSize: 27))),
                )).toList()),
              ],
            )).toList(),
          ),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openPublicProfileFromAnywhere(context, name: widget.chat.name, role: widget.chat.role),
        child: Row(children: [
          Stack(clipBehavior: Clip.none, children: [
            CircleAvatar(backgroundColor: widget.chat.avatarColor, child: Text(widget.chat.name.substring(0, 1), style: const TextStyle(color: Colors.white))),
            if (widget.chat.isOnline) Positioned(right: -1, bottom: -1, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: const Color(0xFF22C55E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
          ]),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.chat.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
            Row(children: [
              if (widget.chat.isOnline) Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle)),
              if (widget.chat.isOnline) const SizedBox(width: 4),
              Flexible(child: Text(widget.chat.isOnline ? 'Online' : widget.chat.role, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: widget.chat.isOnline ? const Color(0xFF16A34A) : Colors.black54, fontWeight: widget.chat.isOnline ? FontWeight.w600 : FontWeight.normal))),
            ]),
          ])),
        ]),
      ),
    ),
    body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), color: gold.withOpacity(.15), child: const Text('यह demo बातचीत है • संदेश केवल इसी डिवाइस सत्र में दिखेंगे', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: navy))),
      Expanded(child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(14),
        itemCount: messages.length,
        itemBuilder: (context, index) {
          final m = messages[index];
          return GestureDetector(
            onLongPress: () => _showMessageActions(m),
            child: Align(
              alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
                decoration: BoxDecoration(
                  color: m.mine ? navy : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(15), topRight: const Radius.circular(15),
                    bottomLeft: Radius.circular(m.mine ? 15 : 3), bottomRight: Radius.circular(m.mine ? 3 : 15),
                  ),
                  border: m.mine ? null : Border.all(color: Colors.black12),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (m.replyTo != null && !m.deletedForEveryone)
                    Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 6), padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: m.mine ? Colors.white.withOpacity(.12) : gold.withOpacity(.18), borderRadius: BorderRadius.circular(7)), child: Text('↪ ${m.replyTo}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: m.mine ? Colors.white70 : navy, fontSize: 11))),
                  Align(alignment: Alignment.centerLeft, child: Text(m.text, style: TextStyle(color: m.mine ? (m.deletedForEveryone ? Colors.white60 : Colors.white) : (m.deletedForEveryone ? Colors.black38 : navy), fontSize: 14, fontStyle: m.deletedForEveryone ? FontStyle.italic : FontStyle.normal))),
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (m.mine && !m.deletedForEveryone) Padding(padding: const EdgeInsets.only(right: 4), child: Text(tr('Long press for options'), style: const TextStyle(color: Colors.white38, fontSize: 8))),
                    Text(m.time, style: TextStyle(color: m.mine ? Colors.white60 : Colors.black38, fontSize: 9)),
                    if (m.mine && !m.deletedForEveryone) ...[
                      const SizedBox(width: 4),
                      Icon(m.read || m.delivered ? Icons.done_all_rounded : Icons.done_rounded, size: 14,
                        color: m.read ? const Color(0xFF69D5FF) : (m.delivered ? Colors.white70 : Colors.white54)),
                    ],
                  ]),
                ]),
              ),
            ),
          );
        },
      )),
      if (replyingTo != null || editingMessage != null)
        Container(color: gold.withOpacity(.18), padding: const EdgeInsets.fromLTRB(14, 7, 6, 7), child: Row(children: [
          Expanded(child: Text(editingMessage != null ? 'Editing: ${editingMessage!.text}' : 'Replying: ${replyingTo!.text}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w600))),
          IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() { replyingTo = null; editingMessage = null; controller.clear(); }), icon: const Icon(Icons.close, size: 18, color: navy)),
        ])),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
        child: Row(children: [
          IconButton(
            tooltip: 'Demo attachment',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (sheetContext) => SafeArea(child: Wrap(children: [
                  ListTile(leading: const Icon(Icons.image, color: blue), title: const Text('Photo भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('🖼️ Photo attachment (Demo)', TimeOfDay.now().format(context), true))); }),
                  ListTile(leading: const Icon(Icons.videocam, color: blue), title: const Text('Video भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('🎬 Video attachment (Demo)', TimeOfDay.now().format(context), true))); }),
                  ListTile(leading: const Icon(Icons.insert_drive_file, color: blue), title: const Text('Document भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('📎 Document attachment (Demo)', TimeOfDay.now().format(context), true))); }),
                ])),
              );
            },
            icon: const Icon(Icons.add_circle_outline, color: navy),
          ),
          Expanded(child: TextField(
            controller: controller,
            minLines: 1, maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => sendMessage(),
            decoration: InputDecoration(
              hintText: 'सन्देश लिखें...',
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              suffixIcon: IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined),
                onPressed: _showEmojiPicker,
              ),
            ),
          )),
          const SizedBox(width: 7),
          CircleAvatar(radius: 23, backgroundColor: navy, child: IconButton(onPressed: sendMessage, icon: const Icon(Icons.send_rounded, color: gold, size: 20))),
        ]),
      )),
    ]),
  );
}

class NetworkPerson {
  final String name, role, institution, expertise, location;
  /// Demo-only category. Empty means no verified badge.
  final String badgeType;
  bool connected;
  bool following;
  bool followsMe;
  NetworkPerson(this.name, this.role, this.institution, this.expertise, this.location,
      {this.badgeType = '', this.connected = false, this.following = false, this.followsMe = false});
}

/// Opens a public profile from any feature using the shared demo directory.
/// If the person is not yet in the directory, a lightweight demo profile is created.
void _openPublicProfileFromAnywhere(
  BuildContext context, {
  required String name,
  required String role,
  String institution = '',
  String expertise = '',
  String location = '',
}) {
  final directory = _repositoryList<NetworkPerson>(
    AppRepositories.instance.connections,
    [
      NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', badgeType: VerifiedBadgeStyle.academic, connected: true, following: true, followsMe: true),
      NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली', badgeType: VerifiedBadgeStyle.phd, connected: true, followsMe: true),
      NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली', badgeType: VerifiedBadgeStyle.academic, following: true, followsMe: true),
      NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
      NetworkPerson('काव्या जोशी', 'अनुवादक एवं लेखिका', 'स्वतंत्र शोधकर्ता', 'अनुवाद • संस्कृत कम्प्यूटेशन', 'पुणे'),
      NetworkPerson('डॉ. नितिन कुलकर्णी', 'शोधकर्ता', 'राष्ट्रीय संस्कृत संस्थान', 'न्याय दर्शन • पाण्डुलिपि अध्ययन', 'जयपुर', badgeType: VerifiedBadgeStyle.phd),
      NetworkPerson('संस्कृत अध्ययन केंद्र', 'शैक्षणिक संस्था', 'स्वतंत्र संस्था', 'शिक्षा • ऑनलाइन पाठ्यक्रम', 'भारत'),
    ],
  );
  final existing = directory.where((person) => person.name == name).toList();
  final person = existing.isNotEmpty
      ? existing.first
      : NetworkPerson(
          name,
          role,
          institution.isEmpty ? 'संस्कृत प्रोफेशनल नेटवर्क' : institution,
          expertise.isEmpty ? role : expertise,
          location.isEmpty ? 'भारत' : location,
        );
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: person)),
  );
}

class VerifiedBadgeStyle {
  static const authority = 'authority';
  static const academic = 'academic';
  static const phd = 'phd';
  static const student = 'student';

  static Color color(String type) {
    switch (type) {
      case authority: return const Color(0xFFC87918); // orange-gold
      case academic: return const Color(0xFFE3B927); // yellow
      case phd: return const Color(0xFF168C91); // distinct teal for PhD scholars
      case student: return const Color(0xFF8BCB91); // light green
      default: return Colors.grey;
    }
  }

  static IconData icon(String type) {
    switch (type) {
      case authority: return Icons.workspace_premium_rounded;
      case academic: return Icons.school_rounded;
      case phd: return Icons.auto_stories_rounded;
      case student: return Icons.menu_book_rounded;
      default: return Icons.verified_rounded;
    }
  }

  static String label(String type) {
    switch (type) {
      case authority: return 'Distinguished Authority';
      case academic: return 'Verified Academic';
      case phd: return 'Verified PhD Scholar';
      case student: return 'Student Scholar';
      default: return 'Verified';
    }
  }
}

class VerifiedBadge extends StatelessWidget {
  final String type;
  final bool showLabel;
  const VerifiedBadge({super.key, required this.type, this.showLabel = false});

  @override
  Widget build(BuildContext context) {
    if (type.isEmpty) return const SizedBox.shrink();
    final c = VerifiedBadgeStyle.color(type);
    return Tooltip(
      message: '${VerifiedBadgeStyle.label(type)} • Demo badge',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: showLabel ? 9 : 5, vertical: showLabel ? 6 : 4),
        decoration: BoxDecoration(
          color: c.withOpacity(.16),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: c, width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(VerifiedBadgeStyle.icon(type), size: showLabel ? 16 : 17, color: c),
          const SizedBox(width: 2),
          Icon(Icons.check_circle, size: showLabel ? 13 : 12, color: c),
          if (showLabel) ...[
            const SizedBox(width: 5),
            Text(VerifiedBadgeStyle.label(type), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
          ],
        ]),
      ),
    );
  }
}

class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key});
  @override State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  int tab = 0;
  String query = '';
  final people = _repositoryList<NetworkPerson>(AppRepositories.instance.connections, [
    NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', badgeType: VerifiedBadgeStyle.academic, connected: true, following: true, followsMe: true),
    NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली', badgeType: VerifiedBadgeStyle.phd, connected: true, followsMe: true),
    NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली', badgeType: VerifiedBadgeStyle.academic, following: true, followsMe: true),
    NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
    NetworkPerson('काव्या जोशी', 'अनुवादक एवं लेखिका', 'स्वतंत्र शोधकर्ता', 'अनुवाद • संस्कृत कम्प्यूटेशन', 'पुणे'),
    NetworkPerson('डॉ. नितिन कुलकर्णी', 'शोधकर्ता', 'राष्ट्रीय संस्कृत संस्थान', 'न्याय दर्शन • पाण्डुलिपि अध्ययन', 'जयपुर', badgeType: VerifiedBadgeStyle.phd),
    NetworkPerson('संस्कृत अध्ययन केंद्र', 'शैक्षणिक संस्था', 'स्वतंत्र संस्था', 'शिक्षा • ऑनलाइन पाठ्यक्रम', 'भारत'),
  ]);
  List<NetworkPerson> get filtered {
    final q = query.trim().toLowerCase();
    final list = people.where((p) {
      final matches = q.isEmpty || '${p.name} ${p.role} ${p.institution} ${p.expertise} ${p.location}'.toLowerCase().contains(q);
      if (!matches) return false;
      if (tab == 1) return p.connected;
      if (tab == 2) return p.followsMe;
      if (tab == 3) return p.following;
      if (tab == 4) return !p.connected;
      return true;
    }).toList();
    return list;
  }
  @override Widget build(BuildContext context) {
    final counts = [people.length, people.where((p) => p.connected).length, people.where((p) => p.followsMe).length, people.where((p) => p.following).length, people.where((p) => !p.connected).length];
    final labels = ['सभी', 'सम्बन्ध', 'Followers', 'Following', 'सुझाव'];
    return Scaffold(
      appBar: AppBar(leading: IconButton(tooltip: 'Menu', onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)), title: const Text('सम्बन्धाः एवं नेटवर्क', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => setState(() { tab = 4; query = ''; }), icon: const Icon(Icons.person_add_alt_1_outlined))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(15, 8, 15, 12), child: TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(hintText: 'नाम, संस्था या विशेषज्ञता खोजें...', prefixIcon: Icon(Icons.search), suffixIcon: Icon(Icons.tune)),
        )),
        SizedBox(height: 92, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: List.generate(5, (i) => GestureDetector(
          onTap: () => setState(() => tab = i),
          child: Container(width: 112, margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: tab == i ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: tab == i ? gold : Colors.black12)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${counts[i]}', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: tab == i ? gold : navy)), Text(labels[i], style: TextStyle(fontSize: 12, color: tab == i ? Colors.white : navy, fontWeight: FontWeight.w600))]))
        )))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 8), child: Row(children: [Expanded(child: Text(['संस्कृत समुदाय', 'आपके सम्बन्ध', 'आपके अनुयायी', 'जिन्हें आप Follow करते हैं', 'आपके लिए सुझाव'][tab], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy))), Text('${filtered.length} परिणाम', style: const TextStyle(color: Colors.black54, fontSize: 12))])),
        Expanded(child: filtered.isEmpty ? const Center(child: Text('कोई परिणाम नहीं मिला। खोज बदलकर देखें।')) : ListView.builder(padding: const EdgeInsets.fromLTRB(13, 0, 13, 16), itemCount: filtered.length, itemBuilder: (context, i) => _personCard(filtered[i]))),
      ]),
    );
  }
  void _openMemberProfile(NetworkPerson p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: p)));
  }

  Widget _personCard(NetworkPerson p) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        onTap: () => _openMemberProfile(p),
        child: CircleAvatar(radius: 25, backgroundColor: navy, child: Text(p.name.substring(0, 1), style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 20))),
      ),
      const SizedBox(width: 11),
      Expanded(child: InkWell(
        onTap: () => _openMemberProfile(p),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Flexible(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 15))), if (p.badgeType.isNotEmpty) ...[const SizedBox(width: 5), VerifiedBadge(type: p.badgeType)]]), Text(p.role, style: const TextStyle(color: Colors.black87, fontSize: 13)), const SizedBox(height: 3), Text(p.institution, style: const TextStyle(color: Colors.black54, fontSize: 12)), Text(p.location, style: const TextStyle(color: Colors.black45, fontSize: 11))]),
      )),
      const Icon(Icons.more_horiz, color: Colors.black45)
    ]),
    const SizedBox(height: 9), Row(children: [const Icon(Icons.auto_awesome_outlined, size: 15, color: blue), const SizedBox(width: 6), Expanded(child: Text(p.expertise, style: const TextStyle(fontSize: 12, color: blue))) ]),
    const Divider(height: 20), Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => setState(() { p.following = !p.following; _recordDemoNotification(p.following ? 'Following' : 'Unfollowed', '${p.name} के साथ आपकी following स्थिति बदली।', 'connection'); }), icon: Icon(p.following ? Icons.check : Icons.add, size: 17), label: Text(p.following ? 'Following' : 'Follow'), style: OutlinedButton.styleFrom(foregroundColor: navy))), const SizedBox(width: 9), Expanded(child: FilledButton.icon(onPressed: () => setState(() { p.connected = !p.connected; _recordDemoNotification(p.connected ? 'Connection added' : 'Connection removed', '${p.name} के साथ connection स्थिति बदली।', 'connection'); }), icon: Icon(p.connected ? Icons.check : Icons.person_add_alt_1, size: 17), label: Text(p.connected ? 'Connected' : 'Connect'), style: FilledButton.styleFrom(backgroundColor: navy)))])
  ])));
}


class ProfessionalSearchScreen extends StatefulWidget {
  const ProfessionalSearchScreen({super.key});
  @override State<ProfessionalSearchScreen> createState() => _ProfessionalSearchScreenState();
}

class _ProfessionalSearchScreenState extends State<ProfessionalSearchScreen> {
  final TextEditingController searchController = TextEditingController();
  String category = 'सभी';
  String roleFilter = 'सभी भूमिकाएँ';
  String locationFilter = 'सभी स्थान';
  String institutionFilter = 'सभी संस्थाएँ';

  final List<NetworkPerson> directory = [
    NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', badgeType: VerifiedBadgeStyle.academic, connected: true),
    NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली'),
    NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली'),
    NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
    NetworkPerson('काव्या जोशी', 'अनुवादक एवं लेखिका', 'स्वतंत्र शोधकर्ता', 'अनुवाद • संस्कृत कम्प्यूटेशन', 'पुणे'),
    NetworkPerson('डॉ. नितिन कुलकर्णी', 'शोधकर्ता', 'राष्ट्रीय संस्कृत संस्थान', 'न्याय दर्शन • पाण्डुलिपि अध्ययन', 'जयपुर', badgeType: VerifiedBadgeStyle.phd),
    NetworkPerson('संस्कृत अध्ययन केंद्र', 'शैक्षणिक संस्था', 'स्वतंत्र संस्था', 'शिक्षा • ऑनलाइन पाठ्यक्रम', 'भारत'),
    NetworkPerson('राघव त्रिपाठी', 'विद्यार्थी', 'सम्पूर्णानन्द संस्कृत विश्वविद्यालय', 'ज्योतिष • धर्मशास्त्र', 'वाराणसी', badgeType: VerifiedBadgeStyle.student),
    NetworkPerson('प्रो. शालिनी वर्मा', 'विभागाध्यक्ष', 'राजस्थान संस्कृत विश्वविद्यालय', 'मीमांसा • वेद अध्ययन', 'जयपुर', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('माधव शुक्ल', 'कवि एवं लेखक', 'स्वतंत्र लेखक', 'संस्कृत काव्य • रचनात्मक लेखन', 'लखनऊ'),
    NetworkPerson('डॉ. स्नेहा रेड्डी', 'सहायक प्राध्यापक', 'उस्मानिया विश्वविद्यालय', 'संस्कृत नाटक • साहित्य', 'हैदराबाद'),
    NetworkPerson('भारतीय संस्कृत शोध परिषद्', 'शोध संस्था', 'राष्ट्रीय संस्था', 'शोध • पाण्डुलिपि • प्रकाशन', 'नई दिल्ली'),
    NetworkPerson('डॉ. राजेश शर्मा', 'कुलपति', 'आदर्श संस्कृत विश्वविद्यालय', 'संस्कृत शिक्षा • विश्वविद्यालय प्रशासन', 'वाराणसी', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('डॉ. मीरा मिश्रा', 'प्रति-कुलपति', 'राष्ट्रीय संस्कृत विश्वविद्यालय', 'शोध नीति • अकादमिक नेतृत्व', 'नई दिल्ली', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('प्रो. अरविंद शुक्ल', 'निदेशक', 'भारतीय शास्त्र अध्ययन संस्थान', 'संस्कृत अनुसन्धान • संस्थान प्रबंधन', 'भोपाल', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('डॉ. सुरेश पाण्डेय', 'कुलसचिव', 'काशी संस्कृत विश्वविद्यालय', 'शैक्षणिक प्रशासन • शासन', 'वाराणसी', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('डॉ. कविता त्रिपाठी', 'विभागाध्यक्ष', 'मध्यभारत संस्कृत विश्वविद्यालय', 'वेद • मीमांसा', 'जयपुर', badgeType: VerifiedBadgeStyle.authority),
    NetworkPerson('डॉ. नीलम जोशी', 'शोधार्थी (PhD)', 'दिल्ली विश्वविद्यालय', 'संस्कृत नाट्यशास्त्र', 'दिल्ली', badgeType: VerifiedBadgeStyle.phd),
    NetworkPerson('अभिषेक वर्मा', 'PhD Research Scholar', 'सम्पूर्णानन्द संस्कृत विश्वविद्यालय', 'पाणिनीय व्याकरण', 'वाराणसी', badgeType: VerifiedBadgeStyle.phd),
    NetworkPerson('सिया शर्मा', 'MA संस्कृत विद्यार्थी', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'संस्कृत साहित्य', 'नई दिल्ली', badgeType: VerifiedBadgeStyle.student),
  ];

  List<NetworkPerson> get results {
    final q = searchController.text.trim().toLowerCase();
    return directory.where((p) {
      final haystack = '${p.name} ${p.role} ${p.institution} ${p.expertise} ${p.location}'.toLowerCase();
      final textMatch = q.isEmpty || haystack.contains(q);
      final roleMatch = roleFilter == 'सभी भूमिकाएँ' || p.role.contains(roleFilter);
      final locationMatch = locationFilter == 'सभी स्थान' || p.location == locationFilter;
      final institutionMatch = institutionFilter == 'सभी संस्थाएँ' || p.institution.contains(institutionFilter);
      final categoryMatch = category == 'सभी' ||
          (category == 'विद्यार्थी' && p.role.contains('विद्यार्थी')) ||
          (category == 'शिक्षक' && (p.role.contains('प्राध्यापक') || p.role.contains('शिक्षक') || p.role.contains('विभागाध्यक्ष'))) ||
          (category == 'शोधकर्ता' && (p.role.contains('शोध') || p.expertise.contains('शोध'))) ||
          (category == 'आचार्य' && p.role.contains('आचार्य')) ||
          (category == 'लेखक' && (p.role.contains('लेखक') || p.role.contains('कवि') || p.role.contains('अनुवादक'))) ||
          (category == 'संस्थाएँ' && (p.role.contains('संस्था') || p.role.contains('परिषद्')));
      return textMatch && roleMatch && locationMatch && institutionMatch && categoryMatch;
    }).toList();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final found = results;
    return Scaffold(
      appBar: AppBar(
        title: const Text('व्यावसायिक अन्वेषणम्', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'फ़िल्टर साफ़ करें',
            onPressed: () => setState(() {
              searchController.clear();
              category = 'सभी';
              roleFilter = 'सभी भूमिकाएँ';
              locationFilter = 'सभी स्थान';
              institutionFilter = 'सभी संस्थाएँ';
            }),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 5, 15, 10),
          child: TextField(
            controller: searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'नाम, विषय, संस्था या स्थान खोजें...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isEmpty ? null : IconButton(
                onPressed: () { searchController.clear(); setState(() {}); },
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: ['सभी', 'विद्यार्थी', 'शिक्षक', 'शोधकर्ता', 'आचार्य', 'लेखक', 'संस्थाएँ'].map((item) =>
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(item),
                  selected: category == item,
                  selectedColor: navy,
                  labelStyle: TextStyle(color: category == item ? gold : navy, fontWeight: FontWeight.w600),
                  onSelected: (_) => setState(() => category = item),
                ),
              ),
            ).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 7, 15, 8),
          child: Row(children: [
            const Icon(Icons.tune, color: blue, size: 19),
            const SizedBox(width: 7),
            const Expanded(child: Text('विस्तृत फ़िल्टर', style: TextStyle(fontWeight: FontWeight.bold, color: navy))),
            Text('${found.length} परिणाम', style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Wrap(spacing: 8, runSpacing: 1, children: [
            _filterMenu<String>(
              value: roleFilter,
              items: ['सभी भूमिकाएँ', 'विद्यार्थी', 'प्राध्यापक', 'शोधकर्ता', 'आचार्य', 'लेखक', 'अनुवादक', 'संस्था'],
              onChanged: (v) => setState(() => roleFilter = v),
            ),
            _filterMenu<String>(
              value: locationFilter,
              items: ['सभी स्थान', 'वाराणसी', 'दिल्ली', 'नई दिल्ली', 'हरिद्वार', 'पुणे', 'जयपुर', 'लखनऊ', 'हैदराबाद'],
              onChanged: (v) => setState(() => locationFilter = v),
            ),
            _filterMenu<String>(
              value: institutionFilter,
              items: ['सभी संस्थाएँ', 'विश्वविद्यालय', 'गुरुकुल', 'संस्थान', 'शोधकर्ता', 'स्वतंत्र'],
              onChanged: (v) => setState(() => institutionFilter = v),
            ),
          ]),
        ),
        const SizedBox(height: 7),
        Expanded(
          child: found.isEmpty
            ? const Center(child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.person_search_outlined, size: 58, color: Colors.black26),
                  SizedBox(height: 12),
                  Text('कोई प्रोफ़ाइल नहीं मिली', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
                  SizedBox(height: 5),
                  Text('खोज शब्द या फ़िल्टर बदलकर पुनः प्रयास करें।', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                ]),
              ))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(13, 4, 13, 18),
                itemCount: found.length,
                itemBuilder: (context, index) => _searchPersonCard(found[index]),
              ),
        ),
      ]),
    );
  }

  Widget _filterMenu<T extends String>({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
  }) => PopupMenuButton<String>(
    onSelected: onChanged,
    itemBuilder: (_) => items.map((item) => PopupMenuItem<String>(value: item, child: Text(item))).toList(),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(value, style: const TextStyle(fontSize: 12, color: navy)),
        const SizedBox(width: 4),
        const Icon(Icons.keyboard_arrow_down, size: 17, color: navy),
      ]),
    ),
  );

  Widget _searchPersonCard(NetworkPerson p) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            onTap: () => _openMemberProfile(p),
            child: CircleAvatar(radius: 25, backgroundColor: navy, child: Text(p.name.substring(0, 1), style: const TextStyle(color: gold, fontSize: 19, fontWeight: FontWeight.bold))),
          ),
          const SizedBox(width: 11),
          Expanded(child: InkWell(
            onTap: () => _openMemberProfile(p),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Flexible(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 15))), if (p.badgeType.isNotEmpty) ...[const SizedBox(width: 5), VerifiedBadge(type: p.badgeType)]]),
              Text(p.role, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 3),
              Text(p.institution, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              Text(p.location, style: const TextStyle(fontSize: 11, color: Colors.black45)),
            ]),
          )),
          IconButton(
            tooltip: 'पूरी प्रोफ़ाइल खोलें',
            onPressed: () => _openMemberProfile(p),
            icon: const Icon(Icons.open_in_new, color: blue),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.auto_awesome_outlined, size: 15, color: blue),
          const SizedBox(width: 6),
          Expanded(child: Text(p.expertise, style: const TextStyle(fontSize: 12, color: blue))),
        ]),
        const Divider(height: 19),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => setState(() { p.following = !p.following; _recordDemoNotification(p.following ? 'Following' : 'Unfollowed', '${p.name} के साथ आपकी following स्थिति बदली।', 'connection'); }),
            icon: Icon(p.following ? Icons.check : Icons.add, size: 17),
            label: Text(p.following ? 'Following' : 'Follow'),
            style: OutlinedButton.styleFrom(foregroundColor: navy),
          )),
          const SizedBox(width: 9),
          Expanded(child: FilledButton.icon(
            onPressed: () => setState(() { p.connected = !p.connected; _recordDemoNotification(p.connected ? 'Connection added' : 'Connection removed', '${p.name} के साथ connection स्थिति बदली।', 'connection'); }),
            icon: Icon(p.connected ? Icons.check : Icons.person_add_alt_1, size: 17),
            label: Text(p.connected ? 'Connected' : 'Connect'),
            style: FilledButton.styleFrom(backgroundColor: navy),
          )),
        ]),
      ]),
    ),
  );

  void _openMemberProfile(NetworkPerson p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: p)));
  }

  void _showDetails(NetworkPerson p) {
    _openMemberProfile(p);
  }


  Widget _detailLine(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(children: [Icon(icon, size: 19, color: blue), const SizedBox(width: 10), Expanded(child: Text(value))]),
  );
}

class DemoPostData {
  final String name, role, tags, mediaType, mediaLabel;
  String text;
  int likes;
  final List<String> comments;
  bool liked;
  bool saved;
  DemoPostData({
    required this.name, required this.role, required this.text, required this.tags,
    this.mediaType = '', this.mediaLabel = '', this.likes = 0, this.liked = false, this.saved = false,
    List<String>? comments,
  }) : comments = comments ?? [];
}

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});
  @override State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  String feedFilter = 'सभी';
  final Set<DemoPostData> _expandedPosts = <DemoPostData>{};
  final List<DemoPostData> posts = _repositoryList<DemoPostData>(AppRepositories.instance.posts, [
    DemoPostData(name: 'डॉ. आर्या शर्मा', role: 'संस्कृत विभाग • सहायक प्राध्यापक',
      text: 'संस्कृत भाषा केवल अतीत की धरोहर नहीं, अपितु भविष्य के ज्ञान-विज्ञान की भी सशक्त आधारशिला है। आइए, संस्कृत के अध्ययन और अनुसंधान को नई पीढ़ी तक पहुँचाएँ।',
      tags: '#संस्कृतम्  #अनुसन्धानम्  #शिक्षा', likes: 28,
      comments: ['बहुत सुंदर विचार!', 'हम भी इस अभियान से जुड़ना चाहेंगे।']),
    DemoPostData(name: 'आदित्य मिश्रा', role: 'शोधार्थी • व्याकरण',
      text: 'पाणिनीय व्याकरण पर अपने नए शोध-कार्य की शुरुआत की है। इस विषय में रुचि रखने वाले विद्वानों से संवाद और सहयोग की अपेक्षा है।',
      tags: '#पाणिनिः  #व्याकरणम्', likes: 16,
      comments: ['शुभकामनाएँ!']),
    DemoPostData(name: 'संस्कृत अध्ययन केंद्र', role: 'शैक्षणिक संस्था',
      text: 'आगामी सप्ताह ऑनलाइन संस्कृत संभाषण कार्यशाला आयोजित की जा रही है। इच्छुक विद्यार्थी एवं शिक्षक आमंत्रित हैं।',
      tags: '#कार्यशाला  #संभाषणम्', mediaType: 'event', mediaLabel: 'ऑनलाइन संस्कृत संभाषण कार्यशाला', likes: 41),
    DemoPostData(name: 'प्रो. मीरा नायर', role: 'प्राध्यापक • वेद एवं दर्शन',
      text: 'आज के व्याख्यान में हमने उपनिषदों में संवाद परंपरा पर चर्चा की। विद्यार्थियों की जिज्ञासाएँ अत्यंत प्रेरक रहीं।',
      tags: '#वेदान्त  #शिक्षण', mediaType: 'photo', mediaLabel: 'कक्षा की झलक', likes: 52),
    DemoPostData(name: 'काव्या जोशी', role: 'अनुवादक एवं लेखिका',
      text: 'नया लेख: संस्कृत साहित्य में प्रकृति-वर्णन। अपने विचार कमेंट में साझा करें।',
      tags: '#साहित्य  #लेखन', mediaType: 'video', mediaLabel: 'संस्कृत साहित्य परिचय • 00:45', likes: 33),
    DemoPostData(name: 'डॉ. नितिन कुलकर्णी', role: 'शोधकर्ता • पाण्डुलिपि अध्ययन',
      text: 'पाण्डुलिपि संरक्षण पर एक सहयोगी शोध समूह बनाया जा रहा है। इच्छुक शोधार्थी संदेश भेजें।',
      tags: '#पाण्डुलिपि  #शोध', likes: 19),
  ]);

  List<DemoPostData> get visiblePosts {
    switch (feedFilter) {
      case 'लेख':
        return posts.where((p) => p.mediaType == 'document' || p.tags.toLowerCase().contains('लेख')).toList();
      case 'कार्यक्रम':
        return posts.where((p) => p.mediaType == 'event').toList();
      case 'वीडियो':
        return posts.where((p) => p.mediaType == 'video').toList();
      case 'फोटो':
        return posts.where((p) => p.mediaType == 'photo').toList();
      default:
        return posts;
    }
  }

  void _openSearch() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfessionalSearchScreen()));

  void _showNotifications() {
    showModalBottomSheet(context: context, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const ListTile(title: Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold, color: navy)), leading: Icon(Icons.notifications_active, color: blue)),
      const Divider(height: 1),
      ..._notificationItems().reversed.map((n) => ListTile(
        leading: CircleAvatar(backgroundColor: gold.withOpacity(.25), child: Icon(
          n.type == 'job' ? Icons.work : n.type == 'connection' ? Icons.person_add_alt_1 : n.type == 'message' ? Icons.message : Icons.notifications, color: navy)),
        title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(n.message),
        trailing: n.isRead ? null : const Icon(Icons.circle, size: 8, color: blue),
        onTap: () { n.isRead = true; (ctx as Element).markNeedsBuild(); },
      )),
      TextButton(onPressed: () { for (final n in _notificationItems()) { n.isRead = true; } Navigator.pop(ctx); }, child: const Text('सभी पढ़े हुए करें')),
    ])));
  }

  void _showCreatePost(String type) {
    final textController = TextEditingController();
    String media = type == 'Photo' ? 'photo' : type == 'Video' ? 'video' : type == 'Event' ? 'event' : '';
    String mediaLabel = media == 'photo' ? 'Demo Photo • संस्कृत अध्ययन' :
      media == 'video' ? 'Demo Video • संस्कृत व्याख्यान 00:30' :
      media == 'event' ? 'Demo Event • संस्कृत संगोष्ठी' : '';
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(builder: (context, modalSetState) => Padding(
        padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(context).viewInsets.bottom + 18),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Expanded(child: Text('नई पोस्ट बनाएँ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy))), IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          const SizedBox(height: 10),
          TextField(controller: textController, autofocus: true, minLines: 3, maxLines: 6,
            decoration: const InputDecoration(hintText: 'आज आप क्या साझा करना चाहेंगे?', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _mediaChoice('Photo', Icons.photo, 'photo', media, (v) => modalSetState(() { media = v; mediaLabel = 'Demo Photo • संस्कृत अध्ययन'; })),
            _mediaChoice('Video', Icons.videocam, 'video', media, (v) => modalSetState(() { media = v; mediaLabel = 'Demo Video • संस्कृत व्याख्यान 00:30'; })),
            _mediaChoice('Event', Icons.event, 'event', media, (v) => modalSetState(() { media = v; mediaLabel = 'Demo Event • संस्कृत संगोष्ठी'; })),
            _mediaChoice('Document', Icons.picture_as_pdf, 'document', media, (v) => modalSetState(() { media = v; mediaLabel = 'Demo Document • Research Paper.pdf'; })),
          ]),
          if (media.isNotEmpty) Container(width: double.infinity, margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(13), border: Border.all(color: gold)),
            child: Row(children: [Icon(media == 'video' ? Icons.play_circle_fill : media == 'photo' ? Icons.image : media == 'event' ? Icons.event : Icons.description, color: blue, size: 30), const SizedBox(width: 10), Expanded(child: Text('$mediaLabel\nयह demo attachment है; असली file upload नहीं होगा।', style: const TextStyle(fontSize: 12, color: navy)))])),
          const SizedBox(height: 15),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: navy),
            icon: const Icon(Icons.send), label: const Text('Share Post'),
            onPressed: () {
              final body = textController.text.trim();
              if (body.isEmpty && media.isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('पोस्ट में कुछ लिखें या attachment चुनें।')));
                return;
              }
              setState(() => posts.insert(0, DemoPostData(
                name: 'आप', role: 'Sanskrit Professional Network सदस्य',
                text: body.isEmpty ? 'मैंने एक नया $media साझा किया है।' : body,
                tags: '#संस्कृतम् #Community', mediaType: media, mediaLabel: mediaLabel, likes: 0,
              )));
              Navigator.pop(sheetContext);
              _recordDemoNotification('नई पोस्ट', 'आपने Feed में नई पोस्ट साझा की।', 'post');
              ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('आपकी पोस्ट Feed में जुड़ गई। (Demo)')));
            },
          )),
        ])),
      )),
    ).whenComplete(textController.dispose);
  }

  Widget _mediaChoice(String label, IconData icon, String value, String selected, ValueChanged<String> onTap) =>
    OutlinedButton.icon(onPressed: () => onTap(value), icon: Icon(icon, size: 18), label: Text(label),
      style: OutlinedButton.styleFrom(foregroundColor: selected == value ? Colors.white : navy,
        backgroundColor: selected == value ? navy : Colors.white));

  void _editPost(DemoPostData post) {
    final controller = TextEditingController(text: post.text);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(tr('Edit Post')),
      content: TextField(controller: controller, minLines: 3, maxLines: 6, decoration: const InputDecoration(hintText: 'पोस्ट अपडेट करें...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          if (controller.text.trim().isNotEmpty) { setState(() { post.text = controller.text.trim(); }); }
          Navigator.pop(ctx);
          _recordDemoNotification('Post updated', 'आपकी पोस्ट अपडेट की गई।', 'post');
        }, child: const Text('Save')),
      ],
    )).whenComplete(controller.dispose);
  }

  void _editComment(DemoPostData post, int index) {
    final current = post.comments[index];
    if (!current.startsWith('आप: ')) return;
    final controller = TextEditingController(text: current.substring(4));
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit comment'),
      content: TextField(controller: controller, autofocus: true, minLines: 1, maxLines: 4),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          final value = controller.text.trim();
          if (value.isNotEmpty) setState(() => post.comments[index] = 'आप: $value');
          Navigator.pop(ctx);
        }, child: const Text('Save')),
      ],
    )).whenComplete(controller.dispose);
  }

  void _deleteComment(DemoPostData post, int index) {
    if (!post.comments[index].startsWith('आप: ')) return;
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete comment?'),
      content: const Text('यह comment आपकी demo feed से हट जाएगा।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          setState(() => post.comments.removeAt(index));
          Navigator.pop(ctx);
        }, child: const Text('Delete')),
      ],
    ));
  }

  void _showTranslationInfo() {
    final language = appLanguage.value;
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Post translation'),
      content: Text('Selected app language: $language. Original post content will remain unchanged. Automatic translation will be enabled after a translation service is connected; this demo build does not generate translated text yet.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ));
  }

  void _comment(DemoPostData post) {
    final c = TextEditingController();
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 18, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Comments'), style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 10),
        if (post.comments.isEmpty) const Text('अभी कोई comment नहीं है। पहले comment करें।'),
        ...List.generate(post.comments.length, (index) {
          final comment = post.comments[index];
          final isMine = comment.startsWith('आप: ');
          return ListTile(
            dense: true,
            leading: const CircleAvatar(child: Icon(Icons.person, size: 17)),
            title: Text(comment),
            trailing: isMine ? PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') _editComment(post, index);
                if (value == 'delete') _deleteComment(post, index);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit comment')),
                PopupMenuItem(value: 'delete', child: Text('Delete comment')),
              ],
            ) : null,
          );
        }),
        TextField(controller: c, decoration: const InputDecoration(hintText: 'अपना comment लिखें...')),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () {
          if (c.text.trim().isNotEmpty) { setState(() => post.comments.add('आप: ${c.text.trim()}')); _recordDemoNotification('नया comment', 'आपकी पोस्ट पर comment जोड़ा गया।', 'comment'); }
          Navigator.pop(ctx);
        }, child: const Text('Comment भेजें'))),
      ]),
    )).whenComplete(c.dispose);
  }

  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(14), children: [
      Row(children: [
        Container(height: 44, width: 44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: IconButton(tooltip: 'Menu', onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu, color: navy))),
        const SizedBox(width: 8),
        Expanded(child: SizedBox(height: 44, child: TextField(readOnly: true, onTap: _openSearch,
          decoration: const InputDecoration(isDense: true, hintText: 'संस्कृत जगत में खोजें...', prefixIcon: Icon(Icons.search))))),
        const SizedBox(width: 8),
        Container(height: 44, width: 44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: IconButton(tooltip: 'Notifications', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())), icon: const Icon(Icons.notifications_none, color: navy))),
      ]),
      const SizedBox(height: 13),
      Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(13), child: Column(children: [
        InkWell(onTap: () => _showCreatePost('Post'), child: const Row(children: [
          CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)),
          SizedBox(width: 10), Expanded(child: Text('आज आप क्या साझा करना चाहेंगे?', style: TextStyle(color: Colors.black54))),
          Icon(Icons.edit_outlined, color: blue),
        ])),
        const Divider(height: 20),
        Wrap(alignment: WrapAlignment.spaceAround, spacing: 8, children: [
          TextButton.icon(onPressed: () => _showCreatePost('Photo'), icon: const Icon(Icons.image_outlined), label: const Text('Photo')),
          TextButton.icon(onPressed: () => _showCreatePost('Video'), icon: const Icon(Icons.videocam_outlined), label: const Text('Video')),
          TextButton.icon(onPressed: () => _showCreatePost('Article'), icon: const Icon(Icons.article_outlined), label: const Text('Article')),
          TextButton.icon(onPressed: () => _showCreatePost('Event'), icon: const Icon(Icons.event_outlined), label: const Text('Event')),
        ]),
      ]))),
      const SizedBox(height: 12),
      const Text('आपके लिए', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 8),
      SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: ['सभी', 'लेख', 'कार्यक्रम', 'वीडियो', 'फोटो'].map((filter) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: feedFilter == filter,
              selectedColor: navy,
              labelStyle: TextStyle(color: feedFilter == filter ? gold : navy, fontWeight: FontWeight.w600),
              onSelected: (_) => setState(() => feedFilter = filter),
            ),
          )).toList(),
        ),
      ),
      const SizedBox(height: 10),
      if (visiblePosts.isEmpty)
        const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: Text('इस श्रेणी में अभी कोई पोस्ट नहीं है।', style: TextStyle(color: Colors.black54))),
        )
      else
        ...visiblePosts.map((post) => _postCard(post)),
      const SizedBox(height: 20),
    ])),
  );

  Widget _postCard(DemoPostData post) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 13),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        GestureDetector(
          onTap: () => _openPublicProfileFromAnywhere(context, name: post.name, role: post.role),
          child: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)),
        ),
        const SizedBox(width: 9),
        Expanded(child: InkWell(
          onTap: () => _openPublicProfileFromAnywhere(context, name: post.name, role: post.role),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(post.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
            Text(post.role, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        )), PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') _editPost(post);
            if (value == 'save') setState(() => post.saved = !post.saved);
            if (value == 'delete') {
              setState(() => posts.remove(post));
              _recordDemoNotification('Post deleted', 'आपकी feed से एक पोस्ट हटाई गई।', 'post');
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit post')),
            PopupMenuItem(value: 'save', child: Text(post.saved ? 'Remove from saved' : 'Save post')),
            const PopupMenuItem(value: 'delete', child: Text('Delete post')),
          ],
        )]),
      const SizedBox(height: 12),
      if (post.text.isNotEmpty) ...[
        Text(post.text, maxLines: _expandedPosts.contains(post) ? null : 4,
          overflow: _expandedPosts.contains(post) ? TextOverflow.visible : TextOverflow.ellipsis,
          style: const TextStyle(height: 1.4)),
        if (post.text.length > 220)
          Align(alignment: Alignment.centerLeft, child: TextButton(
            onPressed: () => setState(() {
              if (_expandedPosts.contains(post)) { _expandedPosts.remove(post); }
              else { _expandedPosts.add(post); }
            }),
            child: Text(_expandedPosts.contains(post) ? 'Show less' : 'Read more'),
          )),
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          onPressed: _showTranslationInfo,
          icon: const Icon(Icons.translate, size: 16),
          label: const Text('Translate post'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
        )),
      ],
      if (post.mediaType.isNotEmpty) _mediaPreview(post),
      const SizedBox(height: 8),
      Text(post.tags, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
      const SizedBox(height: 5),
      Text('${post.likes} likes • ${post.comments.length} comments', style: const TextStyle(fontSize: 11, color: Colors.black54)),
      const Divider(height: 18),
      Row(children: [
        Expanded(child: TextButton.icon(
          onPressed: () => setState(() { post.liked = !post.liked; post.likes += post.liked ? 1 : -1; if (post.liked) _recordDemoNotification('Post liked', 'आपने ${post.name} की पोस्ट पसंद की।', 'like'); }),
          icon: Icon(post.liked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 18, color: post.liked ? blue : Colors.black54),
          label: Text(post.liked ? 'Liked' : 'Like', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        Expanded(child: TextButton.icon(
          onPressed: () => _comment(post),
          icon: const Icon(Icons.mode_comment_outlined, size: 18),
          label: const Text('Comment', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        Expanded(child: TextButton.icon(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post link copied (Demo).'))),
          icon: const Icon(Icons.share_outlined, size: 18),
          label: const Text('Share', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        SizedBox(width: 38, child: IconButton(
          tooltip: post.saved ? 'Saved' : 'Save post',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 40),
          onPressed: () => setState(() => post.saved = !post.saved),
          icon: Icon(post.saved ? Icons.bookmark : Icons.bookmark_border, color: post.saved ? blue : Colors.black54),
        )),
      ]),
    ])));

  Widget _mediaPreview(DemoPostData post) {
    final isVideo = post.mediaType == 'video';
    final isPhoto = post.mediaType == 'photo';
    final icon = isVideo ? Icons.play_circle_fill : post.mediaType == 'event' ? Icons.event : post.mediaType == 'document' ? Icons.picture_as_pdf : Icons.image;
    return Container(height: 155, width: double.infinity, margin: const EdgeInsets.only(top: 11), decoration: BoxDecoration(
      color: isPhoto ? const Color(0xFFE7E1D5) : navy.withOpacity(.08), borderRadius: BorderRadius.circular(13)),
      child: Stack(alignment: Alignment.center, children: [
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 42, color: isVideo ? navy : blue),
          const SizedBox(height: 7),
          Text(post.mediaLabel, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)),
          const Text('Demo media preview', style: TextStyle(fontSize: 10, color: Colors.black54)),
        ]),
        if (isVideo) Positioned(right: 10, bottom: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(8)), child: const Text('00:30', style: TextStyle(color: Colors.white, fontSize: 10)))),
      ]),
    );
  }
}


class SavedPostsScreen extends StatefulWidget {
  const SavedPostsScreen({super.key});
  @override
  State<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends State<SavedPostsScreen> {
  List<DemoPostData> get savedPosts =>
      AppRepositories.instance.posts.getAll().where((p) => p.saved).toList();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Saved Posts | सुरक्षित पोस्ट')),
    body: savedPosts.isEmpty
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.bookmark_border, size: 58, color: Colors.black26),
                SizedBox(height: 12),
                Text('अभी कोई पोस्ट सुरक्षित नहीं है।',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
                SizedBox(height: 5),
                Text('Feed में bookmark icon दबाकर पोस्ट यहाँ जोड़ें।',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
              ]),
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: savedPosts.length,
            itemBuilder: (context, index) {
              final post = savedPosts[index];
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(post.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
                    Text(post.role, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 10),
                    Text(post.text),
                    const SizedBox(height: 8),
                    Text(post.tags, style: const TextStyle(color: blue)),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => setState(() => post.saved = false),
                        icon: const Icon(Icons.bookmark_remove_outlined),
                        label: const Text('Remove saved post'),
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),
  );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<DemoNotificationData> get items =>
      _notificationItems().reversed.toList();

  void _markAllRead() => setState(() {
    for (final item in _notificationItems()) {
      item.isRead = true;
    }
  });

  @override
  Widget build(BuildContext context) {
    final unread = _notificationItems().where((n) => !n.isRead).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications | सूचनाएँ'),
        actions: [
          TextButton(onPressed: unread == 0 ? null : _markAllRead, child: const Text('Mark all read')),
        ],
      ),
      body: items.isEmpty
          ? const Center(child: Text('अभी कोई notification नहीं है।'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 7),
              itemBuilder: (context, index) {
                final n = items[index];
                final icon = n.type == 'job'
                    ? Icons.work_outline
                    : n.type == 'connection'
                        ? Icons.people_outline
                        : n.type == 'message'
                            ? Icons.chat_bubble_outline
                            : Icons.notifications_none;
                return Card(
                  color: n.isRead ? Colors.white : gold.withOpacity(.12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: navy,
                      child: Icon(icon, color: gold),
                    ),
                    title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)),
                    subtitle: Text(n.message),
                    trailing: n.isRead ? const Icon(Icons.check, color: Colors.black26) : const Icon(Icons.circle, size: 9, color: blue),
                    onTap: () => setState(() => n.isRead = true),
                  ),
                );
              },
            ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12),
        child: OutlinedButton.icon(
          onPressed: unread == 0 ? null : _markAllRead,
          icon: const Icon(Icons.done_all),
          label: Text('सभी पढ़े हुए करें ($unread unread)'),
        ),
      ),
    );
  }
}

class DemoJob {
  final String title, organization, location, type, salary, description;
  int applicants;
  bool applied;
  bool saved;
  DemoJob(this.title, this.organization, this.location, this.type, this.salary, this.description,
      {this.applicants = 0, this.applied = false, this.saved = false});
}

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _typeFilter = 'सभी';
  final List<DemoJob> jobs = _repositoryList<DemoJob>(AppRepositories.instance.jobs, [
    DemoJob('सहायक संस्कृत शिक्षक', 'आर्य गुरुकुल अकादमी', 'वाराणसी, उत्तर प्रदेश', 'Full-time', '₹25,000–₹35,000 / माह', 'विद्यालय स्तर पर संस्कृत भाषा, व्याकरण और साहित्य पढ़ाना।', applicants: 12),
    DemoJob('संस्कृत शोध सहायक', 'भारतीय भाषा अनुसंधान केंद्र', 'नई दिल्ली', 'Research', '₹30,000 / माह', 'पाण्डुलिपि सूचीकरण, संदर्भ संकलन और शोध परियोजना में सहयोग।', applicants: 8),
    DemoJob('Online Sanskrit Tutor', 'विद्या डिजिटल क्लासेस', 'Remote / भारत', 'Part-time', '₹500–₹800 / घंटा', 'ऑनलाइन संस्कृत संभाषण एवं शुरुआती व्याकरण कक्षाएँ लेना।', applicants: 21),
    DemoJob('संस्कृत कंटेंट राइटर', 'ज्ञानभारती प्रकाशन', 'जयपुर', 'Freelance', 'Project-based', 'शैक्षणिक लेख, अनुवाद, प्रश्नोत्तरी और डिजिटल सामग्री तैयार करना।', applicants: 5),
    DemoJob('वेद एवं दर्शन अतिथि व्याख्याता', 'राष्ट्रीय अध्ययन संस्थान', 'हरिद्वार', 'Contract', '₹2,000 / व्याख्यान', 'वेद, उपनिषद और भारतीय दर्शन पर व्याख्यान देना।', applicants: 3),
  ]);

  List<DemoJob> get _filteredJobs {
    final q = _searchController.text.trim().toLowerCase();
    return jobs.where((job) {
      final matchesText = q.isEmpty ||
          '${job.title} ${job.organization} ${job.location} ${job.description} ${job.type}'
              .toLowerCase().contains(q);
      final matchesType = _typeFilter == 'सभी' || job.type == _typeFilter;
      return matchesText && matchesType;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCollection({required bool saved}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobCollectionScreen(
          title: saved ? 'Saved Jobs | सुरक्षित नौकरियाँ' : 'My Applications | मेरे आवेदन',
          jobs: jobs,
          showSaved: saved,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _postJob() {
    final title = TextEditingController(), org = TextEditingController(), desc = TextEditingController();
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('नई Job पोस्ट करें (Demo)', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 12),
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Job title')),
        const SizedBox(height: 9), TextField(controller: org, decoration: const InputDecoration(labelText: 'Organization')),
        const SizedBox(height: 9), TextField(controller: desc, maxLines: 2, decoration: const InputDecoration(labelText: 'Job description')),
        const SizedBox(height: 13), SizedBox(width: double.infinity, child: FilledButton(onPressed: () {
          if (title.text.trim().isEmpty || org.text.trim().isEmpty) return;
          setState(() => jobs.insert(0, DemoJob(title.text.trim(), org.text.trim(), 'भारत / Remote', 'Demo', 'वेतन चर्चा योग्य', desc.text.trim().isEmpty ? 'विवरण उपलब्ध नहीं।' : desc.text.trim())));
          Navigator.pop(ctx);
          _recordDemoNotification('नई Job पोस्ट', '${title.text.trim()} प्रकाशित हुई।', 'job');
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('आपकी Job पोस्ट हो गई। (Demo)')));
        }, child: const Text('Publish Job'))),
      ]),
    )).whenComplete(() { title.dispose(); org.dispose(); desc.dispose(); });
  }

  void _apply(DemoJob job) {
    setState(() { job.applied = !job.applied; job.applicants += job.applied ? 1 : -1; });
    if (job.applied) _recordDemoNotification('Job application', 'आपने ${job.title} के लिए आवेदन किया।', 'job');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(job.applied ? 'Application भेज दी गई। (Demo)' : 'Application वापस ले ली गई।')));
  }

  Widget _jobCard(DemoJob job) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 11),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            onTap: () => _openPublicProfileFromAnywhere(context, name: job.organization, role: 'Job Publisher / संस्था', institution: job.organization, expertise: 'संस्था • भर्ती एवं अवसर', location: job.location),
            child: const CircleAvatar(backgroundColor: cream, child: Icon(Icons.work_outline, color: navy)),
          ),
          const SizedBox(width: 10),
          Expanded(child: InkWell(
            onTap: () => _openPublicProfileFromAnywhere(context, name: job.organization, role: 'Job Publisher / संस्था', institution: job.organization, expertise: 'संस्था • भर्ती एवं अवसर', location: job.location),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
              Text(job.organization, style: const TextStyle(color: Colors.black54)),
            ]),
          )),
          IconButton(
            tooltip: job.saved ? 'Remove saved job' : 'Save job',
            onPressed: () => setState(() => job.saved = !job.saved),
            icon: Icon(job.saved ? Icons.bookmark : Icons.bookmark_border,
                color: job.saved ? blue : Colors.black54),
          ),
          Chip(label: Text(job.type, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact),
        ]),
        const SizedBox(height: 8),
        Text(job.description, style: const TextStyle(height: 1.35)),
        const SizedBox(height: 9),
        Wrap(spacing: 12, runSpacing: 5, children: [
          _jobInfo(Icons.location_on_outlined, job.location),
          _jobInfo(Icons.currency_rupee, job.salary),
          _jobInfo(Icons.people_outline, '${job.applicants} applicants'),
        ]),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: navy),
          onPressed: () => _apply(job),
          icon: Icon(job.applied ? Icons.check : Icons.send),
          label: Text(job.applied ? 'Applied • Withdraw' : 'Apply Now'),
        )),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(tooltip: 'Menu', onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
      title: const Text('Jobs & Opportunities', style: TextStyle(fontWeight: FontWeight.bold)),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Career tools',
          onSelected: (value) {
            if (value == 'saved') _openCollection(saved: true);
            if (value == 'applications') _openCollection(saved: false);
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'saved', child: ListTile(leading: Icon(Icons.bookmark_outline), title: Text('Saved Jobs'), contentPadding: EdgeInsets.zero)),
            PopupMenuItem(value: 'applications', child: ListTile(leading: Icon(Icons.assignment_outlined), title: Text('My Applications'), contentPadding: EdgeInsets.zero)),
          ],
        ),
        IconButton(onPressed: _postJob, icon: const Icon(Icons.add_box_outlined), tooltip: 'Post a Job'),
      ],
    ),
    body: ListView(padding: const EdgeInsets.all(14), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('संस्कृत जगत में अपना अगला अवसर खोजें', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 6), Text('Teaching • Research • Translation • Content • Online Classes', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
      const SizedBox(height: 12),
      Card(
        color: Colors.white,
        child: ListTile(
          leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: gold.withOpacity(.20), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.event_available, color: navy)),
          title: const Text('Events & Competitions', style: TextStyle(color: navy, fontWeight: FontWeight.bold)),
          subtitle: const Text('सम्मेलन • संगोष्ठी • कार्यशाला • प्रतियोगिताएँ'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: navy),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsCompetitionsScreen())),
        ),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Job, संस्था, स्थान या skill खोजें...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(onPressed: () => setState(() => _searchController.clear()), icon: const Icon(Icons.close)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: ['सभी', 'Full-time', 'Part-time', 'Research', 'Freelance', 'Contract', 'Demo'].map((type) => Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(type),
              selected: _typeFilter == type,
              selectedColor: navy,
              labelStyle: TextStyle(color: _typeFilter == type ? gold : navy, fontWeight: FontWeight.w600),
              onSelected: (_) => setState(() => _typeFilter = type),
            ),
          )).toList(),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        const Expanded(child: Text('उपलब्ध अवसर', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy))),
        Text('${_filteredJobs.length} / ${jobs.length} Jobs', style: const TextStyle(color: Colors.black54)),
      ]),
      const SizedBox(height: 8),
      if (_filteredJobs.isEmpty)
        const Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: Text('कोई Job नहीं मिली। Search या filter बदलकर देखें।', textAlign: TextAlign.center)),
        )
      else
        ..._filteredJobs.map(_jobCard),
    ]),
  );

  Widget _jobInfo(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 15, color: blue), const SizedBox(width: 4), Text(text, style: const TextStyle(fontSize: 11, color: Colors.black54))]);
}

class JobCollectionScreen extends StatefulWidget {
  final String title;
  final List<DemoJob> jobs;
  final bool showSaved;
  const JobCollectionScreen({
    super.key,
    required this.title,
    required this.jobs,
    required this.showSaved,
  });

  @override
  State<JobCollectionScreen> createState() => _JobCollectionScreenState();
}

class _JobCollectionScreenState extends State<JobCollectionScreen> {
  @override
  Widget build(BuildContext context) {
    final items = widget.jobs.where((job) => widget.showSaved ? job.saved : job.applied).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(widget.showSaved ? Icons.bookmark_border : Icons.assignment_outlined, size: 58, color: Colors.black26),
                  const SizedBox(height: 12),
                  Text(
                    widget.showSaved ? 'अभी कोई Job सुरक्षित नहीं है।' : 'अभी आपने किसी Job के लिए आवेदन नहीं किया है।',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.showSaved ? 'Jobs screen पर bookmark दबाकर Job यहाँ जोड़ें।' : 'Jobs screen से Apply Now दबाने पर आवेदन यहाँ दिखेगा।',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ]),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final job = items[index];
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 11),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(job.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
                      Text(job.organization, style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 8),
                      Text('${job.location} • ${job.type}'),
                      Text(job.salary, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => setState(() {
                            if (widget.showSaved) {
                              job.saved = false;
                            } else {
                              job.applied = false;
                              if (job.applicants > 0) job.applicants--;
                            }
                          }),
                          icon: Icon(widget.showSaved ? Icons.bookmark_remove_outlined : Icons.undo),
                          label: Text(widget.showSaved ? 'Remove saved' : 'Withdraw application'),
                        ),
                      ),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}


class PublicProfessionalProfileScreen extends StatefulWidget {
  final NetworkPerson person;
  const PublicProfessionalProfileScreen({super.key, required this.person});

  @override
  State<PublicProfessionalProfileScreen> createState() => _PublicProfessionalProfileScreenState();
}

class _PublicProfessionalProfileScreenState extends State<PublicProfessionalProfileScreen> {
  void _showAvatarPreview() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                radius: 82,
                backgroundColor: gold,
                child: CircleAvatar(
                  radius: 76,
                  backgroundColor: navy,
                  child: Text(widget.person.name.substring(0, 1),
                      style: const TextStyle(fontSize: 68, color: gold, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 14),
              Text(widget.person.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
              const SizedBox(height: 4),
              const Text('Demo profile image', style: TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 8),
              const Text('बंद करने के लिए टैप करें', style: TextStyle(color: Colors.black45, fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.person;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Professional Profile'),
        actions: [
          IconButton(
            tooltip: 'Share profile',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile link copied (Demo).')),
            ),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: ListView(
        children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              height: 138,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [navy, blue]),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
            ),
            Positioned(
              left: 20,
              bottom: -43,
              child: GestureDetector(
                onTap: _showAvatarPreview,
                child: CircleAvatar(
                  radius: 49,
                  backgroundColor: gold,
                  child: CircleAvatar(
                    radius: 45,
                    backgroundColor: navy,
                    child: Text(p.name.substring(0, 1),
                        style: const TextStyle(fontSize: 38, color: gold, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ),
            const Positioned(right: 18, bottom: 12, child: Icon(Icons.public, color: gold, size: 25)),
          ]),
          const SizedBox(height: 54),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy))),
                if (p.badgeType.isNotEmpty) ...[const SizedBox(width: 8), VerifiedBadge(type: p.badgeType)],
              ]),
              if (p.badgeType.isNotEmpty) ...[
                const SizedBox(height: 7),
                VerifiedBadge(type: p.badgeType, showLabel: true),
                const SizedBox(height: 5),
                const Text('यह केवल badge design का demo है; वास्तविक verification नहीं हुई है।', style: TextStyle(fontSize: 11, color: Colors.black54)),
              ],
              const SizedBox(height: 4),
              Text(p.role, style: const TextStyle(fontSize: 15, color: Colors.black87)),
              const SizedBox(height: 5),
              Text(p.institution, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 5),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 16, color: Colors.black54),
                const SizedBox(width: 4),
                Text(p.location, style: const TextStyle(color: Colors.black54)),
              ]),
              const SizedBox(height: 12),
              Text(p.expertise, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      p.following = !p.following;
                      _recordDemoNotification(
                        p.following ? 'Following' : 'Unfollowed',
                        '${p.name} के साथ आपकी following स्थिति बदली।',
                        'connection',
                      );
                    }),
                    icon: Icon(p.following ? Icons.check : Icons.add),
                    label: Text(p.following ? 'Following' : 'Follow'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: navy),
                    onPressed: () => setState(() {
                      p.connected = !p.connected;
                      _recordDemoNotification(
                        p.connected ? 'Connection added' : 'Connection removed',
                        '${p.name} के साथ connection स्थिति बदली।',
                        'connection',
                      );
                    }),
                    icon: Icon(p.connected ? Icons.check : Icons.person_add_alt_1),
                    label: Text(p.connected ? 'Connected' : 'Connect'),
                  ),
                ),
              ]),
              const SizedBox(height: 18),
              _publicSection('विशेषज्ञता', p.expertise),
              _publicSection('संस्था', p.institution),
              _publicSection('स्थान', p.location),
              _publicSection('प्रोफ़ाइल परिचय', 'यह demo public profile है। सदस्य का विस्तृत परिचय, शिक्षा, अनुभव और प्रकाशन backend connect होने पर वास्तविक profile data से दिखेंगे।'),
              const SizedBox(height: 24),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _publicSection(String title, String value) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 11),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.black12),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(height: 1.4)),
    ]),
  );
}

class ProfessionalProfileScreen extends StatefulWidget {
  const ProfessionalProfileScreen({super.key});
  @override State<ProfessionalProfileScreen> createState() => _ProfessionalProfileScreenState();
}

class _ProfessionalProfileScreenState extends State<ProfessionalProfileScreen> {
  late final ProfessionalProfileData profileData = _repositoryList<ProfessionalProfileData>(
    AppRepositories.instance.profiles, [ProfessionalProfileData(
      id: 'current-demo-user', name: 'आपका नाम',
      headline: 'संस्कृत विद्यार्थी | शोध एवं अध्ययन में रुचि',
      institution: 'आपकी University / Institution • भारत',
      location: 'वाराणसी, भारत',
      about: 'अपने बारे में, संस्कृत के क्षेत्र में रुचि, उद्देश्य और विशेषज्ञता यहाँ लिखें।',
      skills: ['संस्कृत व्याकरणम्', 'साहित्य', 'अनुवाद', 'शोध'],
      education: ['B.A. Sanskrit • Demo University • 2022–2025'],
      experience: ['संस्कृत अध्ययन एवं शोध • 2 वर्ष'],
      publications: ['पाणिनीय व्याकरण पर अध्ययन (Demo)'],
    )],
  ).first;
  late String name = profileData.name;
  late String headline = profileData.headline;
  late String institution = profileData.institution;
  late String about = profileData.about;
  String specialization = 'व्याकरण एवं संस्कृत साहित्य';
  late String location = profileData.location;
  String languages = 'संस्कृत, हिन्दी, English';
  late final education = profileData.education;
  late final experience = profileData.experience;
  late final skills = profileData.skills;
  late final publications = profileData.publications;
  // These extra portfolio sections remain screen-local until their fields are added to the profile contract.
  final achievements = <String>['संस्कृत वाद-विवाद प्रतियोगिता • प्रथम स्थान (Demo)'];
  final certificates = <String>['संस्कृत संभाषण कार्यशाला • Demo Certificate'];
  final videoPortfolio = <String>['संस्कृत व्याकरण परिचय • Demo Video 02:15'];
  final interests = <String>['पाणिनीय व्याकरण', 'वेदान्त', 'संस्कृत शिक्षण'];

  int get profileCompletion {
    final checks = [name != 'आपका नाम', headline.trim().isNotEmpty, institution.trim().isNotEmpty,
      about.trim().isNotEmpty && !about.startsWith('अपने बारे में'), specialization.trim().isNotEmpty,
      location.trim().isNotEmpty, education.isNotEmpty, experience.isNotEmpty, skills.isNotEmpty,
      publications.isNotEmpty, certificates.isNotEmpty, videoPortfolio.isNotEmpty];
    return ((checks.where((v) => v).length / checks.length) * 100).round();
  }

  void _showEdit() {
    final n = TextEditingController(text: name);
    final h = TextEditingController(text: headline);
    final i = TextEditingController(text: institution);
    final a = TextEditingController(text: about);
    final sp = TextEditingController(text: specialization);
    final loc = TextEditingController(text: location);
    final lang = TextEditingController(text: languages);
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 22),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Edit Professional Profile', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 13),
        TextField(controller: n, decoration: const InputDecoration(labelText: 'पूरा नाम')),
        const SizedBox(height: 9), TextField(controller: h, decoration: const InputDecoration(labelText: 'Professional Headline')),
        const SizedBox(height: 9), TextField(controller: i, decoration: const InputDecoration(labelText: 'University / Institution')),
        const SizedBox(height: 9), TextField(controller: sp, decoration: const InputDecoration(labelText: 'Sanskrit Specialization / विशेषज्ञता')),
        const SizedBox(height: 9), TextField(controller: loc, decoration: const InputDecoration(labelText: 'City / Location')),
        const SizedBox(height: 9), TextField(controller: lang, decoration: const InputDecoration(labelText: 'Languages')),
        const SizedBox(height: 9), TextField(controller: a, maxLines: 3, decoration: const InputDecoration(labelText: 'About / परिचय')),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: () {
          setState(() { name = n.text.trim().isEmpty ? name : n.text.trim(); headline = h.text.trim(); institution = i.text.trim(); specialization = sp.text.trim(); location = loc.text.trim(); languages = lang.text.trim(); about = a.text.trim(); profileData.name = name; profileData.headline = headline; profileData.institution = institution; profileData.location = location; profileData.about = about; });
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile update हो गई। (Demo session)')));
        }, child: const Text('Save Profile'))),
      ])),
    )).whenComplete(() { n.dispose(); h.dispose(); i.dispose(); a.dispose(); sp.dispose(); loc.dispose(); lang.dispose(); });
  }

  void _addItem(String title, List<String> items) {
    final c = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'विवरण लिखें...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () { if (c.text.trim().isNotEmpty) setState(() => items.add(c.text.trim())); Navigator.pop(ctx); }, child: const Text('Add')),
      ],
    )).whenComplete(c.dispose);
  }

  void _showVideoPreview(String title) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Video Portfolio'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(height: 145, width: double.infinity, decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.play_circle_fill, color: gold, size: 64)),
        const SizedBox(height: 12), Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6), const Text('यह demo video preview है। वास्तविक video upload/playback बाद में backend से जुड़ेगा।', style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('बंद करें'))],
    ));
  }

  void _showAvatarPreview(String displayName) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircleAvatar(radius: 82, backgroundColor: gold, child: CircleAvatar(radius: 76, backgroundColor: cream, child: Icon(Icons.person, size: 92, color: navy))),
              const SizedBox(height: 14),
              Text(displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
              const SizedBox(height: 4),
              const Text('Demo profile image', style: TextStyle(color: Colors.black54, fontSize: 12)),
              const SizedBox(height: 8),
              const Text('बंद करने के लिए टैप करें', style: TextStyle(color: Colors.black45, fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: IconButton(tooltip: 'Menu', onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
      title: const Text('मम परिचयः', style: TextStyle(fontWeight: FontWeight.bold)),
      actions: [IconButton(tooltip: 'Edit Profile', onPressed: _showEdit, icon: const Icon(Icons.edit_outlined)), IconButton(tooltip: 'Share Profile', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile link copied (Demo).'))), icon: const Icon(Icons.share_outlined))]),
    body: ListView(children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(height: 145, decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)))),
        Positioned(
          left: 20,
          bottom: -42,
          child: GestureDetector(
            onTap: () => _showAvatarPreview(name),
            child: const CircleAvatar(radius: 48, backgroundColor: gold, child: CircleAvatar(radius: 44, backgroundColor: Colors.white, child: Icon(Icons.person, size: 54, color: navy))),
          ),
        ),
        const Positioned(right: 18, bottom: 12, child: Icon(Icons.account_circle_outlined, color: gold, size: 25)),
      ]),
      const SizedBox(height: 52),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 4), Text(headline, style: const TextStyle(fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 5), Text(institution, style: const TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 5), Row(children: [const Icon(Icons.location_on_outlined, size: 15, color: Colors.black54), const SizedBox(width: 3), Text(location, style: const TextStyle(color: Colors.black54, fontSize: 12))]),
        const SizedBox(height: 13),
        Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Verified Badge Preview • Demo', style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: const [
            VerifiedBadge(type: VerifiedBadgeStyle.authority, showLabel: true),
            VerifiedBadge(type: VerifiedBadgeStyle.academic, showLabel: true),
            VerifiedBadge(type: VerifiedBadgeStyle.phd, showLabel: true),
            VerifiedBadge(type: VerifiedBadgeStyle.student, showLabel: true),
          ]),
          const SizedBox(height: 8),
          const Text('सभी उदाहरण केवल design preview हैं; कोई वास्तविक सदस्य verified नहीं है।', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ])),
        const SizedBox(height: 15),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: _showEdit, icon: const Icon(Icons.edit, size: 17), label: const Text('Edit Profile'))),
          const SizedBox(width: 10), OutlinedButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile link copied (Demo).'))), child: const Text('Share')),
        ]),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Expanded(child: Text('Profile Strength', style: TextStyle(fontWeight: FontWeight.bold, color: navy))), Text('$profileCompletion%', style: const TextStyle(fontWeight: FontWeight.bold, color: blue))]),
          const SizedBox(height: 9), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: profileCompletion / 100, minHeight: 8, backgroundColor: gold.withOpacity(.18), color: blue)),
          const SizedBox(height: 7), const Text('अपनी शिक्षा, कौशल, प्रमाणपत्र और portfolio जोड़कर profile पूरी करें।', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ])),
        const SizedBox(height: 15),
        Row(children: [_stat('12', 'Connections'), const SizedBox(width: 28), _stat('38', 'Followers'), const SizedBox(width: 28), _stat('6', 'Posts')]),
        _section('परिचय | About', Icons.info_outline, Text(about, style: const TextStyle(height: 1.45)), onAdd: _showEdit),
        _section('विशेषज्ञता | Specialization', Icons.workspace_premium_outlined, Text(specialization, style: const TextStyle(height: 1.4)), onAdd: _showEdit),
        _section('शिक्षा एवं योग्यताएँ | Education', Icons.school_outlined, _itemList(education), onAdd: () => _addItem('Add Education / Qualification', education)),
        _section('कार्य अनुभव | Experience', Icons.work_outline, _itemList(experience), onAdd: () => _addItem('Add Experience', experience)),
        _section('कौशल एवं विशेषज्ञता | Skills', Icons.auto_awesome_outlined, Wrap(spacing: 7, runSpacing: 7, children: skills.map((e) => Chip(label: Text(e), backgroundColor: gold.withOpacity(.18))).toList()), onAdd: () => _addItem('Add Skill', skills)),
        _section('शोध एवं प्रकाशन | Publications', Icons.menu_book_outlined, _itemList(publications), onAdd: () => _addItem('Add Publication', publications)),
        _section('प्रमाणपत्र | Certificates', Icons.workspace_premium, _itemList(certificates), onAdd: () => _addItem('Add Certificate', certificates)),
        _section('वीडियो पोर्टफोलियो | Video Lectures', Icons.video_library_outlined,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: videoPortfolio.map((v) => ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.play_arrow, color: gold)), title: Text(v, style: const TextStyle(fontSize: 13)), trailing: const Icon(Icons.chevron_right), onTap: () => _showVideoPreview(v))).toList()),
          onAdd: () => _addItem('Add Video Lecture Link / Title', videoPortfolio)),
        _section('रुचि के विषय | Research Interests', Icons.lightbulb_outline, Wrap(spacing: 7, runSpacing: 7, children: interests.map((e) => Chip(label: Text(e), backgroundColor: blue.withOpacity(.08))).toList()), onAdd: () => _addItem('Add Research Interest', interests)),
        _section('भाषाएँ | Languages', Icons.translate, Text(languages, style: const TextStyle(height: 1.4)), onAdd: _showEdit),
        _section('उपलब्धियाँ | Achievements', Icons.emoji_events_outlined, _itemList(achievements), onAdd: () => _addItem('Add Achievement', achievements)),
        const SizedBox(height: 24),
      ])),
    ]),
  );

  Widget _stat(String value, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
    Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
  ]);
  Widget _itemList(List<String> items) => Column(crossAxisAlignment: CrossAxisAlignment.start,
    children: items.map((e) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.check_circle_outline, size: 17, color: blue), const SizedBox(width: 7), Expanded(child: Text(e)),
    ]))).toList());
  Widget _section(String title, IconData icon, Widget content, {VoidCallback? onAdd}) => Container(
    width: double.infinity, margin: const EdgeInsets.only(top: 13), padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: blue), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy))),
        if (onAdd != null) IconButton(onPressed: onAdd, icon: const Icon(Icons.add_circle_outline, color: blue), visualDensity: VisualDensity.compact)]),
      const SizedBox(height: 5), content,
    ]),
  );
}


// -----------------------------------------------------------------------------
// V26: Privacy & Security + Help Center (local demo foundation)
// Support messages and preferences are in-memory until Supabase repositories,
// authentication, storage, realtime and RLS policies are connected.
// -----------------------------------------------------------------------------
class SupportMessage {
  final String text;
  final bool fromUser;
  final DateTime time;
  final String? attachmentName;
  SupportMessage({required this.text, required this.fromUser, DateTime? time, this.attachmentName}) : time = time ?? DateTime.now();
}

class SupportDemoStore {
  SupportDemoStore._();
  static final SupportDemoStore instance = SupportDemoStore._();
  final List<SupportMessage> messages = [
    SupportMessage(text: 'Namaste! Sanskrit Professional Network Help Center mein aapka swagat hai. Aap apni query yahan bhej sakte hain.', fromUser: false),
  ];
  String ticketId = 'SPN-${DateTime.now().year}-0001';
  String status = 'Open';
  String category = 'General Help';
  bool get hasUserMessage => messages.any((m) => m.fromUser);
}

class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}
class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  bool publicProfile = true, showActivity = true, showOnline = true;
  bool publicPosts = true, allowEveryoneMessages = true, showPhoto = true;
  final Set<String> blockedUsers = {};
  void _info(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$value (Demo setting)')));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy & Security')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Profile Privacy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: publicProfile, title: const Text('Public Profile'), subtitle: const Text('Allow other members to view your profile'), onChanged: (v) => setState(() => publicProfile = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: showActivity, title: const Text('Show Activity'), subtitle: const Text('Show your posts and activity on your profile'), onChanged: (v) => setState(() => showActivity = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: showPhoto, title: const Text('Show Profile Photo'), subtitle: const Text('Allow others to see your profile photo'), onChanged: (v) => setState(() => showPhoto = v)),
      const Divider(height: 28),
      const Text('Posts & Presence', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: publicPosts, title: const Text('Public Posts'), subtitle: const Text('When off, new posts are intended for connections only'), onChanged: (v) => setState(() => publicPosts = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: showOnline, title: const Text('Show Online Status'), subtitle: const Text('Let connections see when you are online'), onChanged: (v) => setState(() => showOnline = v)),
      const Divider(height: 28),
      const Text('Messaging Privacy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      SwitchListTile(contentPadding: EdgeInsets.zero, activeColor: blue, value: allowEveryoneMessages, title: const Text('Messages from Everyone'), subtitle: const Text('Turn off to limit messages to your connections'), onChanged: (v) => setState(() => allowEveryoneMessages = v)),
      const Divider(height: 28),
      const Text('Blocked Users', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.block, color: navy), title: const Text('Manage Blocked Users'), subtitle: Text('${blockedUsers.length} blocked'), trailing: const Icon(Icons.chevron_right), onTap: () async {
        final name = await showDialog<String>(context: context, builder: (ctx) { final c = TextEditingController(); return AlertDialog(title: const Text('Block a user (Demo)'), content: TextField(controller: c, decoration: const InputDecoration(labelText: 'User name')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), ElevatedButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Block'))]); });
        if (name != null && name.isNotEmpty) setState(() => blockedUsers.add(name));
      }),
      if (blockedUsers.isNotEmpty) ...blockedUsers.map((name) => ListTile(dense: true, title: Text(name), trailing: TextButton(onPressed: () => setState(() => blockedUsers.remove(name)), child: const Text('Unblock')))),
      const Divider(height: 28),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.flag_outlined, color: navy), title: const Text('Report a Profile or Post'), subtitle: const Text('Send a report to the support team'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen(initialCategory: 'Report / Safety')))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_reset, color: navy), title: const Text('Password & Account Security'), subtitle: const Text('Password reset and account options'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSecurityScreen()))),
      const SizedBox(height: 12),
      const Text('Note: Ye settings abhi demo UI mein hain. Actual privacy enforcement ke liye Supabase database policies (RLS) zaroori hongi.', style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]),
  );
}

class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({super.key});
  @override State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}
class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  @override void dispose() { _email.dispose(); super.dispose(); }
  Future<void> _reset() async {
    if (_email.text.trim().isEmpty || !_email.text.contains('@')) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Valid email address enter karein.'))); return; }
    if (!SupabaseConfig.isConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset tab available hoga jab Supabase connect hoga. Abhi demo mode hai.'))); return; }
    setState(() => _busy = true);
    try { await SupabaseAuthService.instance.sendPasswordReset(_email.text.trim()); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email bhej diya gaya hai.'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Password & Security')), body: ListView(padding: const EdgeInsets.all(18), children: [
    const Icon(Icons.shield_outlined, size: 58, color: blue), const SizedBox(height: 12),
    const Text('Account Security', textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: navy)),
    const SizedBox(height: 8), const Text('Password reset ke liye apne registered email ka use karein.', textAlign: TextAlign.center), const SizedBox(height: 22),
    TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Registered Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email_outlined))),
    const SizedBox(height: 12), SizedBox(height: 48, child: ElevatedButton(onPressed: _busy ? null : _reset, child: Text(_busy ? 'Please wait...' : 'Send Password Reset Email'))),
    const SizedBox(height: 24), ListTile(leading: const Icon(Icons.devices_outlined, color: navy), title: const Text('Active Sessions'), subtitle: const Text('Session management backend connection ke baad available hoga.')),
    ListTile(
      leading: const Icon(Icons.no_accounts_outlined, color: navy),
      title: const Text('Deactivate Account'),
      subtitle: const Text('Account deactivation admin review ke through hoga.'),
      onTap: () => showDialog(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Account Deactivation'),
        content: const Text('Demo version mein account deactivate nahi hoga. Help Center par request bhej sakte hain.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          TextButton(onPressed: () { Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen(initialCategory: 'Account / Login'))); }, child: const Text('Contact Support')),
        ],
      )),
    ),
    const SizedBox(height: 12), const Text('Real account security Supabase Auth aur verified backend policies connect hone ke baad hi active hogi.', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]));
}

class HelpCenterScreen extends StatelessWidget {
  final String? initialCategory;
  const HelpCenterScreen({super.key, this.initialCategory});
  static const categories = ['General Help', 'Account / Login', 'Profile', 'Verification', 'Subscription / Payment', 'Jobs & Career', 'Messages / Chat', 'Report / Safety', 'Technical Issue'];
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Help Center | सहायता केंद्र')), body: ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(18)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.support_agent, color: gold, size: 38), SizedBox(height: 10), Text('How can we help you?', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)), Text('Hamari Admin Support Team se seedha chat karein.', style: TextStyle(color: Colors.white70))])),
    const SizedBox(height: 16),
    Card(child: ListTile(leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.admin_panel_settings, color: gold)), title: const Text('Chat with Admin', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('Apni query ya complaint directly bhejein'), trailing: const Icon(Icons.arrow_forward_ios, size: 17), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(initialCategory: initialCategory))))),
    const SizedBox(height: 18), const Text('Choose a support category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
    const SizedBox(height: 8),
    ...categories.map((c) => Card(
      margin: const EdgeInsets.only(bottom: 7),
      child: ListTile(
        dense: true, leading: const Icon(Icons.help_outline, color: blue), title: Text(c), trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(initialCategory: c))),
      ),
    )),
    const SizedBox(height: 16), const Text('Frequently Asked Questions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
    const ExpansionTile(title: Text('How can I update my profile?'), children: [Padding(padding: EdgeInsets.all(14), child: Text('Profile section mein jaakar Edit Profile option use karein.'))]),
    const ExpansionTile(title: Text('How do I apply for a job?'), children: [Padding(padding: EdgeInsets.all(14), child: Text('Jobs section mein job details kholkar Apply option select karein.'))]),
    const ExpansionTile(title: Text('How can I request scholar verification?'), children: [Padding(padding: EdgeInsets.all(14), child: Text('Verification feature launch hone par Help Center se guidance le sakenge.'))]),
    const SizedBox(height: 12), const Text('Support chat abhi local demo hai. Admin tak real-time messages pahunchane ke liye Supabase backend, admin login aur realtime policies connect karni hongi.', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]));
}

class SupportChatScreen extends StatefulWidget {
  final String? initialCategory;
  const SupportChatScreen({super.key, this.initialCategory});
  @override State<SupportChatScreen> createState() => _SupportChatScreenState();
}
class _SupportChatScreenState extends State<SupportChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _store = SupportDemoStore.instance;
  @override void initState() { super.initState(); if (widget.initialCategory != null) _store.category = widget.initialCategory!; }
  @override void dispose() { _controller.dispose(); _scroll.dispose(); super.dispose(); }
  void _send({String? attachment}) {
    final value = _controller.text.trim();
    if (value.isEmpty && attachment == null) return;
    setState(() { _store.messages.add(SupportMessage(text: value.isEmpty ? 'Attachment shared' : value, fromUser: true, attachmentName: attachment)); _store.status = 'Open'; });
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut); });
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Admin Support Chat'), actions: [IconButton(tooltip: 'Ticket details', onPressed: () => showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Support Ticket'), content: Text('Ticket ID: ${_store.ticketId}\nCategory: ${_store.category}\nStatus: ${_store.status}'), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))])), icon: const Icon(Icons.info_outline))]), body: Column(children: [
    Container(width: double.infinity, color: cream, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), child: Row(children: [const Icon(Icons.confirmation_number_outlined, color: navy), const SizedBox(width: 7), Expanded(child: Text('${_store.ticketId} • ${_store.category}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))), Chip(label: Text(_store.status), visualDensity: VisualDensity.compact)])),
    Expanded(child: ListView.builder(
      controller: _scroll, padding: const EdgeInsets.all(13), itemCount: _store.messages.length,
      itemBuilder: (context, i) {
        final m = _store.messages[i];
        return Align(
          alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300), margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: m.fromUser ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: m.fromUser ? null : Border.all(color: Colors.black12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!m.fromUser) const Text('Admin Support', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 11)),
              Text(m.text, style: TextStyle(color: m.fromUser ? Colors.white : navy)),
              if (m.attachmentName != null) Text('📎 ${m.attachmentName}', style: TextStyle(color: m.fromUser ? Colors.white70 : blue, fontSize: 12)),
              const SizedBox(height: 4),
              Text('${m.time.hour.toString().padLeft(2, '0')}:${m.time.minute.toString().padLeft(2, '0')}', style: TextStyle(color: m.fromUser ? Colors.white60 : Colors.black45, fontSize: 10)),
            ]),
          ),
        );
      },
    )),
    SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(8, 6, 8, 8), child: Row(children: [IconButton(onPressed: () => showModalBottomSheet(context: context, builder: (ctx) => SafeArea(child: Wrap(children: [ListTile(leading: const Icon(Icons.image_outlined), title: const Text('Share Image (Demo)'), onTap: () { Navigator.pop(ctx); _send(attachment: 'image_attachment_demo.jpg'); }), ListTile(leading: const Icon(Icons.attach_file), title: const Text('Share Document (Demo)'), onTap: () { Navigator.pop(ctx); _send(attachment: 'support_document_demo.pdf'); })]))), icon: const Icon(Icons.attach_file, color: blue)), Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4, decoration: InputDecoration(hintText: 'Admin ko message likhein...', filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10)), onSubmitted: (_) => _send())), const SizedBox(width: 6), CircleAvatar(backgroundColor: navy, child: IconButton(onPressed: _send, icon: const Icon(Icons.send, color: gold, size: 19)))]))),
  ]));
}

class AdminSupportDashboardScreen extends StatefulWidget {
  const AdminSupportDashboardScreen({super.key});
  @override State<AdminSupportDashboardScreen> createState() => _AdminSupportDashboardScreenState();
}
class _AdminSupportDashboardScreenState extends State<AdminSupportDashboardScreen> {
  final _store = SupportDemoStore.instance;
  final _reply = TextEditingController();
  @override void dispose() { _reply.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Admin Support Dashboard')), body: ListView(padding: const EdgeInsets.all(16), children: [
    Card(child: ListTile(leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.support_agent, color: gold)), title: Text(_store.ticketId), subtitle: Text('${_store.category} • ${_store.status} • ${_store.messages.length} messages'), trailing: const Chip(label: Text('Demo')))),
    const SizedBox(height: 10), ..._store.messages.map((m) => ListTile(leading: Icon(m.fromUser ? Icons.person_outline : Icons.admin_panel_settings_outlined), title: Text(m.fromUser ? 'User' : 'Admin'), subtitle: Text(m.text))),
    TextField(controller: _reply, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Admin reply (Demo)', border: OutlineInputBorder())), const SizedBox(height: 10),
    ElevatedButton(onPressed: () { if (_reply.text.trim().isEmpty) return; setState(() { _store.messages.add(SupportMessage(text: _reply.text.trim(), fromUser: false)); _store.status = 'In Progress'; }); _reply.clear(); }, child: const Text('Send Admin Reply')),
    OutlinedButton(onPressed: () => setState(() => _store.status = 'Resolved'), child: const Text('Mark Resolved')),
    const Text('Ye demo admin panel isi device ke local messages dikhata hai. Real admin dashboard ke liye role-based admin authentication aur Supabase realtime setup required hai.', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]));
}




// -----------------------------------------------------------------------------
// V27: Scholar & Teacher Verification (local demo workflow; backend required).
// -----------------------------------------------------------------------------
class VerificationApplication {
  VerificationApplication({
    required this.id, required this.name, required this.designation,
    required this.institution, required this.department,
    required this.qualification, required this.experience,
    required this.email, required this.documentName,
    required this.badgeType, required this.status,
  });
  final String id, name, designation, institution, department;
  final String qualification, experience, email, documentName, badgeType;
  String status;
  String adminNote = '';
}

class VerificationDemoStore {
  VerificationDemoStore._();
  static final instance = VerificationDemoStore._();
  final List<VerificationApplication> applications = [];
  int _counter = 1;
  String nextId() => 'SPN-VFY-${DateTime.now().year}-${(_counter++).toString().padLeft(4, '0')}';
}

class ScholarVerificationScreen extends StatefulWidget {
  const ScholarVerificationScreen({super.key});
  @override State<ScholarVerificationScreen> createState() => _ScholarVerificationScreenState();
}

class _ScholarVerificationScreenState extends State<ScholarVerificationScreen> {
  static const roles = [
    'Vice Chancellor', 'Pro Vice Chancellor', 'Director', 'Registrar', 'HOD',
    'Professor', 'Assistant Professor', 'Sanskrit Teacher', 'PhD Scholar', 'Student Scholar',
  ];
  final name = TextEditingController();
  final institution = TextEditingController();
  final department = TextEditingController();
  final qualification = TextEditingController();
  final experience = TextEditingController();
  final email = TextEditingController();
  String role = roles.first;
  String documentName = '';
  bool subscriptionEligible = false;
  bool get authorityRole => roles.take(5).contains(role);
  String get badgeType {
    if (roles.take(5).contains(role)) return VerifiedBadgeStyle.authority;
    if (roles.skip(5).take(3).contains(role)) return VerifiedBadgeStyle.academic;
    if (role == 'PhD Scholar') return VerifiedBadgeStyle.phd;
    return VerifiedBadgeStyle.student;
  }

  @override
  void dispose() {
    name.dispose(); institution.dispose(); department.dispose();
    qualification.dispose(); experience.dispose(); email.dispose();
    super.dispose();
  }

  void submit() {
    if ([name, institution, department, qualification, experience, email]
        .any((c) => c.text.trim().isEmpty) || documentName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('कृपया सभी जानकारी भरें और document का नाम जोड़ें।')));
      return;
    }
    if (!authorityRole && !subscriptionEligible) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('इस category में आवेदन करने के लिए subscription eligibility आवश्यक है।')));
      return;
    }
    final id = VerificationDemoStore.instance.nextId();
    VerificationDemoStore.instance.applications.add(VerificationApplication(
      id: id, name: name.text.trim(), designation: role,
      institution: institution.text.trim(), department: department.text.trim(),
      qualification: qualification.text.trim(), experience: experience.text.trim(),
      email: email.text.trim(), documentName: documentName,
      badgeType: badgeType, status: 'Application Submitted',
    ));
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Application submit ho gayi. Ticket ID: $id')));
  }

  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: const Text('Scholar Verification')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Verified Scholar & Teacher', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('अपनी academic identity verify कराने के लिए आवेदन करें। Badge केवल admin द्वारा documents review के बाद जारी होगा।', style: TextStyle(color: Colors.white70, height: 1.4)),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('Verification Categories', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: const [
          Chip(label: Text('Distinguished Authority')), Chip(label: Text('Verified Academic')),
          Chip(label: Text('Verified PhD Scholar')), Chip(label: Text('Student Scholar')),
        ]),
        const SizedBox(height: 8),
        const Text('Free application eligibility: Vice Chancellor, Pro Vice Chancellor, Director, Registrar और HOD. Professor/Teacher, PhD Scholar तथा Student Scholar के लिए subscription eligibility आवश्यक होगी. Subscription से badge automatic नहीं मिलेगा.', style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.4)),
        const Divider(height: 28),
        const Text('Apply for Verification', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 17)),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: role, isExpanded: true, decoration: const InputDecoration(labelText: 'Current Designation / Category'),
          items: roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) => setState(() => role = v ?? roles.first),
        ),
        const SizedBox(height: 10),
        _field(name, 'Full Name'), _field(institution, 'University / College / Institution'),
        _field(department, 'Department'), _field(qualification, 'Highest Qualification'),
        _field(experience, 'Teaching / Research Experience'),
        _field(email, 'Official Email', keyboard: TextInputType.emailAddress),
        if (!authorityRole)
          SwitchListTile(
            contentPadding: EdgeInsets.zero, value: subscriptionEligible,
            onChanged: (v) => setState(() => subscriptionEligible = v),
            title: const Text('I have an active eligible subscription (Demo)'),
            subtitle: const Text('यह केवल demo eligibility switch है; कोई payment नहीं लिया जा रहा।'),
          ),
        OutlinedButton.icon(
          onPressed: () async {
            final c = TextEditingController(text: documentName);
            final v = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
              title: const Text('Document Details'),
              content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Document filename / type', hintText: 'ID Card / Appointment Letter / Certificate')),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save'))],
            ));
            if (v != null && v.isNotEmpty) setState(() => documentName = v);
          },
          icon: const Icon(Icons.attach_file), label: Text(documentName.isEmpty ? 'Add ID Card / Appointment Letter / Certificate' : documentName),
        ),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: navy),
          onPressed: submit, icon: const Icon(Icons.verified_user_outlined),
          label: const Text('Submit Verification Application'),
        )),
        const SizedBox(height: 22),
        const Text('My Applications', style: TextStyle(color: navy, fontSize: 16, fontWeight: FontWeight.bold)),
        if (apps.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('अभी कोई आवेदन नहीं है।')),
        ...apps.map((a) => Card(child: ListTile(
          leading: Icon(Icons.verified_user, color: VerifiedBadgeStyle.color(a.badgeType)),
          title: Text('${a.designation} • ${a.name}'),
          subtitle: Text('${a.id}\n${a.status}${a.adminNote.isEmpty ? '' : '\n${a.adminNote}'}'),
          isThreeLine: true,
        ))),
        const SizedBox(height: 10),
        const Text('Status flow: Not Applied → Application Submitted → Under Review → More Information Required → Approved / Rejected.', style: TextStyle(fontSize: 11, color: Colors.black54)),
        const Text('Document selection, subscription eligibility and application records are demo-only. Secure uploads, official verification and persistent records require backend integration.', style: TextStyle(fontSize: 11, color: Colors.black54)),
      ]),
    );
  }

  Widget _field(TextEditingController c, String label, {TextInputType keyboard = TextInputType.text}) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(
        controller: c, keyboardType: keyboard,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ));
}

class VerificationAdminScreen extends StatefulWidget {
  const VerificationAdminScreen({super.key});
  @override State<VerificationAdminScreen> createState() => _VerificationAdminScreenState();
}

class _VerificationAdminScreenState extends State<VerificationAdminScreen> {
  void update(VerificationApplication a, String status) {
    setState(() => a.status = status);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${a.id}: $status (Demo)')));
  }

  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: const Text('Verification Admin Dashboard')),
      body: apps.isEmpty
          ? const Center(child: Text('अभी कोई verification application नहीं है।'))
          : ListView.builder(
              padding: const EdgeInsets.all(12), itemCount: apps.length,
              itemBuilder: (context, index) {
                final a = apps[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Expanded(child: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16))), Chip(label: Text(a.status))]),
                      Text('${a.designation} • ${a.institution}'),
                      Text('Department: ${a.department}'),
                      Text('Qualification: ${a.qualification} • Experience: ${a.experience}'),
                      Text('Official Email: ${a.email}'),
                      Text('Document: ${a.documentName}'),
                      Text('Application ID: ${a.id}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 7, runSpacing: 6, children: [
                        OutlinedButton(onPressed: () => update(a, 'Under Review'), child: const Text('Under Review')),
                        OutlinedButton(onPressed: () => update(a, 'More Information Required'), child: const Text('Request Info')),
                        FilledButton(onPressed: () => update(a, 'Approved'), child: const Text('Approve & Issue Badge')),
                        TextButton(onPressed: () => update(a, 'Rejected'), child: const Text('Reject')),
                      ]),
                      const Text('Approval is a demo state only. Real identity/document verification is not performed.', style: TextStyle(fontSize: 10, color: Colors.black54)),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  bool pushNotifications = true;
  bool emailNotifications = false;
  bool publicProfile = true;
  bool showActivity = true;
  String get language => appLanguage.value;

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$text (Demo)')));

  Future<void> _logout() async {
    if (SupabaseConfig.isConfigured) {
      try {
        await SupabaseAuthService.instance.signOut();
        if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LanguageScreen()), (route) => false);
      } catch (e) { _message('Logout error: $e'); }
    } else {
      _message('Logout');
    }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings | सेटिंग्स', style: TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(15), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)), child: const Row(children: [
        CircleAvatar(backgroundColor: gold, child: Icon(Icons.settings, color: navy, size: 28)), SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('App Preferences', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)), Text('अपने account और app अनुभव को नियंत्रित करें।', style: TextStyle(color: Colors.white70, fontSize: 12))])),
      ])),
      const SizedBox(height: 16),
      _heading(tr('Notifications')),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: pushNotifications, activeColor: blue, title: const Text('Push Notifications'), subtitle: const Text('App में नई गतिविधियों की सूचना'), onChanged: (v) => setState(() => pushNotifications = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, value: emailNotifications, activeColor: blue, title: const Text('Email Notifications'), subtitle: const Text('ईमेल द्वारा अपडेट प्राप्त करें'), onChanged: (v) => setState(() => emailNotifications = v)),
      const Divider(height: 24),
      _heading(tr('Privacy')),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.privacy_tip_outlined, color: navy), title: const Text('Privacy Controls'), subtitle: const Text('Profile, posts, online status aur messages manage karein'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()))),
      const Divider(height: 24),
      _heading(tr('Preferences')),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.storage_outlined, color: navy), title: const Text('Data Source'), subtitle: Text('Active: ${AppData.source.modeName} • Local in-memory data'), trailing: const Chip(label: Text('Demo')), onTap: () => _message('Backend Mode अभी उपलब्ध नहीं है; पहले वास्तविक backend repositories connect करनी होंगी।')),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.language, color: navy), title: Text(tr('App Language')), subtitle: Text(language), trailing: const Icon(Icons.chevron_right), onTap: () async {
        final choice = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: Text(tr('Choose Language')), children: ['हिन्दी', 'English', 'संस्कृतम्'].map((v) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, v), child: Text(v))).toList()));
        if (choice != null) { appLanguage.value = choice; setState(() {}); _message('Language updated for this session'); }
      }),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.privacy_tip_outlined, color: navy), title: const Text('Privacy & Security'), subtitle: const Text('Profile, posts, online status aur messaging controls'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_outline, color: navy), title: const Text('Password & Security'), subtitle: const Text('Password reset aur account options'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSecurityScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.help_outline, color: navy), title: const Text('Help Center & Chat with Admin'), subtitle: const Text('Direct support chat, tickets aur FAQs'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.admin_panel_settings_outlined, color: navy), title: const Text('Admin Support Dashboard (Demo)'), subtitle: const Text('Demo admin replies aur ticket status manage karein'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSupportDashboardScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.verified_user_outlined, color: navy), title: const Text('Scholar & Teacher Verification'), subtitle: const Text('Verification application, eligibility aur badge status'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScholarVerificationScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.admin_panel_settings_outlined, color: navy), title: const Text('Verification Admin Dashboard (Demo)'), subtitle: const Text('Applications review, approve ya reject karein'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VerificationAdminScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.info_outline, color: navy), title: const Text('About'), subtitle: const Text('Sanskrit Professional Network • V30 Final Polish'), trailing: const Icon(Icons.chevron_right), onTap: () => showAboutDialog(context: context, applicationName: 'Sanskrit Professional Network', applicationVersion: 'V30 Sanskrit Professional Network')),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _logout, icon: const Icon(Icons.logout), label: const Text('Logout (Demo)'))),
      const SizedBox(height: 20),
      const Center(child: Text('Settings अभी demo session में लागू हैं; स्थायी save के लिए backend आवश्यक होगा।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.black45))),
    ]),
  );

  Widget _heading(String title) => Padding(padding: const EdgeInsets.only(top: 7, bottom: 4), child: Text(title, style: const TextStyle(color: navy, fontSize: 15, fontWeight: FontWeight.bold)));
}

// V29 demo-only connection request store. Replace with Supabase tables at backend integration.
class DemoConnectionRequest {
  final String name, role, institution, location, expertise;
  bool accepted;
  bool dismissed;
  DemoConnectionRequest(this.name, this.role, this.institution, this.location, this.expertise,
      {this.accepted = false, this.dismissed = false});
}

class ConnectionRequestsScreen extends StatefulWidget {
  const ConnectionRequestsScreen({super.key});
  @override State<ConnectionRequestsScreen> createState() => _ConnectionRequestsScreenState();
}
class _ConnectionRequestsScreenState extends State<ConnectionRequestsScreen> {
  int tab = 0;
  final received = <DemoConnectionRequest>[
    DemoConnectionRequest('डॉ. कविता त्रिपाठी', 'विभागाध्यक्ष', 'मध्यभारत संस्कृत विश्वविद्यालय', 'जयपुर', 'वेद • मीमांसा'),
    DemoConnectionRequest('माधव शुक्ल', 'कवि एवं लेखक', 'स्वतंत्र लेखक', 'लखनऊ', 'संस्कृत काव्य • रचनात्मक लेखन'),
    DemoConnectionRequest('सिया शर्मा', 'MA संस्कृत विद्यार्थी', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'नई दिल्ली', 'संस्कृत साहित्य'),
  ];
  final sent = <DemoConnectionRequest>[
    DemoConnectionRequest('प्रो. शालिनी वर्मा', 'विभागाध्यक्ष', 'राजस्थान संस्कृत विश्वविद्यालय', 'जयपुर', 'मीमांसा • वेद अध्ययन'),
    DemoConnectionRequest('डॉ. नीलम जोशी', 'शोधार्थी (PhD)', 'दिल्ली विश्वविद्यालय', 'दिल्ली', 'संस्कृत नाट्यशास्त्र'),
  ];
  @override Widget build(BuildContext context) {
    final list = tab == 0 ? received.where((r) => !r.dismissed && !r.accepted).toList() : sent;
    return Scaffold(
      appBar: AppBar(title: const Text('Connection Requests')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          Expanded(child: _tabButton('Received (${received.where((r) => !r.dismissed && !r.accepted).length})', 0)),
          const SizedBox(width: 9), Expanded(child: _tabButton('Sent (${sent.length})', 1)),
        ])),
        Expanded(child: list.isEmpty ? const Center(child: Text('अभी कोई pending request नहीं है।')) : ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 18), itemCount: list.length,
          itemBuilder: (context, i) {
            final r = list[i];
            return Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 11), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [CircleAvatar(backgroundColor: navy, child: Text(r.name.characters.first, style: const TextStyle(color: gold, fontWeight: FontWeight.bold))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(r.role, style: const TextStyle(fontSize: 12)), Text('${r.institution} • ${r.location}', style: const TextStyle(fontSize: 11, color: Colors.black54))]))]),
              const SizedBox(height: 8), Text(r.expertise, style: const TextStyle(color: blue, fontSize: 12)),
              if (tab == 0) ...[const Divider(height: 20), Row(children: [Expanded(child: OutlinedButton(onPressed: () => setState(() => r.dismissed = true), child: const Text('Ignore'))), const SizedBox(width: 9), Expanded(child: FilledButton(onPressed: () { setState(() => r.accepted = true); _recordDemoNotification('Connection accepted', 'आपने ${r.name} की connection request स्वीकार की।', 'connection'); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${r.name} अब आपके connections में हैं।'))); }, style: FilledButton.styleFrom(backgroundColor: navy), child: const Text('Accept')))])]
              else const Padding(padding: EdgeInsets.only(top: 10), child: Chip(label: Text('Request sent • Demo'))),
            ])));
          },
        )),
      ]),
    );
  }
  Widget _tabButton(String label, int value) => FilledButton.tonal(onPressed: () => setState(() => tab = value), style: FilledButton.styleFrom(backgroundColor: tab == value ? gold.withOpacity(.35) : Colors.white, foregroundColor: navy), child: Text(label));
}

class SanskritInstitution {
  final String name, type, city, focus, description;
  const SanskritInstitution(this.name, this.type, this.city, this.focus, this.description);
}

class SanskritInstitutionDirectoryScreen extends StatefulWidget {
  const SanskritInstitutionDirectoryScreen({super.key});
  @override State<SanskritInstitutionDirectoryScreen> createState() => _SanskritInstitutionDirectoryScreenState();
}
class _SanskritInstitutionDirectoryScreenState extends State<SanskritInstitutionDirectoryScreen> {
  final controller = TextEditingController();
  String type = 'सभी';
  final institutions = const <SanskritInstitution>[
    SanskritInstitution('केन्द्रीय संस्कृत विश्वविद्यालय', 'विश्वविद्यालय', 'नई दिल्ली', 'शास्त्र • साहित्य • शिक्षा', 'संस्कृत अध्ययन, अध्यापन और शोध से जुड़ा केंद्रीय संस्थान।'),
    SanskritInstitution('सम्पूर्णानन्द संस्कृत विश्वविद्यालय', 'विश्वविद्यालय', 'वाराणसी', 'वेद • व्याकरण • दर्शन', 'परंपरागत एवं आधुनिक संस्कृत अध्ययन का विश्वविद्यालय।'),
    SanskritInstitution('राष्ट्रीय संस्कृत विश्वविद्यालय', 'विश्वविद्यालय', 'तिरुपति', 'संस्कृत • शास्त्र • शोध', 'संस्कृत और पारंपरिक शास्त्रों में उच्च शिक्षा।'),
    SanskritInstitution('काशी हिन्दू विश्वविद्यालय — संस्कृत विद्या धर्म विज्ञान संकाय', 'विश्वविद्यालय विभाग', 'वाराणसी', 'संस्कृत साहित्य • धर्मशास्त्र', 'संस्कृत और संबंधित विषयों में शिक्षण एवं अनुसंधान।'),
    SanskritInstitution('दिल्ली विश्वविद्यालय — संस्कृत विभाग', 'विश्वविद्यालय विभाग', 'दिल्ली', 'भाषा • साहित्य • शोध', 'संस्कृत भाषा और साहित्य का अकादमिक अध्ययन।'),
    SanskritInstitution('उस्मानिया विश्वविद्यालय — संस्कृत विभाग', 'विश्वविद्यालय विभाग', 'हैदराबाद', 'संस्कृत साहित्य • नाटक', 'संस्कृत अध्ययन, अध्यापन और शोध गतिविधियाँ।'),
    SanskritInstitution('राजस्थान संस्कृत विश्वविद्यालय', 'विश्वविद्यालय', 'जयपुर', 'वेद • मीमांसा • संस्कृत शिक्षा', 'संस्कृत और पारंपरिक ज्ञान-विषयों पर केंद्रित विश्वविद्यालय।'),
    SanskritInstitution('गुरुकुल संस्कृत महाविद्यालय', 'महाविद्यालय', 'हरिद्वार', 'वेदाध्ययन • संस्कृत संभाषण', 'गुरुकुल परंपरा में संस्कृत एवं शास्त्रीय अध्ययन।'),
  ];
  List<SanskritInstitution> get filtered {
    final q = controller.text.trim().toLowerCase();
    return institutions.where((x) => (type == 'सभी' || x.type == type) && (q.isEmpty || '${x.name} ${x.type} ${x.city} ${x.focus}'.toLowerCase().contains(q))).toList();
  }
  @override void dispose() { controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sanskrit Community Directory')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(14), child: TextField(controller: controller, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'संस्था, शहर या विषय खोजें...'))),
      SizedBox(
        height: 45,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          children: ['सभी', 'विश्वविद्यालय', 'विश्वविद्यालय विभाग', 'महाविद्यालय']
              .map((v) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(v),
                      selected: type == v,
                      onSelected: (_) => setState(() => type = v),
                    ),
                  ))
              .toList(),
        ),
      ),
      Expanded(child: ListView.builder(padding: const EdgeInsets.all(13), itemCount: filtered.length, itemBuilder: (context, i) {
        final x = filtered[i];
        return Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 10), child: ListTile(
          leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.account_balance, color: gold)),
          title: Text(x.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
          subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text('${x.type} • ${x.city}\n${x.focus}\n${x.description}', style: const TextStyle(height: 1.35))),
          isThreeLine: true, trailing: const Icon(Icons.info_outline, color: blue),
          onTap: () => showDialog(context: context, builder: (_) => AlertDialog(title: Text(x.name), content: Text('${x.type}\n${x.city}\n\n${x.description}\n\nविषय: ${x.focus}\n\nयह directory demo entries पर आधारित है; आधिकारिक संपर्क विवरण बाद में जोड़े जाएंगे.'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('बंद करें'))])),
        ));
      })),
      const Padding(padding: EdgeInsets.all(10), child: Text('Directory में अभी sample entries हैं। संस्था की आधिकारिक जानकारी और संपर्क विवरण बाद में verify करके जोड़े जाएंगे।', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.black54))),
    ]),
  );
}

class NetworkingDashboardScreen extends StatelessWidget {
  const NetworkingDashboardScreen({super.key});
  @override Widget build(BuildContext context) {
    final people = _repositoryList<NetworkPerson>(AppRepositories.instance.connections, [
      NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', badgeType: VerifiedBadgeStyle.academic, connected: true),
      NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली', connected: true),
      NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली'),
      NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
    ]);
    final connected = people.where((p) => p.connected).length;
    return Scaffold(appBar: AppBar(title: const Text('Networking Dashboard')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(18)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('संस्कृत जगत से जुड़ें', style: TextStyle(color: gold, fontSize: 21, fontWeight: FontWeight.bold)), SizedBox(height: 6), Text('अपने विचार साझा करें, विद्वानों से परिचित हों और संस्कृत समुदाय को मजबूत बनाएं।', style: TextStyle(color: Colors.white, height: 1.4))])),
      const SizedBox(height: 15), Row(children: [Expanded(child: _metric('Community profiles', '${people.length}', Icons.people_alt_outlined)), const SizedBox(width: 10), Expanded(child: _metric('Your connections', '$connected', Icons.hub_outlined))]),
      const SizedBox(height: 18), const Text('Quick Actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 8),
      _action(context, Icons.search, 'Advanced People Search', 'नाम, विषय, संस्था और शहर से खोजें', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfessionalSearchScreen()))),
      _action(context, Icons.person_add_alt_1, 'Manage Connection Requests', 'Received और sent requests देखें', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionRequestsScreen()))),
      _action(context, Icons.account_balance, 'Institution Directory', 'Sanskrit universities और institutions खोजें', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SanskritInstitutionDirectoryScreen()))),
      _action(context, Icons.event_available_outlined, 'Events & Competitions', 'सम्मेलन, संगोष्ठी, कार्यशाला और प्रतियोगिताएँ देखें', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsCompetitionsScreen()))),
      _action(context, Icons.auto_awesome, 'Sanskrit AI Assistant', 'व्याकरण, श्लोक, अर्थ और अनुवाद के लिए सहायता', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SanskritAIAssistantScreen()))),
      _action(context, Icons.people_outline, 'Explore Connections', 'Sanskrit community के सदस्यों से परिचित हों', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionsScreen()))),
      _action(context, Icons.notifications_none, 'Notifications', 'अपनी networking activity देखें', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
      const SizedBox(height: 12), const Text('Profile tip: अपनी शिक्षा, विशेषज्ञता, संस्था, स्थान और रुचियाँ पूरी भरें ताकि दूसरे Sanskrit-premi आपको आसानी से खोज सकें।', style: TextStyle(color: Colors.black54, height: 1.4)),
      const SizedBox(height: 12), const Text('V30 final polish note: सभी प्रमुख sections को dashboard और navigation से जोड़ा गया है। Dashboard metrics, requests और directory entries sample/local data पर आधारित हैं। वास्तविक multi-user sync और notifications के लिए Supabase backend connection आवश्यक होगा।', style: TextStyle(fontSize: 11, color: Colors.black45)),
    ]));
  }
  static Widget _metric(String title, String value, IconData icon) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: blue), const SizedBox(height: 8), Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy)), Text(title, style: const TextStyle(fontSize: 11, color: Colors.black54))]));
  static Widget _action(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: CircleAvatar(backgroundColor: gold.withOpacity(.22), child: Icon(icon, color: navy)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)), subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)), trailing: const Icon(Icons.chevron_right), onTap: onTap));
}

// Legacy V7 feed widget retained for compatibility.
class FeedPost extends StatefulWidget {
  final String name, role, text, tags;
  const FeedPost({super.key, required this.name, required this.role, required this.text, required this.tags});
  @override State<FeedPost> createState() => _FeedPostState();
}
class _FeedPostState extends State<FeedPost> {
  bool liked = false;
  @override Widget build(BuildContext context) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 13), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(widget.role, style: const TextStyle(fontSize: 12, color: Colors.black54))])), const Icon(Icons.more_horiz)]),
    const SizedBox(height: 13), Text(widget.text, style: const TextStyle(height: 1.4)), const SizedBox(height: 9),
    Text(widget.tags, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
    const Divider(height: 22),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      TextButton.icon(onPressed: () => setState(() => liked = !liked), icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined, color: liked ? blue : Colors.black54), label: Text(liked ? 'Liked' : 'Like')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.mode_comment_outlined), label: const Text('Comment')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.share_outlined), label: const Text('Share')),
    ]),
  ])));
}


class _EmptyInfo extends StatelessWidget {
  final String text;
  const _EmptyInfo(this.text);
  @override Widget build(BuildContext context) => Text(text, style: const TextStyle(color: Colors.black54, height: 1.4));
}
class SimpleScreen extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const SimpleScreen({super.key, required this.title, required this.subtitle, required this.icon});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 68, color: blue), const SizedBox(height: 15), Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center), const SizedBox(height: 15), const Chip(label: Text('शीघ्रमेव • Coming soon'))]))));
}
