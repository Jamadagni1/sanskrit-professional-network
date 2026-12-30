// V34.1 — Profile, navigation, localization and event ownership refinements
import 'dart:async';
import 'dart:typed_data';
import 'dart:io' as io;
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
// V30.0: Profile/network media, events social actions, messaging fixes and persistent Help Center.
// Launcher icon source: assets/sanskrit_network_logo.png (configured in pubspec.yaml).
// Supabase credentials are configured in the project build. Guest-only sample interactions remain local; signed-in features use Supabase.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final preferences = await SharedPreferences.getInstance();
    appLanguage.value = preferences.getString('app_language') ?? appLanguage.value;
  } catch (e) {
    debugPrint('Language preference load failed: $e');
  }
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
const Map<String, String> _hindiLabels = {
  'Home Feed':'होम फ़ीड','Connections':'सम्बन्ध','My Profile & Portfolio':'मेरी प्रोफ़ाइल और पोर्टफोलियो','Messages':'संदेश','Jobs & Opportunities':'नौकरियाँ और अवसर','Saved Posts':'सहेजी गई पोस्ट','Settings':'सेटिंग्स','About the Platform':'मंच के बारे में','Notifications':'सूचनाएँ','App Language':'ऐप की भाषा','Choose Language':'भाषा चुनें','Choose your preferred language':'अपनी पसंदीदा भाषा चुनें','Continue':'आगे बढ़ें','Recent conversations':'हाल की बातचीत','unread':'अपठित','chats':'चैट','Edit message':'संदेश संपादित करें','Reply':'जवाब दें','Delete for me':'मेरे लिए हटाएँ','Delete for everyone':'सबके लिए हटाएँ','Cancel':'रद्द करें','Long press for options':'विकल्पों के लिए देर तक दबाएँ','Edit Post':'पोस्ट संपादित करें','Save':'सहेजें','Comments':'टिप्पणियाँ','Comment':'टिप्पणी','Share Post':'पोस्ट साझा करें','Logout (Demo)':'लॉगआउट (डेमो)','Privacy':'गोपनीयता','Preferences':'प्राथमिकताएँ','Like':'पसंद','Share':'साझा करें','Photo':'फ़ोटो','Video':'वीडियो','Article':'लेख','Event':'कार्यक्रम','Comment भेजें':'टिप्पणी भेजें','नई पोस्ट बनाएँ':'नई पोस्ट बनाएँ','आज आप क्या साझा करना चाहेंगे?':'आज आप क्या साझा करना चाहेंगे?'
};
const Map<String, String> _englishLabels = {
  'Home Feed':'Home Feed','Connections':'Connections','My Profile & Portfolio':'My Profile & Portfolio','Messages':'Messages','Jobs & Opportunities':'Jobs & Opportunities','Saved Posts':'Saved Posts','Settings':'Settings','About the Platform':'About the Platform','Notifications':'Notifications','App Language':'App Language','Choose Language':'Choose Language','Choose your preferred language':'Choose your preferred language','Continue':'Continue','Recent conversations':'Recent conversations','unread':'unread','chats':'chats','Edit message':'Edit message','Reply':'Reply','Delete for me':'Delete for me','Delete for everyone':'Delete for everyone','Cancel':'Cancel','Long press for options':'Long press for options','Edit Post':'Edit Post','Save':'Save','Comments':'Comments','Comment':'Comment','Share Post':'Share Post','Logout (Demo)':'Logout (Demo)','Privacy':'Privacy','Preferences':'Preferences','Like':'Like','Share':'Share','Photo':'Photo','Video':'Video','Article':'Article','Event':'Event','Comment भेजें':'Send Comment','नई पोस्ट बनाएँ':'Create a post','आज आप क्या साझा करना चाहेंगे?':'What would you like to share today?'
};
const Map<String, String> _sanskritLabels = {
  'Home Feed':'मुख्यप्रवाहः','Connections':'सम्बन्धाः','My Profile & Portfolio':'मम परिचयः','Messages':'सन्देशाः','Jobs & Opportunities':'कार्यावसराः','Saved Posts':'सञ्चितलेखाः','Settings':'व्यवस्थाः','About the Platform':'मञ्चविषये','Notifications':'सूचनाः','App Language':'अनुप्रयोगभाषा','Choose Language':'भाषां चिनुत','Choose your preferred language':'स्वप्रियभाषां चिनुत','Continue':'अग्रे गच्छतु','Recent conversations':'अद्यतनसंवादाः','unread':'अपठितम्','chats':'संवादाः','Edit message':'सन्देशं सम्पादयतु','Reply':'प्रत्युत्तरं ददातु','Delete for me':'मम कृते निष्कासयतु','Delete for everyone':'सर्वेषां कृते निष्कासयतु','Cancel':'निरस्यतु','Long press for options':'विकल्पार्थं दीर्घं स्पृशतु','Edit Post':'लेखं सम्पादयतु','Save':'रक्षतु','Comments':'टिप्पण्यः','Comment':'टिप्पणी','Share Post':'लेखं वितरतु','Logout (Demo)':'निर्गमनम्','Privacy':'गोपनीयता','Preferences':'प्राथमिकताः','Like':'रोचते','Share':'वितरतु','Photo':'चित्रम्','Video':'चलच्चित्रम्','Article':'लेखः','Event':'कार्यक्रमः','Comment भेजें':'टिप्पणीं प्रेषयतु','नई पोस्ट बनाएँ':'नूतनं लेखं रचयतु','आज आप क्या साझा करना चाहेंगे?':'अद्य किं साझा कर्तुम् इच्छसि?'
};
// V28 complete UI label dictionaries. Names, dates, sample posts and user-entered
// content intentionally remain unchanged; these maps translate interface copy.
const Map<String, String> _hindiUi = {'परिचय | About':'परिचय','विशेषज्ञता | Specialization':'विशेषज्ञता','आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।':'आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।','My Profile':'मेरी प्रोफ़ाइल',
'सम्बन्धाः एवं नेटवर्क':'सम्बन्ध एवं नेटवर्क',
'संस्कृत समुदाय':'संस्कृत समुदाय','आपके सम्बन्ध':'आपके सम्बन्ध','आपके अनुयायी':'आपके अनुयायी','जिन्हें आप Follow करते हैं':'जिन्हें आप फ़ॉलो करते हैं','आपके लिए सुझाव':'आपके लिए सुझाव',
'सम्बन्ध':'सम्बन्ध','सुझाव':'सुझाव','परिणाम':'परिणाम','My Profile & Portfolio':'मेरी प्रोफ़ाइल','University / Institution':'विश्वविद्यालय / संस्था','Professional Headline':'व्यावसायिक परिचय','City / Location':'शहर / स्थान','About / परिचय':'परिचय','अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।':'अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।','Sanskrit Specialization / विशेषज्ञता':'संस्कृत विशेषज्ञता','Languages':'भाषाएँ','Edit Professional Profile':'प्रोफ़ाइल संपादित करें','Basic Profile Information':'मूल प्रोफ़ाइल जानकारी','Professional & Academic Details':'व्यावसायिक एवं शैक्षणिक विवरण','सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक रिकॉर्ड जोड़ सकते हैं।':'सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक विवरण जोड़ सकते हैं।','Save Profile & Details':'प्रोफ़ाइल और विवरण सहेजें','Saving...':'सहेजा जा रहा है…','Add':'जोड़ें','अभी कोई विवरण नहीं जोड़ा गया।':'अभी कोई विवरण नहीं जोड़ा गया।',

'मम परिचयः':'मेरी प्रोफ़ाइल', 'My Posts & Updates':'मेरी पोस्ट और अपडेट', 'Professional Details | व्यावसायिक विवरण':'व्यावसायिक जानकारी','Request Sent':'अनुरोध भेजा गया','Accept Request':'अनुरोध स्वीकार करें','Discussion & Comments':'चर्चा और टिप्पणियाँ','Interested Members':'रुचि रखने वाले सदस्य','Profile available nahi hai.':'प्रोफ़ाइल उपलब्ध नहीं है।','Profile Count Privacy':'प्रोफ़ाइल आँकड़ों की गोपनीयता','Everyone':'सभी','Only me':'केवल मैं','Help Center Support':'सहायता केंद्र चैट',
'Follow':'फ़ॉलो करें','Following':'फ़ॉलो कर रहे हैं','Connected':'जुड़े हुए','Connect':'जुड़ें','Request Sent · Cancel':'अनुरोध भेजा • रद्द करें','Accept':'स्वीकार करें','Decline':'अस्वीकार करें','Edit Comment':'टिप्पणी संपादित करें','Delete comment':'टिप्पणी हटाएँ','Edit Event':'कार्यक्रम संपादित करें','Delete Event':'कार्यक्रम हटाएँ','Delete Event?':'कार्यक्रम हटाएँ?','Submit':'जमा करें','Admin Support':'एडमिन सहायता','Close ticket':'टिकट बंद करें','post':'पोस्ट',

'My Support Tickets':'मेरे सहायता टिकट','Chat with Admin':'एडमिन से चैट करें','General Help':'सामान्य सहायता','Reopen ticket':'टिकट फिर खोलें','Open':'खुला','In Progress':'कार्य प्रगति पर','Resolved':'समाधान हो गया','Closed':'बंद','Like / Comment':'पसंद / टिप्पणी','Event Details':'कार्यक्रम का विवरण','Organizer':'आयोजक','Profile':'प्रोफ़ाइल','Frequently Asked Questions':'अक्सर पूछे जाने वाले प्रश्न','Choose a support category':'सहायता श्रेणी चुनें','How can we help you?':'हम आपकी कैसे सहायता कर सकते हैं?','Support request':'सहायता अनुरोध','Ticket':'टिकट','Admin Support Dashboard':'एडमिन सहायता डैशबोर्ड','Support chat':'सहायता चैट','Posts & Updates':'पोस्ट और अपडेट','No public posts':'कोई सार्वजनिक पोस्ट नहीं',
'Academic Leadership':'शैक्षणिक नेतृत्व','Academic Professional':'शैक्षणिक विशेषज्ञ','Doctoral Researcher':'पीएचडी शोधकर्ता','Student':'विद्यार्थी','Share post':'पोस्ट साझा करें','Professional Profile':'व्यावसायिक प्रोफ़ाइल','Online':'ऑनलाइन','Posts':'पोस्ट','Connections':'सम्बन्ध','Followers':'अनुयायी','Messages':'संदेश','Edit message':'संदेश संपादित करें','Delete message?':'संदेश हटाएँ?','Take a photo':'फ़ोटो लें','Choose from gallery':'गैलरी से चुनें',
'Sanskrit Network': 'संस्कृत नेटवर्क',
'स्वागतम्!': 'स्वागतम्!',
'संस्कृत-जगत के professionals से जुड़ें।': 'संस्कृत जगत के पेशेवरों से जुड़ें।',
'Login': 'लॉगिन',
'Register': 'पंजीकरण',
'अपनी भूमिका चुनें': 'अपनी भूमिका चुनें',
'Forgot password?': 'पासवर्ड भूल गए?',
'Email address': 'ईमेल पता',
'Password': 'पासवर्ड',
'Create Account': 'खाता बनाएँ',
'Continue': 'आगे बढ़ें',
'Home': 'होम',



'Jobs': 'नौकरियाँ',
'Events & Competitions': 'कार्यक्रम एवं प्रतियोगिताएँ',
'Sanskrit AI Assistant': 'संस्कृत AI सहायक',
'Notifications': 'सूचनाएँ',
'Mark all read': 'सभी पढ़े हुए करें',
'Share Post': 'पोस्ट साझा करें',
'पोस्ट में कुछ लिखें या attachment चुनें।': 'पोस्ट में कुछ लिखें या फ़ाइल चुनें।',
'Cancel': 'रद्द करें',
'Save': 'सहेजें',
'Edit comment': 'टिप्पणी संपादित करें',
'Delete comment?': 'टिप्पणी हटाएँ?',
'यह comment आपकी demo feed से हट जाएगा।': 'यह टिप्पणी आपकी डेमो फ़ीड से हट जाएगी।',
'Delete': 'हटाएँ',
'Post translation': 'पोस्ट का अनुवाद',
'OK': 'ठीक है',
'अभी कोई comment नहीं है। पहले comment करें।': 'अभी कोई टिप्पणी नहीं है। पहली टिप्पणी करें।',

'Comment भेजें': 'टिप्पणी भेजें',
'आज आप क्या साझा करना चाहेंगे?': 'आज आप क्या साझा करना चाहेंगे?',
'Photo': 'फ़ोटो',
'Video': 'वीडियो',
'Article': 'लेख',
'Event': 'कार्यक्रम',
'आपके लिए': 'आपके लिए',
'इस श्रेणी में अभी कोई पोस्ट नहीं है।': 'इस श्रेणी में अभी कोई पोस्ट नहीं है।',
'Edit post': 'पोस्ट संपादित करें',
'Delete post': 'पोस्ट हटाएँ',
'Translate post': 'पोस्ट का अनुवाद करें',
'Comment': 'टिप्पणी',
'Share': 'साझा करें',
'Demo media preview': 'मीडिया का डेमो पूर्वावलोकन',
'Saved Posts | सुरक्षित पोस्ट': 'सहेजी गई पोस्ट',
'अभी कोई पोस्ट सुरक्षित नहीं है।': 'अभी कोई पोस्ट सहेजी नहीं गई है।',
'Feed में bookmark icon दबाकर पोस्ट यहाँ जोड़ें।': 'पोस्ट को यहाँ जोड़ने के लिए फ़ीड में बुकमार्क दबाएँ।',
'Remove saved post': 'सहेजी गई पोस्ट हटाएँ',
'Notifications | सूचनाएँ': 'सूचनाएँ',
'अभी कोई notification नहीं है।': 'अभी कोई सूचना नहीं है।',
'नई Job पोस्ट करें (Demo)': 'नई नौकरी पोस्ट करें (डेमो)',
'Publish Job': 'नौकरी प्रकाशित करें',
'Jobs & Opportunities': 'नौकरियाँ और अवसर',
'Saved Jobs': 'सहेजी गई नौकरियाँ',
'My Applications': 'मेरे आवेदन',
'संस्कृत जगत में अपना अगला अवसर खोजें': 'संस्कृत जगत में अपना अगला अवसर खोजें',
'Teaching • Research • Translation • Content • Online Classes': 'शिक्षण • शोध • अनुवाद • लेखन • ऑनलाइन कक्षाएँ',
'उपलब्ध अवसर': 'उपलब्ध अवसर',
'कोई Job नहीं मिली। Search या filter बदलकर देखें।': 'कोई नौकरी नहीं मिली। खोज या फ़िल्टर बदलकर देखें।',

'Profile link copied (Demo).': 'प्रोफ़ाइल लिंक कॉपी हो गया (डेमो)।',

'Profile update हो गई। (Demo session)': 'प्रोफ़ाइल अपडेट हो गई। (डेमो सत्र)',
'Save Profile': 'प्रोफ़ाइल सहेजें',

'Video Portfolio': 'वीडियो पोर्टफोलियो',
'बंद करें': 'बंद करें',
'Verified Badge Preview • Demo': 'सत्यापित बैज पूर्वावलोकन • डेमो',
'Edit Profile': 'प्रोफ़ाइल संपादित करें',
'Profile Strength': 'प्रोफ़ाइल पूर्णता',
'अपनी शिक्षा, कौशल, प्रमाणपत्र और portfolio जोड़कर profile पूरी करें।': 'अपनी शिक्षा, कौशल, प्रमाणपत्र और पोर्टफोलियो जोड़कर प्रोफ़ाइल पूरी करें।',
'Privacy & Security': 'गोपनीयता एवं सुरक्षा',
'Profile Privacy': 'प्रोफ़ाइल गोपनीयता',
'Public Profile': 'सार्वजनिक प्रोफ़ाइल',
'Allow other members to view your profile': 'अन्य सदस्यों को आपकी प्रोफ़ाइल देखने दें',
'Show Activity': 'गतिविधि दिखाएँ',
'Show your posts and activity on your profile': 'अपनी पोस्ट और गतिविधियाँ प्रोफ़ाइल पर दिखाएँ',
'Show Profile Photo': 'प्रोफ़ाइल फ़ोटो दिखाएँ',
'Allow others to see your profile photo': 'दूसरों को आपकी प्रोफ़ाइल फ़ोटो देखने दें',
'Posts & Presence': 'पोस्ट और ऑनलाइन स्थिति',
'Public Posts': 'सार्वजनिक पोस्ट',
'When off, new posts are intended for connections only': 'बंद होने पर नई पोस्ट केवल आपके कनेक्शनों के लिए होंगी',
'Show Online Status': 'ऑनलाइन स्थिति दिखाएँ',
'Let connections see when you are online': 'कनेक्शनों को आपकी ऑनलाइन स्थिति देखने दें',
'Messaging Privacy': 'संदेश गोपनीयता',
'Messages from Everyone': 'सभी से संदेश',
'Turn off to limit messages to your connections': 'बंद करने पर केवल आपके कनेक्शन संदेश भेज सकेंगे',
'Blocked Users': 'ब्लॉक किए गए उपयोगकर्ता',
'Manage Blocked Users': 'ब्लॉक किए गए उपयोगकर्ता प्रबंधित करें',
'Block a user (Demo)': 'किसी उपयोगकर्ता को ब्लॉक करें (डेमो)',
'Block': 'ब्लॉक करें',
'Unblock': 'अनब्लॉक करें',
'Report a Profile or Post': 'प्रोफ़ाइल या पोस्ट की रिपोर्ट करें',
'Send a report to the support team': 'सहायता टीम को रिपोर्ट भेजें',
'Password & Account Security': 'पासवर्ड और खाता सुरक्षा',
'Password reset and account options': 'पासवर्ड रीसेट और खाते के विकल्प',
'Valid email address enter karein.': 'सही ईमेल पता दर्ज करें।',
'Password & Security': 'पासवर्ड और सुरक्षा',
'Account Security': 'खाता सुरक्षा',
'Active Sessions': 'सक्रिय सत्र',
'Deactivate Account': 'खाता निष्क्रिय करें',
'Account Deactivation': 'खाता निष्क्रिय करना',
'Close': 'बंद करें',
'Contact Support': 'सहायता से संपर्क करें',
'Help Center | सहायता केंद्र': 'सहायता केंद्र',




'How can I update my profile?': 'मैं अपनी प्रोफ़ाइल कैसे अपडेट करूँ?',
'How do I apply for a job?': 'मैं नौकरी के लिए आवेदन कैसे करूँ?',
'How can I request scholar verification?': 'मैं विद्वान सत्यापन का अनुरोध कैसे करूँ?',
'Admin Support Chat': 'एडमिन सहायता चैट',
'Support Ticket': 'सहायता टिकट',

'Share Image (Demo)': 'चित्र साझा करें (डेमो)',
'Share Document (Demo)': 'दस्तावेज़ साझा करें (डेमो)',

'Send Admin Reply': 'एडमिन का जवाब भेजें',
'Mark Resolved': 'समाधान पूरा चिह्नित करें',
'Scholar Verification': 'विद्वान सत्यापन',
'Verified Scholar & Teacher': 'सत्यापित विद्वान एवं शिक्षक',
'Verification Categories': 'सत्यापन श्रेणियाँ',
'Apply for Verification': 'सत्यापन के लिए आवेदन करें',
'Document Details': 'दस्तावेज़ विवरण',
'Submit Verification Application': 'सत्यापन आवेदन जमा करें',
'अभी कोई आवेदन नहीं है।': 'अभी कोई आवेदन नहीं है।',
'Under Review': 'समीक्षाधीन',
'Request Info': 'जानकारी माँगें',
'Approve & Issue Badge': 'स्वीकृत करें और बैज जारी करें',
'Reject': 'अस्वीकार करें',
'Settings | सेटिंग्स': 'सेटिंग्स',
'App Preferences': 'ऐप प्राथमिकताएँ',
'अपने account और app अनुभव को नियंत्रित करें।': 'अपने खाते और ऐप अनुभव को नियंत्रित करें।',
'Push Notifications': 'पुश सूचनाएँ',
'App में नई गतिविधियों की सूचना': 'ऐप में नई गतिविधियों की सूचना',
'Email Notifications': 'ईमेल सूचनाएँ',
'ईमेल द्वारा अपडेट प्राप्त करें': 'ईमेल द्वारा अपडेट प्राप्त करें',
'Privacy Controls': 'गोपनीयता नियंत्रण',
'Data Source': 'डेटा स्रोत',
'About': 'ऐप के बारे में',
'Logout (Demo)': 'लॉगआउट (डेमो)',
'शीघ्रमेव • Coming soon': 'जल्द आ रहा है',
'Choose your language':'अपनी भाषा चुनें','Language updated for this session':'इस सत्र के लिए भाषा बदल दी गई','Interested ✓':'रुचि है ✓','I’m Interested':'मुझे रुचि है','Liked':'पसंद किया','All':'सभी','All roles':'सभी भूमिकाएँ','All locations':'सभी स्थान','All institutions':'सभी संस्थाएँ','Send':'भेजें','Search':'खोजें','Apply':'आवेदन करें','Apply Now':'अभी आवेदन करें','Save job':'नौकरी सहेजें','Remove saved job':'सहेजी गई नौकरी हटाएँ','Withdraw application':'आवेदन वापस लें','Post a Job':'नौकरी पोस्ट करें','Career tools':'करियर टूल्स','Report / Safety':'रिपोर्ट / सुरक्षा','Account / Login':'खाता / लॉगिन'
};
const Map<String, String> _englishUi = {'परिचय | About':'About','विशेषज्ञता | Specialization':'Specialization','आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।':'Your published posts will appear here.','My Profile':'My Profile',
'सम्बन्धाः एवं नेटवर्क':'Connections & Network','संस्कृत समुदाय':'Sanskrit Community','आपके सम्बन्ध':'Your Connections','आपके अनुयायी':'Your Followers','जिन्हें आप Follow करते हैं':'Following','आपके लिए सुझाव':'Suggestions','सम्बन्ध':'Connections','सुझाव':'Suggestions','परिणाम':'results','मम परिचयः':'My Profile','University / Institution':'University / Institution','Professional Headline':'Professional Headline','City / Location':'City / Location','About / परिचय':'About','अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।':'Write about yourself, your interests, goals and expertise.','Sanskrit Specialization / विशेषज्ञता':'Sanskrit Specialization','Languages':'Languages','Edit Professional Profile':'Edit Profile','Basic Profile Information':'Basic Profile Information','Professional & Academic Details':'Professional & Academic Details','सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक रिकॉर्ड जोड़ सकते हैं।':'All details are optional. Tap + to add multiple entries.','Save Profile & Details':'Save Profile & Details','Saving...':'Saving…','Add':'Add','अभी कोई विवरण नहीं जोड़ा गया।':'No details added yet.',

 'My Posts & Updates':'My Posts & Updates', 'Professional Details | व्यावसायिक विवरण':'Professional Details','Request Sent':'Request Sent','Accept Request':'Accept Request','Discussion & Comments':'Discussion & Comments','Interested Members':'Interested Members','Profile available nahi hai.':'Profile is not available.','Profile Count Privacy':'Profile Count Privacy','Everyone':'Everyone','Only me':'Only me',
'Follow':'Follow','Following':'Following','Connected':'Connected','Connect':'Connect','Request Sent · Cancel':'Request Sent · Cancel','Accept':'Accept','Decline':'Decline','Edit Comment':'Edit Comment','Delete comment':'Delete comment','Edit Event':'Edit Event','Delete Event':'Delete Event','Delete Event?':'Delete Event?','Submit':'Submit','Admin Support':'Admin Support','post':'post',

'My Support Tickets':'My Support Tickets','Chat with Admin':'Chat with Admin','General Help':'General Help','Close ticket':'Close ticket','Reopen ticket':'Reopen ticket','Open':'Open','In Progress':'In Progress','Resolved':'Resolved','Closed':'Closed','Like / Comment':'Like / Comment','Event Details':'Event Details','Organizer':'Organizer','Profile':'Profile','Frequently Asked Questions':'Frequently Asked Questions','Choose a support category':'Choose a support category','How can we help you?':'How can we help you?','Support request':'Support request','Ticket':'Ticket','Admin Support Dashboard':'Admin Support Dashboard','Help Center Support':'Help Center Support','Support chat':'Support chat','Posts & Updates':'Posts & Updates','No public posts':'No public posts',
'Academic Leadership':'Academic Leadership','Academic Professional':'Academic Professional','Doctoral Researcher':'Doctoral Researcher','Student':'Student','Share post':'Share post','Professional Profile':'Professional Profile','Online':'Online','Posts':'Posts','Followers':'Followers','Take a photo':'Take a photo','Choose from gallery':'Choose from gallery',
'संस्कृत व्यावसायिक मंच': 'Sanskrit Professional Network',
'ज्ञानम् • संवादः • सहयोगः': 'Knowledge • Dialogue • Collaboration',
'स्वागतम्!': 'Welcome!',
'संस्कृत-जगत के professionals से जुड़ें।': 'Connect with professionals in the Sanskrit world.',
'अपनी भूमिका चुनें': 'Choose your role',
'पूरा नाम': 'Full name',
'अपना संस्कृत प्रश्न लिखें...': 'Type your Sanskrit question...',
'सन्देशाः': 'Messages',
'हाल की बातचीत': 'Recent conversations',
'कोई बातचीत नहीं मिली।': 'No conversations found.',
'कोई परिणाम नहीं मिला। खोज बदलकर देखें।': 'No results found. Try changing your search.',
'कोई प्रोफ़ाइल नहीं मिली': 'No profiles found',
'खोज शब्द या फ़िल्टर बदलकर पुनः प्रयास करें।': 'Try changing your search term or filters.',
'नई पोस्ट बनाएँ': 'Create a post',
'पोस्ट में कुछ लिखें या attachment चुनें।': 'Write something or choose an attachment.',
'अभी कोई comment नहीं है। पहले comment करें।': 'No comments yet. Be the first to comment.',
'आज आप क्या साझा करना चाहेंगे?': 'What would you like to share today?',
'आपके लिए': 'For you',
'इस श्रेणी में अभी कोई पोस्ट नहीं है।': 'There are no posts in this category yet.',
'अभी कोई पोस्ट सुरक्षित नहीं है।': 'No posts saved yet.',
'Feed में bookmark icon दबाकर पोस्ट यहाँ जोड़ें।': 'Tap the bookmark icon in the feed to save posts here.',
'अभी कोई notification नहीं है।': 'No notifications yet.',
'संस्कृत जगत में अपना अगला अवसर खोजें': 'Find your next opportunity in the Sanskrit world',
'उपलब्ध अवसर': 'Available opportunities',
'कोई Job नहीं मिली। Search या filter बदलकर देखें।': 'No jobs found. Change your search or filters.',
'अभी कोई Job सुरक्षित नहीं है।': 'No jobs saved yet.',
'अभी आपने किसी Job के लिए आवेदन नहीं किया है।': 'You have not applied for any jobs yet.',

'विशेषज्ञता': 'Specialization',
'स्थान': 'Location',
'प्रोफ़ाइल परिचय': 'Profile introduction',
'अपने बारे में': 'About yourself',
'Edit Profile': 'Edit Profile',
'Profile Strength': 'Profile Strength',
'अपनी शिक्षा, कौशल, प्रमाणपत्र और portfolio जोड़कर profile पूरी करें।': 'Complete your profile by adding education, skills, certificates and portfolio.',
'Privacy & Security': 'Privacy & Security',
'Profile Privacy': 'Profile Privacy',
'सार्वजनिक प्रोफ़ाइल': 'Public Profile',
'अन्य सदस्यों को आपकी प्रोफ़ाइल देखने दें': 'Allow other members to view your profile',
'गतिविधि दिखाएँ': 'Show Activity',
'अपनी पोस्ट और गतिविधियाँ प्रोफ़ाइल पर दिखाएँ': 'Show your posts and activity on your profile',
'प्रोफ़ाइल फ़ोटो दिखाएँ': 'Show Profile Photo',
'पोस्ट और ऑनलाइन स्थिति': 'Posts & Presence',
'सार्वजनिक पोस्ट': 'Public Posts',
'ऑनलाइन स्थिति दिखाएँ': 'Show Online Status',
'संदेश गोपनीयता': 'Messaging Privacy',
'ब्लॉक किए गए उपयोगकर्ता': 'Blocked Users',
'पासवर्ड और खाता सुरक्षा': 'Password & Account Security',
'सहायता केंद्र': 'Help Center',
'अक्सर पूछे जाने वाले प्रश्न': 'Frequently Asked Questions',
'सत्यापन श्रेणियाँ': 'Verification Categories',
'अभी कोई आवेदन नहीं है।': 'No applications yet.',
'सेटिंग्स': 'Settings',
'ऐप प्राथमिकताएँ': 'App Preferences',
'अपने खाते और ऐप अनुभव को नियंत्रित करें।': 'Manage your account and app experience.',
'पुश सूचनाएँ': 'Push Notifications',
'ईमेल सूचनाएँ': 'Email Notifications',
'गोपनीयता नियंत्रण': 'Privacy Controls',
'डेटा स्रोत': 'Data Source',
'जल्द आ रहा है': 'Coming soon',
'भाषा चुनें': 'Choose Language',
'अपनी भाषा चुनें': 'Choose your language',
'आगे बढ़ें': 'Continue',
'मेरी प्रोफ़ाइल और पोर्टफोलियो': 'My Profile & Portfolio',
'नौकरियाँ और अवसर': 'Jobs & Opportunities',
'सहेजी गई पोस्ट': 'Saved Posts',
'मंच के बारे में': 'About the Platform',
'सूचनाएँ': 'Notifications',
'ऐप की भाषा': 'App Language',
'अपनी पसंदीदा भाषा चुनें': 'Choose your preferred language',
'अपठित': 'unread',
'चैट': 'chats',
'संदेश संपादित करें': 'Edit message',
'जवाब दें': 'Reply',
'मेरे लिए हटाएँ': 'Delete for me',
'सबके लिए हटाएँ': 'Delete for everyone',
'विकल्पों के लिए देर तक दबाएँ': 'Long press for options',
'पोस्ट संपादित करें': 'Edit Post',
'सहेजें': 'Save',
'टिप्पणियाँ': 'Comments',
'टिप्पणी': 'Comment',
'पोस्ट साझा करें': 'Share Post',
'लॉगआउट (डेमो)': 'Logout (Demo)',
'गोपनीयता': 'Privacy',
'प्राथमिकताएँ': 'Preferences',
'पसंद': 'Like',
'साझा करें': 'Share',
'फ़ोटो': 'Photo',
'लेख': 'Article',
'कार्यक्रम': 'Event',
'टिप्पणी भेजें': 'Send Comment',
'मुख्यप्रवाहः': 'Home Feed',
'सम्बन्धाः': 'Connections',
'कार्यावसराः': 'Jobs & Opportunities',
'सञ्चितलेखाः': 'Saved Posts',
'व्यवस्थाः': 'Settings',
'मञ्चविषये': 'About the Platform',
'सूचनाः': 'Notifications',
'अनुप्रयोगभाषा': 'App Language',
'भाषां चिनुत': 'Choose Language',
'स्वप्रियभाषां चिनुत': 'Choose your preferred language',
'अग्रे गच्छतु': 'Continue',
'अद्यतनसंवादाः': 'Recent conversations',
'अपठितम्': 'unread',
'संवादाः': 'chats',
'सन्देशं सम्पादयतु': 'Edit message',
'प्रत्युत्तरं ददातु': 'Reply',
'मम कृते निष्कासयतु': 'Delete for me',
'सर्वेषां कृते निष्कासयतु': 'Delete for everyone',
'निरस्यतु': 'Cancel',
'विकल्पार्थं दीर्घं स्पृशतु': 'Long press for options',
'लेखं सम्पादयतु': 'Edit Post',
'रक्षतु': 'Save',
'टिप्पण्यः': 'Comments',
'लेखं वितरतु': 'Share Post',
'निर्गमनम्': 'Logout',
'प्राथमिकताः': 'Preferences',
'रोचते': 'Like',
'वितरतु': 'Share',
'चित्रम्': 'Photo',
'चलच्चित्रम्': 'Video',
'लेखः': 'Article',
'कार्यक्रमः': 'Event',
'शीघ्रमेव • Coming soon': 'Coming soon'
};
const Map<String, String> _sanskritUi = {'Request Sent':'अनुरोधः प्रेषितः','Accept Request':'अनुरोधं स्वीकुरुत','Discussion & Comments':'चर्चा तथा टिप्पण्यः','Interested Members':'रुचिमन्तः सदस्याः','Profile available nahi hai.':'परिचयः उपलब्धः नास्ति।','Profile Count Privacy':'परिचय-सङ्ख्यानां गोपनीयता','Everyone':'सर्वे','Only me':'केवलम् अहम्',
'Follow':'अनुसरणं कुरुत','Following':'अनुसरणं कुर्वन्','Connected':'सम्बद्धः','Connect':'सम्बध्यताम्','Request Sent · Cancel':'अनुरोधः प्रेषितः • निरस्यतु','Accept':'स्वीकुरुत','Decline':'अस्वीकुरुत','Edit Comment':'टिप्पणीं सम्पादयतु','Delete comment':'टिप्पणीं निष्कासयतु','Edit Event':'कार्यक्रमं सम्पादयतु','Delete Event':'कार्यक्रमं निष्कासयतु','Delete Event?':'कार्यक्रमं निष्कासयितुम्?','Submit':'समर्पयतु','Admin Support':'प्रशासकसहायता','post':'लेखः',

'My Support Tickets':'मम सहायता-अनुरोधाः','Chat with Admin':'प्रशासकेन सह संवादः','General Help':'सामान्यसहायता','Close ticket':'अनुरोधं समापयतु','Reopen ticket':'अनुरोधं पुनः उद्घाटयतु','Open':'उद्घाटितम्','In Progress':'प्रचलति','Resolved':'समाधितम्','Closed':'समाप्तम्','Like / Comment':'रोचते / टिप्पणी','Event Details':'कार्यक्रमविवरणम्','Organizer':'आयोजकः','Profile':'परिचयः','Frequently Asked Questions':'प्रायः पृष्टाः प्रश्नाः','Choose a support category':'सहायतावर्गं चिनुत','How can we help you?':'वयं कथं साहाय्यं कुर्मः?','Support request':'सहायतानुरोधः','Ticket':'अनुरोधः','Admin Support Dashboard':'प्रशासक-सहायता-पट्टिका','Help Center Support':'सहायताकेन्द्रम्','Support chat':'सहायतासंवादः','Posts & Updates':'लेखाः तथा नवीनताः','No public posts':'सार्वजनिकलेखाः न सन्ति',
'Academic Leadership':'शैक्षणिकनेतृत्वम्','Academic Professional':'शैक्षणिकविशेषज्ञः','Doctoral Researcher':'शोधार्थी','Student':'विद्यार्थी','Share post':'लेखं वितरतु','Professional Profile':'व्यावसायिकपरिचयः','Online':'अन्तर्जाले','Posts':'लेखाः','Followers':'अनुयायिनः','Take a photo':'चित्रं गृह्णातु','Choose from gallery':'चित्रसङ्ग्रहात् चिनोतु',
'Sanskrit Network': 'संस्कृत-जालम्',
'Sanskrit Professional Network': 'संस्कृत-व्यावसायिक-मञ्चः',
'Welcome!': 'स्वागतम्!',
'Connect with professionals in the Sanskrit world.': 'संस्कृतक्षेत्रस्य व्यावसायिकैः सह सम्बद्धाः भवन्तु।',
'Login': 'प्रवेशः',
'Register': 'पञ्जीकरणम्',
'Choose your role': 'स्वभूमिकां चिनुत',
'Full name': 'पूर्णनाम',
'Email address': 'ईमेल-सङ्केतः',
'Password': 'गुप्तशब्दः',
'Forgot password?': 'गुप्तशब्दं विस्मृतवन्तः?',
'Create Account': 'खातं निर्मातु',
'Continue': 'अग्रे गच्छतु',
'Home Feed': 'मुख्यप्रवाहः',
'Connections': 'सम्बन्धाः',
'My Profile & Portfolio': 'मम परिचयः तथा कार्यसञ्चयः',
'Messages': 'सन्देशाः',
'Jobs & Opportunities': 'कार्यावसराः',
'Saved Posts': 'सञ्चितलेखाः',
'Settings': 'व्यवस्थाः',
'About the Platform': 'मञ्चविषये',
'Notifications': 'सूचनाः',
'App Language': 'अनुप्रयोगभाषा',
'Choose Language': 'भाषां चिनुत',
'Choose your preferred language': 'स्वप्रियभाषां चिनुत',
'Recent conversations': 'अद्यतनसंवादाः',
'unread': 'अपठितम्',
'chats': 'संवादाः',
'Edit message': 'सन्देशं सम्पादयतु',
'Reply': 'प्रत्युत्तरं ददातु',
'Delete for me': 'मम कृते निष्कासयतु',
'Delete for everyone': 'सर्वेषां कृते निष्कासयतु',
'Cancel': 'निरस्यतु',
'Long press for options': 'विकल्पार्थं दीर्घं स्पृशतु',
'Edit Post': 'लेखं सम्पादयतु',
'Save': 'रक्षतु',
'Comments': 'टिप्पण्यः',
'Comment': 'टिप्पणी',
'Share Post': 'लेखं वितरतु',
'Logout (Demo)': 'निर्गमनम्',
'Privacy': 'गोपनीयता',
'Preferences': 'प्राथमिकताः',
'Like': 'रोचते',
'Share': 'वितरतु',
'Photo': 'चित्रम्',
'Video': 'चलच्चित्रम्',
'Article': 'लेखः',
'Event': 'कार्यक्रमः',
'Home': 'गृहम्',

'Jobs': 'कार्यम्',
'Events & Competitions': 'कार्यक्रमाः तथा स्पर्धाः',
'Sanskrit AI Assistant': 'संस्कृत-बुद्धिमत्-सहायकः',
'Help Center': 'सहायताकेन्द्रम्',
'Privacy & Security': 'गोपनीयता तथा सुरक्षा',
'Profile Privacy': 'परिचय-गोपनीयता',
'Public Profile': 'सार्वजनिकः परिचयः',
'Show Activity': 'गतिविधिं दर्शयतु',
'Show Profile Photo': 'परिचयचित्रं दर्शयतु',
'Posts & Presence': 'लेखाः तथा उपस्थितिः',
'Public Posts': 'सार्वजनिकलेखाः',
'Show Online Status': 'अन्तर्जालस्थितिं दर्शयतु',
'Messaging Privacy': 'सन्देश-गोपनीयता',
'Blocked Users': 'अवरुद्ध-उपयोक्तारः',
'Password & Account Security': 'गुप्तशब्दः तथा खातसुरक्षा',
'Account Security': 'खातसुरक्षा',
'Active Sessions': 'सक्रिय-सत्राणि',
'Deactivate Account': 'खातं निष्क्रियं करोतु',
'Contact Support': 'सहायतां सम्पर्कयतु',



'Scholar Verification': 'विद्वत्-प्रमाणीकरणम्',
'Verified Scholar & Teacher': 'प्रमाणितः विद्वान् तथा अध्यापकः',
'Verification Categories': 'प्रमाणीकरण-वर्गाः',
'Apply for Verification': 'प्रमाणीकरणाय आवेदनं करोतु',
'Document Details': 'दस्तावेज-विवरणम्',
'Submit Verification Application': 'प्रमाणीकरण-आवेदनं समर्पयतु',
'Under Review': 'समीक्षाधीनम्',
'Request Info': 'सूचनां याचताम्',
'Approve & Issue Badge': 'अनुमन्यतां तथा चिह्नं प्रदातु',
'Reject': 'निराकरोतु',
'App Preferences': 'अनुप्रयोग-प्राथमिकताः',
'Push Notifications': 'सूचना-सन्देशाः',
'Email Notifications': 'ईमेल-सूचनाः',
'Privacy Controls': 'गोपनीयता-नियन्त्रणानि',
'Data Source': 'दत्तांश-स्रोतः',
'Coming soon': 'शीघ्रम् आगमिष्यति'
};

// Additional V28.3 translations for screens and controls that were previously
// rendered in a fixed language. Hindi remains the source text for these keys.
const Map<String, String> _hindiExtraUi = {
  'सभी':'सभी','लेख':'लेख','कार्यक्रम':'कार्यक्रम','वीडियो':'वीडियो','फोटो':'फ़ोटो',
  'Read more':'और पढ़ें','Show less':'कम दिखाएँ','Apply Now':'अभी आवेदन करें','Applied • Withdraw':'आवेदन किया • वापस लें',
  'संस्कृत जगत में खोजें...':'संस्कृत जगत में खोजें...','व्याकरण • अनुवाद • श्लोक • अध्ययन':'व्याकरण • अनुवाद • श्लोक • अध्ययन',
  'संस्कृत ज्ञान सहायक':'संस्कृत ज्ञान सहायक','नमस्कार! आज आप क्या जानना चाहते हैं?':'नमस्कार! आज आप क्या जानना चाहते हैं?',
  'नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।':'नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।',
  '“विद्या ददाति विनयम्” का अर्थ बताइए':'“विद्या ददाति विनयम्” का अर्थ बताइए',
  'राम शब्द का प्रथमा विभक्ति रूप बताइए':'राम शब्द का प्रथमा विभक्ति रूप बताइए',
  '“नमस्ते” का संस्कृत में प्रयोग समझाइए':'“नमस्ते” का संस्कृत में प्रयोग समझाइए',
  'इस वाक्य का हिन्दी में अनुवाद करें':'इस वाक्य का हिन्दी में अनुवाद करें',
  'अपना संस्कृत प्रश्न लिखें...':'अपना संस्कृत प्रश्न लिखें...','AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।':'AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।',







  'आवेदन वापस लें?':'आवेदन वापस लें?','क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?':'क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?',
  'कृपया आवेदन की पुष्टि करें':'कृपया आवेदन की पुष्टि करें','आप इस पद के लिए आवेदन भेजने जा रहे हैं:':'आप इस पद के लिए आवेदन भेजने जा रहे हैं:',
  'डेमो में आवेदन इसी सत्र में दिखेगा। वास्तविक आवेदन भेजने के लिए backend connect करना होगा।':'डेमो में आवेदन इसी सत्र में दिखेगा। वास्तविक आवेदन भेजने के लिए backend connect करना होगा।',
  'आवेदन की पुष्टि करें':'आवेदन की पुष्टि करें','आवेदन सफलतापूर्वक दर्ज हुआ (Demo)।':'आवेदन सफलतापूर्वक दर्ज हुआ (Demo)।','आवेदन वापस ले लिया गया।':'आवेदन वापस ले लिया गया।',
  'About Sanskrit Professional Network':'Sanskrit Professional Network के बारे में',
  'हमारा परिचय':'हमारा परिचय','हमारा उद्देश्य':'हमारा उद्देश्य','हमारा दृष्टिकोण':'हमारा दृष्टिकोण','मुख्य सुविधाएँ':'मुख्य सुविधाएँ','हमारा समुदाय':'हमारा समुदाय','ओपन-सोर्स लाइसेंस देखें':'ओपन-सोर्स लाइसेंस देखें',
  'यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।':'यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।',
  'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।':'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।',
  'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।':'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।',
  'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।':'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।',
  'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।':'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।',
  'लाइसेंस क्या हैं?':'लाइसेंस क्या हैं?','लाइसेंस विवरण':'लाइसेंस विवरण','ऐप में उपयोग की गई libraries और उनके कानूनी notices':'ऐप में उपयोग की गई libraries और उनके कानूनी notices',
  'इस ऐप में Flutter और अन्य open-source packages जैसे software components उपयोग होते हैं। उनके licenses बताते हैं कि उस software को उपयोग, बदलने और वितरित करने की क्या शर्तें हैं। उदाहरण: Flutter और Supabase Flutter package के license notices यहाँ दिख सकते हैं। यह user subscription या app membership नहीं है।':'इस ऐप में Flutter और अन्य open-source packages जैसे software components उपयोग होते हैं। उनके licenses बताते हैं कि उस software को उपयोग, बदलने और वितरित करने की क्या शर्तें हैं। उदाहरण: Flutter और Supabase Flutter package के license notices यहाँ दिख सकते हैं। यह user subscription या app membership नहीं है।',
  'Clear chat':'चैट साफ़ करें',
  'Withdraw application':'आवेदन वापस लें','Help Center':'सहायता केंद्र','Events & Competitions':'कार्यक्रम एवं प्रतियोगिताएँ',

};
const Map<String, String> _englishExtraUi = {
  'सभी':'All','लेख':'Articles','कार्यक्रम':'Events','वीडियो':'Videos','फोटो':'Photos',
  'Read more':'Read more','Show less':'Show less','Apply Now':'Apply now','Applied • Withdraw':'Applied • Withdraw',
  'संस्कृत जगत में खोजें...':'Search the Sanskrit community...','व्याकरण • अनुवाद • श्लोक • अध्ययन':'Grammar • Translation • Verses • Learning',
  'संस्कृत ज्ञान सहायक':'Sanskrit Knowledge Assistant','नमस्कार! आज आप क्या जानना चाहते हैं?':'Hello! What would you like to learn today?',
  'नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।':'Choose an example below or type your question.',
  '“विद्या ददाति विनयम्” का अर्थ बताइए':'Explain “Vidya Dadati Vinayam”',
  'राम शब्द का प्रथमा विभक्ति रूप बताइए':'Give the nominative forms of the word Rama',
  '“नमस्ते” का संस्कृत में प्रयोग समझाइए':'Explain how “Namaste” is used in Sanskrit',
  'इस वाक्य का हिन्दी में अनुवाद करें':'Translate this sentence into Hindi',
  'अपना संस्कृत प्रश्न लिखें...':'Type your Sanskrit question...','AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।':'Verify AI answers against trusted sources before academic use.',







  'आवेदन वापस लें?':'Withdraw application?','क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?':'Do you want to withdraw your application for this job?',
  'कृपया आवेदन की पुष्टि करें':'Confirm your application','आप इस पद के लिए आवेदन भेजने जा रहे हैं:':'You are about to apply for this position:',
  'डेमो में आवेदन इसी सत्र में दिखेगा। वास्तविक आवेदन भेजने के लिए backend connect करना होगा।':'In demo mode, the application appears only in this session. A backend connection is required to submit a real application.',
  'आवेदन की पुष्टि करें':'Confirm application','आवेदन सफलतापूर्वक दर्ज हुआ (Demo)।':'Application recorded successfully (Demo).','आवेदन वापस ले लिया गया।':'Application withdrawn.',
  'About Sanskrit Professional Network':'About Sanskrit Professional Network','हमारा परिचय':'Who we are','हमारा उद्देश्य':'Our mission','हमारा दृष्टिकोण':'Our vision','मुख्य सुविधाएँ':'Key features','हमारा समुदाय':'Our community','ओपन-सोर्स लाइसेंस देखें':'View open-source licenses',
  'यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।':'A shared digital space for students, teachers, researchers, writers, translators and institutions working with Sanskrit language, literature, grammar, Vedic studies, philosophy and Indian knowledge traditions.',
  'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।':'Make knowledge exchange, academic collaboration and meaningful professional opportunities easier.',
  'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।':'Build a trusted community where Sanskrit learning, teaching, research and modern applications can grow together.',
  'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।':'Profiles and academic portfolios • Posts and discussions • Professional connections • Messaging • Jobs and opportunities • Events and competitions • Sanskrit AI Assistant.',
  'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।':'The platform is being built for students, acharyas, teachers, researchers, Sanskrit institutions and Sanskrit enthusiasts.',
  'लाइसेंस क्या हैं?':'What are licenses?','लाइसेंस विवरण':'License details','ऐप में उपयोग की गई libraries और उनके कानूनी notices':'Libraries used in the app and their legal notices',
  'इस ऐप में Flutter और अन्य open-source packages जैसे software components उपयोग होते हैं। उनके licenses बताते हैं कि उस software को उपयोग, बदलने और वितरित करने की क्या शर्तें हैं। उदाहरण: Flutter और Supabase Flutter package के license notices यहाँ दिख सकते हैं। यह user subscription या app membership नहीं है।':'This app uses software components such as Flutter and other open-source packages. Their licenses explain the conditions for using, modifying and distributing that software. For example, license notices for Flutter and the Supabase Flutter package may appear here. These are not user subscriptions or memberships.',
  'Clear chat':'Clear chat','Withdraw application':'Withdraw application','Help Center':'Help Center','Events & Competitions':'Events & Competitions',

};
const Map<String, String> _sanskritExtraUi = {
  'सभी':'सर्वे','लेख':'लेखाः','कार्यक्रम':'कार्यक्रमाः','वीडियो':'चलच्चित्राणि','फोटो':'चित्राणि',
  'Read more':'अधिकं पठतु','Show less':'न्यूनं दर्शयतु','Apply Now':'अधुना आवेदनं करोतु','Applied • Withdraw':'आवेदितम् • प्रत्याहरतु',
  'संस्कृत जगत में खोजें...':'संस्कृत-जगति अन्वेषयतु...','व्याकरण • अनुवाद • श्लोक • अध्ययन':'व्याकरणम् • अनुवादः • श्लोकाः • अध्ययनम्',
  'संस्कृत ज्ञान सहायक':'संस्कृतज्ञान-सहायकः','नमस्कार! आज आप क्या जानना चाहते हैं?':'नमस्कारः! अद्य किं ज्ञातुम् इच्छति?',
  'नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।':'अधः प्रदत्तेषु उदाहरणेषु चिनुत अथवा प्रश्नं लिखतु।',
  '“विद्या ददाति विनयम्” का अर्थ बताइए':'“विद्या ददाति विनयम्” इत्यस्य अर्थं वदतु',
  'राम शब्द का प्रथमा विभक्ति रूप बताइए':'रामशब्दस्य प्रथमा-विभक्तिरूपाणि वदतु',
  '“नमस्ते” का संस्कृत में प्रयोग समझाइए':'“नमस्ते” इत्यस्य संस्कृतप्रयोगं व्याख्यातु',
  'इस वाक्य का हिन्दी में अनुवाद करें':'अस्य वाक्यस्य हिन्दीभाषायाम् अनुवादं करोतु',
  'अपना संस्कृत प्रश्न लिखें...':'स्वसंस्कृतप्रश्नं लिखतु...','AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।':'पूर्वावलोकनम्: वास्तविकः AI सेवासम्बन्धः अद्यापि नास्ति। उत्तराणि सीमित-उदाहरणाधारितानि सन्ति; शैक्षणिकोपयोगात् पूर्वं स्रोतः परीक्ष्यताम्।',







  'आवेदन वापस लें?':'आवेदनं प्रत्याहरतु?','क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?':'किं भवान् अस्मात् कार्यात् स्वीयम् आवेदनं प्रत्याहर्तुम् इच्छति?',
  'कृपया आवेदन की पुष्टि करें':'आवेदनं पुष्टयतु','आप इस पद के लिए आवेदन भेजने जा रहे हैं:':'भवान् अस्मिन् पदे आवेदनं प्रेषयितुं गच्छति:',
  'डेमो में आवेदन इसी सत्र में दिखेगा। वास्तविक आवेदन भेजने के लिए backend connect करना होगा।':'पूर्वावलोकने आवेदनं अस्मिन् सत्रे एव दृश्यते। वास्तविकावेदनाय backend सम्बन्धः आवश्यकः।',
  'आवेदन की पुष्टि करें':'आवेदनं पुष्टयतु','आवेदन सफलतापूर्वक दर्ज हुआ (Demo)।':'आवेदनं सफलतया अङ्कितम् (Demo)।','आवेदन वापस ले लिया गया।':'आवेदनं प्रत्याहृतम्।',
  'About Sanskrit Professional Network':'संस्कृत-व्यावसायिक-मञ्चस्य परिचयः','हमारा परिचय':'अस्माकं परिचयः','हमारा उद्देश्य':'अस्माकं ध्येयम्','हमारा दृष्टिकोण':'अस्माकं दृष्टिः','मुख्य सुविधाएँ':'मुख्यसुविधाः','हमारा समुदाय':'अस्माकं समुदायः','ओपन-सोर्स लाइसेंस देखें':'मुक्तस्रोत-अनुज्ञापत्राणि पश्यतु',
  'यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।':'अयं मञ्चः संस्कृतभाषा-साहित्य-व्याकरण-वेदवेदान्त-दर्शन-भारतीयज्ञानपरम्पराभिः सम्बद्धेभ्यः विद्यार्थिभ्यः, अध्यापकेभ्यः, शोधकर्तृभ्यः, लेखकभ्यः, अनुवादकेभ्यः संस्थाभ्यश्च एकं डिजिटलस्थानं ददाति।',
  'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।':'ज्ञानविनिमयं, शैक्षणिकसहयोगं सार्थकान् व्यावसायिकावसरांश्च सरलान् कर्तुम्।',
  'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।':'विश्वसनीयः समुदायः यत्र संस्कृताध्ययनम्, अध्यापनम्, अनुसन्धानम् आधुनिकोपयोगश्च सह वर्धेरन्।',
  'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।':'परिचयः तथा शैक्षणिकविवरणम् • लेखाः चर्चाश्च • व्यावसायिकसम्बन्धाः • सन्देशाः • कार्यावसराः • कार्यक्रमाः स्पर्धाश्च • संस्कृत AI सहायकस्य प्रारम्भिकं पूर्वावलोकनम्।',
  'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।':'अयं मञ्चः विद्यार्थिभ्यः, आचार्येभ्यः, अध्यापकेभ्यः, शोधकर्तृभ्यः, संस्कृतसंस्थाभ्यः संस्कृतप्रेमिभ्यश्च निर्मीयते।',
  'लाइसेंस क्या हैं?':'अनुज्ञापत्राणि कानि?','लाइसेंस विवरण':'अनुज्ञापत्रविवरणम्','ऐप में उपयोग की गई libraries और उनके कानूनी notices':'अनुप्रयोगे प्रयुक्तानां libraries इत्येतासां कानूनीसूचनाः',
  'इस ऐप में Flutter और अन्य open-source packages जैसे software components उपयोग होते हैं। उनके licenses बताते हैं कि उस software को उपयोग, बदलने और वितरित करने की क्या शर्तें हैं। उदाहरण: Flutter और Supabase Flutter package के license notices यहाँ दिख सकते हैं। यह user subscription या app membership नहीं है।':'अस्मिन् अनुप्रयोगे Flutter तथा अन्ये मुक्तस्रोत-पैकेजाः प्रयुक्ताः। तेषां अनुज्ञापत्राणि तस्य सॉफ्टवेयरस्य उपयोग-परिवर्तन-वितरणस्य नियमाः सूचयन्ति। उदाहरणार्थं Flutter तथा Supabase Flutter package इत्येतयोः अनुज्ञासूचनाः अत्र दृश्यन्ते। एतत् उपयोक्तृ-सदस्यता नास्ति।',
  'Clear chat':'संवादं शोधयतु','Withdraw application':'आवेदनं प्रत्याहरतु','Help Center':'सहायताकेन्द्रम्','Events & Competitions':'कार्यक्रमाः तथा स्पर्धाः',

};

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
    Timer(const Duration(seconds: 3), () { if (mounted) { final signedIn = SupabaseConfig.isConfigured && Supabase.instance.client.auth.currentSession != null; Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => signedIn ? const FirstLoginWelcomeGate() : const LanguageScreen())); } });
  }
  @override void dispose() { controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    body: Container(width: double.infinity, decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, blue, Color(0xFF061329)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
      child: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        ScaleTransition(scale: scale, child: Container(margin: const EdgeInsets.symmetric(horizontal: 32), clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: gold.withOpacity(.2), blurRadius: 28)]), child: Image.asset('assets/sanskrit_network_logo.png'))),
        SizedBox(height: 24),
        LocalizedText('संस्कृत व्यावसायिक मंच', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        SizedBox(height: 8), LocalizedText('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 16)),
        SizedBox(height: 30), CircularProgressIndicator(color: gold),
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
      SizedBox(height: 22), Center(child: Image.asset('assets/sanskrit_network_logo.png', height: 185)),
      SizedBox(height: 24), LocalizedText(selected == 'English' ? 'Choose your language' : selected == 'हिन्दी' ? 'अपनी भाषा चुनें' : 'भाषां चिनुत', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
      SizedBox(height: 5), LocalizedText('Choose your preferred language', style: const TextStyle(color: Colors.black54)),
      SizedBox(height: 20),
      ...['संस्कृतम्', 'हिन्दी', 'English'].map((language) {
        final isSelected = selected == language;
        final isSanskrit = language == 'संस्कृतम्';
        return Padding(padding: const EdgeInsets.only(bottom: 11), child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: isSelected || isSanskrit ? gold : Colors.black12, width: isSelected ? 2.2 : (isSanskrit ? 1.7 : 1))),
          tileColor: isSelected ? navy : (isSanskrit ? const Color(0xFFFFF4D6) : Colors.white),
          leading: Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off, color: isSelected ? gold : navy),
          title: Text(language, style: TextStyle(color: isSelected ? Colors.white : navy, fontWeight: isSanskrit ? FontWeight.w800 : FontWeight.w600)),
          trailing: isSanskrit ? Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: isSelected ? gold.withOpacity(.18) : gold, borderRadius: BorderRadius.circular(20)), child: Text('Recommended', style: TextStyle(color: isSelected ? gold : navy, fontSize: 10, fontWeight: FontWeight.bold))) : null,
          onTap: () => setState(() => selected = language),
        ));
      }),
      const Spacer(),
      SizedBox(width: double.infinity, height: 52, child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: navy),
        onPressed: () async { appLanguage.value = selected; final prefs = await SharedPreferences.getInstance(); await prefs.setString('app_language', selected); if (!context.mounted) return; Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())); },
        child: LocalizedText('Continue' + '  →', style: TextStyle(fontSize: 17)),
      )),
    ]))),
  );
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool register = false;
  bool busy = false;
  bool _showPassword = false;
  bool _openedHome = false;
  bool _oauthInProgress = false;
  Timer? _oauthTimeout;
  StreamSubscription<AuthState>? _authSubscription;

  String role = 'विद्यार्थी';

  @override
  void initState() {
    super.initState();

    // Supabase Flutter automatically processes the OAuth deep link.
    // This listener opens the app home screen after Google sign-in completes.
    if (SupabaseConfig.isConfigured) {
      _authSubscription =
          Supabase.instance.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.signedIn && mounted) {
          _oauthTimeout?.cancel();
          _oauthInProgress = false;
          if (busy) setState(() => busy = false);
          if (!_openedHome) _openHome();
        }
      });
    }
  }

  @override
  void dispose() {
    _oauthTimeout?.cancel();
    _authSubscription?.cancel();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openHome() {
    if (_openedHome || !mounted) return;
    _openedHome = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const FirstLoginWelcomeGate(),
      ),
    );
  }

  // V31: Guest access is disabled; all member actions require Supabase Auth.

  // GOOGLE LOGIN THROUGH SUPABASE OAUTH
  Future<void> _googleSignIn() async {
    if (_oauthInProgress || busy) return;
    if (!SupabaseConfig.isConfigured) {
      _showMessage('Google Login ke liye Supabase connection zaroori hai.');
      return;
    }

    _oauthInProgress = true;
    setState(() => busy = true);
    var browserLaunched = false;

    try {
      browserLaunched = await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'sanskritsewa://login-callback',
        authScreenLaunchMode: LaunchMode.inAppBrowserView,
      );

      if (!browserLaunched) {
        _oauthInProgress = false;
        if (mounted) {
          setState(() => busy = false);
          _showMessage('Google sign-in browser open nahi ho saka. Dobara try karein.');
        }
        return;
      }

      // OAuth opens the browser and returns immediately. Keep the button locked
      // until Supabase delivers the deep-link auth callback, not just until the
      // browser launch call finishes.
      _oauthTimeout?.cancel();
      _oauthTimeout = Timer(const Duration(minutes: 2), () {
        if (!mounted || !_oauthInProgress) return;
        _oauthInProgress = false;
        setState(() => busy = false);
        _showMessage('Login complete nahi hua. Browser band karke dobara try karein.');
      });
    } on AuthException catch (e) {
      _oauthInProgress = false;
      _oauthTimeout?.cancel();
      _showMessage(e.message);
    } catch (e) {
      _oauthInProgress = false;
      _oauthTimeout?.cancel();
      _showMessage('Google Login error: $e');
    } finally {
      if (mounted && !browserLaunched && busy) {
        setState(() => busy = false);
      }
    }
  }

  // EMAIL LOGIN / REGISTER
  Future<void> _submit() async {
    if (!SupabaseConfig.isConfigured) {
      _showMessage(
        'Supabase connection configure nahi hai. App owner ko publishable key configure karni hogi.',
      );
      return;
    }

    if (_email.text.trim().isEmpty ||
        _password.text.isEmpty ||
        (register && _name.text.trim().isEmpty)) {
      _showMessage('Kripya sabhi zaroori details bharein.');
      return;
    }

    setState(() => busy = true);

    try {
      if (register) {
        await SupabaseAuthService.instance.signUp(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          role: role,
        );

        _showMessage(
          'Account ban gaya. Email confirmation ke liye inbox check karein.',
        );

        if (Supabase.instance.client.auth.currentSession != null &&
            mounted) {
          _openHome();
        }
      } else {
        await SupabaseAuthService.instance.signIn(
          email: _email.text,
          password: _password.text,
        );

        if (mounted) _openHome();
      }
    } on AuthException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Login error: $e');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  // FORGOT PASSWORD
  Future<void> _forgotPassword() async {
    if (!SupabaseConfig.isConfigured) {
      _showMessage('Password reset ke liye Supabase connection zaroori hai.');
      return;
    }

    if (_email.text.trim().isEmpty) {
      _showMessage('Pehle email address likhein.');
      return;
    }

    try {
      await SupabaseAuthService.instance.sendPasswordReset(
        _email.text,
      );

      _showMessage('Password reset email bhej diya gaya hai.');
    } on AuthException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Reset error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sanskrit Network'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'स्वागतम्!',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'संस्कृत-जगत के professionals से जुड़ें।',
          ),

          const SizedBox(height: 22),

          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                label: Text('Login'),
              ),
              ButtonSegment(
                value: true,
                label: Text('Register'),
              ),
            ],
            selected: {register},
            onSelectionChanged: (s) {
              setState(() => register = s.first);
            },
          ),

          const SizedBox(height: 20),

          if (register) ...[
            const Text(
              'अपनी भूमिका चुनें',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 9),

            Wrap(
              spacing: 7,
              children: [
                'विद्यार्थी',
                'शिक्षक',
                'शोधकर्ता',
                'आचार्य',
                'लेखक',
                'अन्य',
              ].map((r) {
                return ChoiceChip(
                  label: Text(r),
                  selected: role == r,
                  onSelected: (_) {
                    setState(() => role = r);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'पूरा नाम',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),

            const SizedBox(height: 12),
          ],

          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.alternate_email),
            ),
          ),

          const SizedBox(height: 12),

          // PASSWORD WITH SHOW / HIDE BUTTON
          TextField(
            controller: _password,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                ),
                tooltip: _showPassword
                    ? 'Hide password'
                    : 'Show password',
                onPressed: () {
                  setState(() {
                    _showPassword = !_showPassword;
                  });
                },
              ),
            ),
          ),

          if (!register)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : _forgotPassword,
                child: const Text('Forgot password?'),
              ),
            ),

          const SizedBox(height: 16),

          SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: navy,
              ),
              onPressed: busy ? null : _submit,
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      register ? 'Create Account' : 'Login',
                    ),
            ),
          ),

          // GOOGLE LOGIN + GUEST LOGIN - LOGIN MODE ONLY
          if (!register) ...[
            const SizedBox(height: 16),

            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: busy ? null : _googleSignIn,
                icon: const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4285F4),
                  ),
                ),
                label: const Text(
                  'Continue with Google',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Colors.black26),
                ),
              ),
            ),

            const SizedBox(height: 18),

            const SizedBox(height: 10),
          ],

          const SizedBox(height: 18),

          Text(
            SupabaseConfig.isConfigured
                ? 'Secure account powered by Supabase Auth.'
                : 'Sign in ke liye Supabase connection zaroori hai.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
class FirstLoginWelcomeGate extends StatefulWidget {
  const FirstLoginWelcomeGate({super.key});
  @override State<FirstLoginWelcomeGate> createState() => _FirstLoginWelcomeGateState();
}
class _FirstLoginWelcomeGateState extends State<FirstLoginWelcomeGate> {
  bool _checking = true;
  bool _showWelcome = false;
  @override void initState() { super.initState(); _checkFirstLogin(); }
  Future<void> _checkFirstLogin() async {
    final uid = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser?.id : null;
    if (uid == null) { if (mounted) setState(() => _checking = false); return; }
    final prefs = await SharedPreferences.getInstance();
    final key = 'welcome_acknowledged_$uid';
    final seen = prefs.getBool(key) ?? false;
    if (!mounted) return;
    setState(() { _checking = false; _showWelcome = !seen; });
    if (!seen) WidgetsBinding.instance.addPostFrameCallback((_) => _showWelcomeDialog(key));
  }
  Future<void> _showWelcomeDialog(String key) async {
    if (!mounted || !_showWelcome) return;
    final lang = appLanguage.value;
    final isEnglish = lang == 'English';
    final isSanskrit = lang == 'संस्कृतम्';
    final title = isEnglish ? 'A heartfelt welcome to Sanskrit Professional Network!' : isSanskrit ? 'संस्कृत-व्यावसायिक-मञ्चे हार्दिकं स्वागतम्!' : '🙏 संस्कृत प्रोफेशनल नेटवर्क में आपका हार्दिक स्वागत है!';
    final paragraphs = isEnglish
      ? 'This platform is a shared space for everyone connected with Sanskrit language, literature, education, research and the Indian knowledge tradition.\n\nYou are welcome to share your thoughts in Sanskrit, Hindi, English or any other language of your choice.\n\nWe humbly request that your posts relate to Sanskrit language, Sanskrit literature, education, research or the wider Sanskrit community.\n\nLet us together carry forward the tradition of knowledge, dialogue and collaboration.'
      : isSanskrit
      ? 'अयं मञ्चः संस्कृतभाषया, साहित्येन, शिक्षया, अनुसन्धाननेन भारतीयज्ञानपरम्परया च सम्बद्धानां सर्वेषां कृते साझा-स्थानम् अस्ति।\n\nभवान् स्वेच्छया संस्कृते, हिन्दीभाषायां, आङ्ग्लभाषायां वा अन्यस्यां भाषायां विचारान् प्रकाशयितुं शक्नोति।\n\nभवतः लेखाः संस्कृतभाषया, संस्कृतसाहित्येन, शिक्षया, अनुसन्धाननेन अथवा संस्कृतजगता सम्बद्धाः भवेयुः इति विनम्रः अनुरोधः।\n\nआगच्छन्तु, ज्ञानस्य संवादस्य सहयोगस्य च परम्परां मिलित्वा अग्रे नयामः।'
      : 'यह मंच संस्कृत भाषा, साहित्य, शिक्षा, शोध और भारतीय ज्ञान परंपरा से जुड़े सभी प्रेमियों के लिए एक साझा मंच है।\n\nयहाँ कोई भी व्यक्ति अपनी पसंद की भाषा में विचार साझा कर सकता है। संस्कृत, हिन्दी, English या किसी भी अन्य भाषा में लिखने के लिए आपका स्वागत है।\n\nहमारा विनम्र अनुरोध है कि आपकी पोस्ट संस्कृत भाषा, संस्कृत साहित्य, शिक्षा, शोध अथवा संस्कृत जगत से संबंधित विषयों पर आधारित हों।\n\nआइए, मिलकर संस्कृत के ज्ञान, संवाद और सहयोग की परंपरा को आगे बढ़ाएँ।';
    await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      backgroundColor: cream, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: const TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 19)),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(paragraphs, style: const TextStyle(color: navy, height: 1.5, fontSize: 14)), const SizedBox(height: 15), const Text('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: blue, fontWeight: FontWeight.bold, letterSpacing: .4))])),
      actions: [SizedBox(width: double.infinity, child: FilledButton(onPressed: () async { await (await SharedPreferences.getInstance()).setBool(key, true); if (ctx.mounted) Navigator.pop(ctx); if (mounted) setState(() => _showWelcome = false); }, style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: gold), child: Text(isEnglish ? 'I Understand' : isSanskrit ? 'अवगतम्' : 'समझ गया')))],
    ));
  }
  @override Widget build(BuildContext context) => _checking ? const Scaffold(body: Center(child: CircularProgressIndicator())) : const MainNavigation();
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override State<MainNavigation> createState() => _MainNavigationState();
}
class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  Timer? _appPresenceTimer;

  @override
  void initState() {
    super.initState();
    _updateAppPresence();
    _appPresenceTimer = Timer.periodic(const Duration(seconds: 30), (_) => _updateAppPresence());
  }

  Future<void> _updateAppPresence() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      await Supabase.instance.client.from('profiles').update({
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
    } catch (e) { debugPrint('Presence heartbeat failed: $e'); }
  }

  @override
  void dispose() {
    _appPresenceTimer?.cancel();
    super.dispose();
  }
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
            Container(width: 62, height: 62, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: Image.asset('assets/sanskrit_network_logo.png', fit: BoxFit.contain)),
            SizedBox(height: 12), LocalizedText('Sanskrit Professional Network', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            SizedBox(height: 3), LocalizedText('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 12)),
          ])),
        SizedBox(height: 8),
        _drawerItem(Icons.home_outlined, tr('Home Feed'), 0),
        _drawerItem(Icons.person_outline, tr('My Profile & Portfolio'), 2),
        ListTile(
          leading: const Icon(Icons.auto_awesome, color: navy),
          title: LocalizedText('Sanskrit AI Assistant', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: LocalizedText('व्याकरण • अनुवाद • श्लोक • अध्ययन'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const SanskritAIAssistantScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.bookmark_outline, color: navy),
          title: LocalizedText('Saved Posts', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedPostsScreen()));
          },
        ),
        ListTile(
          leading: const Icon(Icons.event_available_outlined, color: navy),
          title: LocalizedText('Events & Competitions', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsCompetitionsScreen())); },
        ),
        ListTile(
          leading: const Icon(Icons.campaign_outlined, color: navy),
          title: LocalizedText('Official Messages', style: TextStyle(color: navy, fontWeight: FontWeight.w600)),
          subtitle: LocalizedText('सूचनाएँ • अभियान • ऐप अपडेट'),
          onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficialMessagesScreen())); },
        ),
        Divider(height: 22),
        ListTile(leading: const Icon(Icons.settings_outlined, color: navy), title: LocalizedText('Settings', style: TextStyle(color: navy, fontWeight: FontWeight.w600)), onTap: _openSettings),
        ListTile(leading: const Icon(Icons.info_outline, color: navy), title: LocalizedText('About the Platform', style: TextStyle(color: navy, fontWeight: FontWeight.w600)), onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutPlatformScreen())); }),
        const Spacer(),
        Padding(padding: EdgeInsets.all(14), child: LocalizedText('Version 1.0 • Sanskrit Professional Network', style: TextStyle(color: Colors.black45, fontSize: 11))),
      ])),
    ),
    body: IndexedStack(index: index, children: pages),
    bottomNavigationBar: NavigationBarTheme(
      data: NavigationBarThemeData(labelTextStyle: MaterialStateProperty.all(const TextStyle(fontSize: 10, fontWeight: FontWeight.w600))),
      child: NavigationBar(
        selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i),
        backgroundColor: Colors.white, indicatorColor: gold.withOpacity(.25),
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('Home')),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: tr('Connections')),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('Profile')),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: tr('Messages')),
          NavigationDestination(icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: tr('Jobs')),
        ],
      ),
    ),
  );
}


class CommunityEvent {
  final String id, title, organizer, category, date, location, description;
  final String organizerId;
  final String? bannerUrl, rawDate;
  final int interestCount, commentCount, likeCount;
  CommunityEvent({
    required this.id, required this.title, required this.organizer,
    required this.category, required this.date, required this.location,
    required this.description, required this.organizerId,
    this.bannerUrl, this.rawDate, this.interestCount = 0, this.commentCount = 0, this.likeCount = 0,
  });
}

class EventsCompetitionsScreen extends StatefulWidget {
  const EventsCompetitionsScreen({super.key});
  @override State<EventsCompetitionsScreen> createState() => _EventsCompetitionsScreenState();
}

class _EventsCompetitionsScreenState extends State<EventsCompetitionsScreen> {
  String filter = 'सभी';
  bool loading = true;
  String? loadError;
  List<CommunityEvent> events = [];

  @override
  void initState() { super.initState(); _loadEvents(); }

  Future<void> _loadEvents() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      if (mounted) setState(() { loading = false; events = []; loadError = 'Events देखने के लिए login और Supabase connection आवश्यक है।'; });
      return;
    }
    try {
      final c = Supabase.instance.client;
      final rows = List<Map<String,dynamic>>.from(await c.from('community_events_v289')
          .select().eq('status','published').order('event_date'));
      final ids = rows.map((r)=>r['id'].toString()).toList();
      final organizers = rows.map((r)=>r['organizer_id'].toString()).toSet().toList();
      final profiles = organizers.isEmpty ? <Map<String,dynamic>>[] :
        List<Map<String,dynamic>>.from(await c.from('profiles')
          .select('user_id,full_name,headline,institution').inFilter('user_id',organizers));
      final pm = {for(final p in profiles) p['user_id'].toString():p};
      final interests = ids.isEmpty ? <Map<String,dynamic>>[] :
        List<Map<String,dynamic>>.from(await c.from('community_event_interests_v289').select('event_id').inFilter('event_id',ids));
      final comments = ids.isEmpty ? <Map<String,dynamic>>[] :
        List<Map<String,dynamic>>.from(await c.from('community_event_comments_v289').select('event_id').inFilter('event_id',ids));
      final likes = ids.isEmpty ? <Map<String,dynamic>>[] :
        List<Map<String,dynamic>>.from(await c.from('community_event_likes_v289').select('event_id').inFilter('event_id',ids));
      final result = rows.map((r) {
        final p = pm[r['organizer_id'].toString()] ?? {};
        final d = DateTime.tryParse('${r['event_date']}');
        return CommunityEvent(
          id:'${r['id']}', title:'${r['title']}', organizer:'${p['full_name'] ?? 'Sanskrit Member'}',
          organizerId:'${r['organizer_id']}', category:'${r['category'] ?? 'सम्मेलन'}',
          date:d == null ? '${r['event_date']}' : MaterialLocalizations.of(context).formatMediumDate(d),
          location:'${r['location'] ?? 'Online'}', description:'${r['description'] ?? ''}',
          bannerUrl:r['banner_url']?.toString(),
          interestCount:interests.where((x)=>'${x['event_id']}'=='${r['id']}').length,
          commentCount:comments.where((x)=>'${x['event_id']}'=='${r['id']}').length,
          likeCount:likes.where((x)=>'${x['event_id']}'=='${r['id']}').length,
        );
      }).toList();
      if(mounted) setState(() { events=result; loading=false; loadError=null; });
    } catch(e) { if(mounted) setState(() { loading=false; loadError='$e'; }); }
  }


  Future<void> _eventForm({CommunityEvent? event}) async {
    if (!SupabaseConfig.isConfigured) { _notice('Event publish करने के लिए Supabase connection आवश्यक है।'); return; }
    final user=Supabase.instance.client.auth.currentUser;
    if(user==null){_notice('Event publish karne ke liye login karein.');return;}
    final title=TextEditingController(text:event?.title??'');
    final category=TextEditingController(text:event?.category??'सम्मेलन');
    final initialDate = DateTime.tryParse(event?.date ?? '') ?? DateTime.now().add(const Duration(days: 1));
    DateTime selectedDate = initialDate;
    final date=TextEditingController(text:'${selectedDate.year.toString().padLeft(4,'0')}-${selectedDate.month.toString().padLeft(2,'0')}-${selectedDate.day.toString().padLeft(2,'0')}');
    final location=TextEditingController(text:event?.location??'Online');
    final description=TextEditingController(text:event?.description??'');
    String selectedCategory = ['सम्मेलन','संगोष्ठी','प्रतियोगिता','कार्यशाला','व्याख्यान','वेबिनार','सांस्कृतिक कार्यक्रम','अन्य'].contains(event?.category) ? (event?.category ?? 'सम्मेलन') : 'अन्य';
    String selectedLocation = ['Online','Offline','Hybrid'].contains(event?.location) ? (event?.location ?? 'Online') : 'अन्य';
    String? banner=event?.bannerUrl;
    bool busy=false;
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialog)=>AlertDialog(
      title:Text(event==null?'नया Event / Competition':'Edit Event'),
      content:SizedBox(width:420,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:title,decoration:const InputDecoration(labelText:'कार्यक्रम का नाम *')),
        DropdownButtonFormField<String>(
          value: selectedCategory,
          decoration: const InputDecoration(labelText:'कार्यक्रम का प्रकार *'),
          items: const ['सम्मेलन','संगोष्ठी','प्रतियोगिता','कार्यशाला','व्याख्यान','वेबिनार','सांस्कृतिक कार्यक्रम','अन्य']
              .map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
          onChanged:(v){if(v!=null)setDialog(()=>selectedCategory=v);},
        ),
        const SizedBox(height:8),
        TextFormField(
          controller:date, readOnly:true,
          decoration:const InputDecoration(labelText:'कार्यक्रम की तिथि *',hintText:'तिथि चुनें',suffixIcon:Icon(Icons.calendar_month)),
          onTap:busy?null:()async{
            final picked=await showDatePicker(context:ctx,initialDate:selectedDate.isBefore(DateTime.now())?DateTime.now():selectedDate,
              firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:3650)));
            if(picked!=null)setDialog((){
              selectedDate=picked;
              date.text='${picked.year.toString().padLeft(4,'0')}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}';
            });
          },
        ),
        DropdownButtonFormField<String>(
          value:selectedLocation,
          decoration:const InputDecoration(labelText:'कार्यक्रम का माध्यम'),
          items:const ['Online','Offline','Hybrid','अन्य'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
          onChanged:(v){if(v!=null)setDialog(()=>selectedLocation=v);},
        ),
        TextField(controller:location,decoration:const InputDecoration(labelText:'स्थान / शहर / Meeting Link')),
        TextField(controller:description,minLines:3,maxLines:5,decoration:const InputDecoration(labelText:'विवरण (वैकल्पिक)')),
        const SizedBox(height:10),
        if(banner!=null) ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network(banner!,height:100,width:double.infinity,fit:BoxFit.cover)),
        OutlinedButton.icon(onPressed:busy?null:()async{
          final picked=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1600);
          if(picked==null)return;
          setDialog(()=>busy=true);
          try{
            final bytes=await picked.readAsBytes();
            final ext=picked.name.split('.').last.toLowerCase();
            final safe=['jpg','jpeg','png','webp'].contains(ext)?ext:'jpg';
            final path='${user.id}/events/${DateTime.now().microsecondsSinceEpoch}_banner.$safe';
            await Supabase.instance.client.storage.from('post-media').uploadBinary(path,bytes,
              fileOptions:FileOptions(contentType:safe=='png'?'image/png':safe=='webp'?'image/webp':'image/jpeg',upsert:false));
            banner=Supabase.instance.client.storage.from('post-media').getPublicUrl(path);
          }catch(e){if(ctx.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Banner upload failed: $e')));}
          if(ctx.mounted)setDialog(()=>busy=false);
        },icon:const Icon(Icons.image_outlined),label:const Text('Upload / Change Banner')),
      ]))),
      actions:[
        TextButton(onPressed:busy?null:()=>Navigator.pop(ctx),child:const LocalizedText('Cancel')),
        FilledButton(onPressed:busy?null:()async{
          final parsed=DateTime.tryParse(date.text.trim());
          if(title.text.trim().isEmpty||parsed==null){_notice('कार्यक्रम का नाम भरें और Calendar से तिथि चुनें।');return;}
          setDialog(()=>busy=true);
          try{
            final payload={'title':title.text.trim(),'category':selectedCategory,'event_date':date.text.trim(),'location':location.text.trim().isEmpty?selectedLocation:'$selectedLocation • ${location.text.trim()}','description':description.text.trim(),'banner_url':banner,'updated_at':DateTime.now().toUtc().toIso8601String()};
            final c=Supabase.instance.client;
            if(event==null){await c.from('community_events_v289').insert({...payload,'organizer_id':user.id,'status':'published'});}
            else{await c.from('community_events_v289').update(payload).eq('id',event.id).eq('organizer_id',user.id);}
            if(ctx.mounted)Navigator.pop(ctx);
            await _loadEvents();
          }catch(e){if(ctx.mounted){setDialog(()=>busy=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Save nahi hua: $e')));}}
        },child:Text(event==null?'Publish':'Save Changes')),
      ],
    )));
    title.dispose();category.dispose();date.dispose();location.dispose();description.dispose();
  }

  void _notice(String value){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));}

  @override Widget build(BuildContext context){
    final visible=events.where((e)=>filter=='सभी'||e.category==filter).toList();
    return Scaffold(
      appBar:AppBar(title:const LocalizedText('Events & Competitions',style:TextStyle(fontWeight:FontWeight.bold)),
        actions:[IconButton(onPressed:_loadEvents,icon:const Icon(Icons.refresh)),IconButton(onPressed:()=>_eventForm(),icon:const Icon(Icons.add_circle_outline))]),
      body:loading?const Center(child:CircularProgressIndicator(color:gold)):
        loadError!=null?Center(child:Padding(padding:const EdgeInsets.all(20),child:Text('Events load nahi hue: $loadError'))):
        RefreshIndicator(onRefresh:_loadEvents,child:ListView(padding:const EdgeInsets.all(16),children:[
          Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(gradient:const LinearGradient(colors:[navy,blue]),borderRadius:BorderRadius.circular(16)),
            child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('संस्कृत जगत के कार्यक्रमों से जुड़ें',style:TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.bold)),
              SizedBox(height:5),Text('सम्मेलन, संगोष्ठी, कार्यशालाएँ और प्रतियोगिताएँ।',style:TextStyle(color:Colors.white70))])),
          const SizedBox(height:14),
          Wrap(spacing:8,children:['सभी','सम्मेलन','प्रतियोगिता','कार्यशाला','व्याख्यान'].map((v)=>ChoiceChip(label:Text(v),selected:filter==v,selectedColor:gold.withOpacity(.35),onSelected:(_)=>setState(()=>filter=v))).toList()),
          const SizedBox(height:12),
          if(visible.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Center(child:Text('अभी कोई प्रकाशित कार्यक्रम नहीं है। + दबाकर नया कार्यक्रम जोड़ें।',textAlign:TextAlign.center))),
          ...visible.map((e)=>Card(color:Colors.white,margin:const EdgeInsets.only(bottom:12),clipBehavior:Clip.antiAlias,
            child:InkWell(onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CommunityEventDetailScreen(event:e))).then((_)=>_loadEvents()),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                if(e.bannerUrl!=null)Image.network(e.bannerUrl!,height:145,width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox.shrink()),
                Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Row(children:[Chip(label:Text(e.category),backgroundColor:gold.withOpacity(.2)),const Spacer(),const Icon(Icons.event,color:navy,size:18),const SizedBox(width:5),Text(e.date,style:const TextStyle(fontSize:11,color:navy,fontWeight:FontWeight.w600))]),
                  Text(e.title,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:navy)),
                  Text(e.organizer,style:const TextStyle(color:Colors.black54)),
                  const SizedBox(height:8),Text(e.description,maxLines:3,overflow:TextOverflow.ellipsis),
                  const SizedBox(height:8),Row(children:[const Icon(Icons.location_on_outlined,size:16,color:blue),const SizedBox(width:4),Expanded(child:Text(e.location,style:const TextStyle(fontSize:12,color:Colors.black54))),Text('${e.interestCount} interested • ${e.commentCount} comments',style:const TextStyle(fontSize:11,color:blue))]),
                ])),
                Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 6), child: Row(children: [
                  Icon(Icons.favorite_border, size: 17, color: Colors.red.shade400),
                  const SizedBox(width: 4), Text('${e.likeCount}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const Spacer(),
                  TextButton.icon(onPressed: () => SharePlus.instance.share(ShareParams(text: '${e.title}\n${e.description}\n${e.date} • ${e.location}\nSanskrit Professional Network')), icon: const Icon(Icons.share_outlined, size: 17), label: const LocalizedText('Share')),
                  TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CommunityEventDetailScreen(event: e))).then((_) => _loadEvents()), child: const LocalizedText('Like / Comment')),
                  if (Supabase.instance.client.auth.currentUser?.id == e.organizerId)
                    PopupMenuButton<String>(
                      tooltip: tr('Manage my event'),
                      onSelected: (action) async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => CommunityEventDetailScreen(event: e)));
                        if (mounted) await _loadEvents();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'manage', child: LocalizedText('Edit / Delete Event')),
                      ],
                    ),
                ])),
              ]))))
        ])),
    );
  }
}

class CommunityEventDetailScreen extends StatefulWidget {
  final CommunityEvent event;
  const CommunityEventDetailScreen({super.key,required this.event});
  @override State<CommunityEventDetailScreen> createState()=>_CommunityEventDetailScreenState();
}
class _CommunityEventDetailScreenState extends State<CommunityEventDetailScreen>{
  final commentController=TextEditingController();
  List<Map<String,dynamic>> comments=[],interestedMembers=[];
  bool loading=true,sending=false,interested=false,saved=false,liked=false;
  int likeCount=0;
  String organizerHeadline='';
  String? get _uid=>Supabase.instance.client.auth.currentUser?.id;
  bool get _demo=>widget.event.id.startsWith('demo-');
  bool get _owner=>_uid!=null&&_uid==widget.event.organizerId;
  @override void initState(){super.initState();_load();}
  @override void dispose(){commentController.dispose();super.dispose();}
  void _notice(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<void> _load()async{
    if(_demo){if(mounted)setState(()=>loading=false);return;}
    try{
      final c=Supabase.instance.client;final uid=_uid;
      final rows=List<Map<String,dynamic>>.from(await c.from('community_event_comments_v289').select('id,author_id,body,created_at').eq('event_id',widget.event.id).order('created_at'));
      final ids=rows.map((r)=>r['author_id'].toString()).toSet().toList();
      final ps=ids.isEmpty?<Map<String,dynamic>>[]:List<Map<String,dynamic>>.from(await c.from('profiles').select('user_id,full_name,headline,institution').inFilter('user_id',ids));
      final pm={for(final p in ps)p['user_id'].toString():p};
      final organizer=await c.from('profiles').select('full_name,headline,institution').eq('user_id',widget.event.organizerId).maybeSingle();
      final ir=List<Map<String,dynamic>>.from(await c.from('community_event_interests_v289').select('user_id,message,created_at').eq('event_id',widget.event.id));
      final likeRows=List<Map<String,dynamic>>.from(await c.from('community_event_likes_v289').select('user_id').eq('event_id',widget.event.id));
      final memberIds=ir.map((r)=>r['user_id'].toString()).toSet().toList();
      final memberProfiles=memberIds.isEmpty?<Map<String,dynamic>>[]:List<Map<String,dynamic>>.from(await c.from('profiles').select('user_id,full_name,headline,institution').inFilter('user_id',memberIds));
      final mp={for(final p in memberProfiles)p['user_id'].toString():p};
      final isSaved=uid==null?false:(await c.from('saved_community_events_v289').select('event_id').eq('event_id',widget.event.id).eq('user_id',uid).maybeSingle())!=null;
      if(!mounted)return;
      setState((){
        comments=rows.map((r){final p=pm[r['author_id'].toString()]??{};return {...r,'display_name':p['full_name']??'Member','display_headline':p['headline']??p['institution']??''};}).toList();
        interestedMembers=ir.map((r){final p=mp[r['user_id'].toString()]??{};return {...r,'display_name':p['full_name']??'Member','display_headline':p['headline']??p['institution']??''};}).toList();
        organizerHeadline='${organizer?['headline']??organizer?['institution']??''}';
        interested=uid!=null&&ir.any((r)=>r['user_id']==uid);saved=isSaved;
        liked=uid!=null&&likeRows.any((r)=>r['user_id']==uid);likeCount=likeRows.length;loading=false;
      });
    }catch(e){if(mounted)setState(()=>loading=false);debugPrint('Event detail load: $e');}
  }
  Future<void> _postComment()async{
    final body=commentController.text.trim();if(body.isEmpty)return;
    final uid=_uid;if(uid==null){_notice('Comment karne ke liye login karein.');return;}
    setState(()=>sending=true);
    try{await Supabase.instance.client.from('community_event_comments_v289').insert({'event_id':widget.event.id,'author_id':uid,'body':body});commentController.clear();await _load();}
    catch(e){_notice('Comment post nahi hua: $e');}finally{if(mounted)setState(()=>sending=false);}
  }
  Future<void> _editComment(Map<String,dynamic> item)async{
    final ctl=TextEditingController(text:'${item['body']}');
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const LocalizedText('Edit Comment'),content:TextField(controller:ctl,minLines:2,maxLines:5),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const LocalizedText('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,ctl.text.trim()),child:const Text('Save'))]));
    if(value==null||value.isEmpty)return;
    try{final saved=await Supabase.instance.client.from('community_event_comments_v289').update({'body':value,'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',item['id']).eq('author_id',_uid!).select('id').maybeSingle();if(saved==null)throw Exception('Permission denied or comment not found.');await _load();}
    catch(e){_notice('Comment update nahi hua: $e');}
    ctl.dispose();
  }
  Future<void> _deleteComment(Map<String,dynamic> item)async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const LocalizedText('Delete comment?'),content:const Text('Yeh comment permanently delete ho jayega.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const LocalizedText('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(ok!=true)return;
    try{await Supabase.instance.client.from('community_event_comments_v289').delete().eq('id',item['id']).eq('author_id',_uid!);await _load();}
    catch(e){_notice('Comment delete nahi hua: $e');}
  }
  Future<void> _toggleInterest()async{
    final uid=_uid;if(uid==null){_notice('Interested hone ke liye login karein.');return;}
    final ctl=TextEditingController();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(interested?'Interest update karein':'Aap interested kyun hain?'),content:TextField(controller:ctl,minLines:2,maxLines:4,decoration:const InputDecoration(hintText:'Apna message likhein...')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const LocalizedText('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const LocalizedText('Submit'))]));
    if(ok!=true)return;if(ctl.text.trim().isEmpty){_notice('Message likhna zaroori hai.');return;}
    try{await Supabase.instance.client.from('community_event_interests_v289').upsert({'event_id':widget.event.id,'user_id':uid,'message':ctl.text.trim()},onConflict:'event_id,user_id');await _load();}
    catch(e){_notice('Interest save nahi hua: $e');}
    ctl.dispose();
  }
  Future<void> _toggleLike() async {
    final uid = _uid;
    if (uid == null) { _notice('Like karne ke liye login karein.'); return; }
    try {
      final c = Supabase.instance.client;
      if (liked) {
        await c.from('community_event_likes_v289').delete()
            .eq('event_id', widget.event.id).eq('user_id', uid);
        if (mounted) setState(() { liked = false; likeCount = likeCount > 0 ? likeCount - 1 : 0; });
      } else {
        await c.from('community_event_likes_v289').insert({'event_id': widget.event.id, 'user_id': uid});
        if (mounted) setState(() { liked = true; likeCount += 1; });
      }
    } catch (e) { _notice('Like update nahi hua: $e'); }
  }

  Future<void> _toggleSaved()async{
    final uid=_uid;if(uid==null){_notice('Event save karne ke liye login karein.');return;}
    try{
      final c=Supabase.instance.client;
      if(saved){await c.from('saved_community_events_v289').delete().eq('event_id',widget.event.id).eq('user_id',uid);}
      else{await c.from('saved_community_events_v289').insert({'event_id':widget.event.id,'user_id':uid});}
      if(mounted)setState(()=>saved=!saved);
    }catch(e){_notice('Save status update nahi hua: $e');}
  }
  Future<void> _showInterested()async{
    await showModalBottomSheet(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SizedBox(height:MediaQuery.of(ctx).size.height*.65,child:Column(children:[
      const Padding(padding:EdgeInsets.all(16),child:Text('Interested Members',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:navy))),
      Expanded(child:interestedMembers.isEmpty?const Center(child:Text('Abhi koi interested member nahi.')):ListView.builder(itemCount:interestedMembers.length,itemBuilder:(_,i){
        final m=interestedMembers[i];return ListTile(
          leading:const CircleAvatar(child:Icon(Icons.person)),
          title:Text('${m['display_name']}'),
          subtitle:Text('${m['display_headline']}\n${m['message']}',maxLines:3,overflow:TextOverflow.ellipsis),
          onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>EventMemberProfileScreen(userId:m['user_id'].toString()))),
          trailing:IconButton(icon:const Icon(Icons.chat_bubble_outline),onPressed:()=>_startChat(m['user_id'].toString())));
      }))
    ])));
  }
  Future<void> _startChat(String otherId)async{
    final uid=_uid;if(uid==null){_notice('Message karne ke liye login karein.');return;}
    if(uid==otherId){_notice('Yeh aapki hi profile hai.');return;}
    try{
      if (!await _hasAcceptedConnection(uid, otherId)) { _notice('Chat केवल accepted connection के बाद शुरू हो सकती है।'); return; }
      final c=Supabase.instance.client;
      final mine=List<Map<String,dynamic>>.from(await c.from('conversation_members').select('conversation_id').eq('user_id',uid));
      final theirs=List<Map<String,dynamic>>.from(await c.from('conversation_members').select('conversation_id').eq('user_id',otherId));
      final theirIds=theirs.map((r)=>r['conversation_id'].toString()).toSet();
      String? cid;
      for(final r in mine){final id=r['conversation_id'].toString();if(theirIds.contains(id)){
        final members=await c.from('conversation_members').select('user_id').eq('conversation_id',id);
        if(members.length==2){cid=id;break;}
      }}
      if(cid==null){
        final row=await c.from('conversations').insert({'created_by':uid}).select('id').single();
        cid=row['id'].toString();
        await c.from('conversation_members').insert([{'conversation_id':cid,'user_id':uid},{'conversation_id':cid,'user_id':otherId}]);
      }
      final profile=await c.from('profiles').select('full_name,headline,institution,avatar_url').eq('user_id',otherId).maybeSingle()??{};
      final name='${profile['full_name']??'Member'}';
      final role=['${profile['headline']??''}','${profile['institution']??''}'].where((x)=>x.trim().isNotEmpty).join(' • ');
      final chat=DemoChat(name,role.isEmpty?'सदस्य':role,'नई बातचीत शुरू करें','',0,const Color(0xFF315A86),conversationId:cid,otherUserId:otherId,avatarUrl:profile['avatar_url']?.toString());
      if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>SupabaseChatScreen(chat:chat)));
    }catch(e){_notice('Chat open nahi ho saka: $e');}
  }
  Future<void> _deleteEvent()async{
    if(!_owner)return;
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const LocalizedText('Delete Event?'),content:const Text('Event, interests aur comments delete ho jayenge.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const LocalizedText('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))]));
    if(ok!=true)return;
    try{await Supabase.instance.client.from('community_events_v289').delete().eq('id',widget.event.id).eq('organizer_id',_uid!);if(mounted)Navigator.pop(context);}
    catch(e){_notice('Event delete nahi hua: $e');}
  }
  @override Widget build(BuildContext context){
    final e=widget.event;
    return Scaffold(appBar:AppBar(title:const LocalizedText('Event Details'),actions:[
      IconButton(onPressed:_demo?null:_toggleSaved,tooltip:saved?'Unsave Event':'Save Event',icon:Icon(saved?Icons.bookmark:Icons.bookmark_border)),
      IconButton(onPressed:()=>SharePlus.instance.share(ShareParams(text:'${e.title}\n${e.description}\n${e.date} • ${e.location}\nOrganizer: ${e.organizer}\nSanskrit Professional Network')),icon:const Icon(Icons.share_outlined)),
      if(_owner)PopupMenuButton<String>(onSelected:(v){if(v=='edit')_editEventFromDetail();if(v=='delete')_deleteEvent();},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:const LocalizedText('Edit Event')),PopupMenuItem(value:'delete',child:const LocalizedText('Delete Event'))])
    ]),
      body:loading?const Center(child:CircularProgressIndicator(color:gold)):ListView(padding:const EdgeInsets.all(16),children:[
        if(e.bannerUrl!=null)ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.network(e.bannerUrl!,height:190,width:double.infinity,fit:BoxFit.cover)),
        Chip(label:Text(e.category),backgroundColor:gold.withOpacity(.2)),
        Text(e.title,style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:navy)),
        const SizedBox(height:8),Text(e.description,style:const TextStyle(height:1.5)),
        const SizedBox(height:14),_info(Icons.calendar_month,e.date),_info(Icons.location_on_outlined,e.location),
        const SizedBox(height:16),const LocalizedText('Organizer',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:navy)),
        Card(child:ListTile(leading:const CircleAvatar(backgroundColor:gold,child:Icon(Icons.person,color:navy)),title:Text(e.organizer),subtitle:Text(organizerHeadline),
          trailing:Row(mainAxisSize:MainAxisSize.min,children:[
            if(!_demo)TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>EventMemberProfileScreen(userId:e.organizerId))),child:const LocalizedText('Profile')),
            if(!_owner&&!_demo)IconButton(onPressed:()=>_startChat(e.organizerId),icon:const Icon(Icons.chat_outlined))
          ]))),
        if(!_demo)Row(children:[Expanded(child:OutlinedButton.icon(onPressed:_toggleLike,icon:Icon(liked?Icons.favorite:Icons.favorite_border,color:Colors.red),label:Text('$likeCount Like${likeCount==1?'':'s'}'))),const SizedBox(width:8),Expanded(child:FilledButton.tonal(onPressed:_toggleInterest,child:Text(interested?'Update Interest & Comment':'I’m Interested')))]),
        if(!_demo)TextButton.icon(onPressed:_showInterested,icon:const Icon(Icons.people_outline),label:Text('${interestedMembers.length} Interested Members')),
        const Divider(height:28),const LocalizedText('Discussion & Comments',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold,color:navy)),
        if(!_demo)Row(children:[Expanded(child:TextField(controller:commentController,minLines:1,maxLines:3,decoration:const InputDecoration(hintText:'अपना comment लिखें...'))),IconButton(onPressed:sending?null:_postComment,icon:sending?const CircularProgressIndicator():const Icon(Icons.send,color:navy))]),
        if(comments.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:16),child:Text('अभी कोई comment नहीं है।')),
        ...comments.map((c)=>ListTile(contentPadding:EdgeInsets.zero,leading:const CircleAvatar(child:Icon(Icons.person)),title:Text('${c['display_name']}'),subtitle:Text('${c['body']}'),
          trailing:c['author_id']==_uid?PopupMenuButton<String>(onSelected:(v){if(v=='edit')_editComment(c);if(v=='delete')_deleteComment(c);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit')),PopupMenuItem(value:'delete',child:Text('Delete'))]):null)),
        if(_demo)const Text('यह event record live backend से जुड़ा नहीं है।',style:TextStyle(color:Colors.black54,fontSize:12)),
      ]));
  }
  Future<void> _editEventFromDetail()async{
    final e=widget.event;
    final title=TextEditingController(text:e.title),category=TextEditingController(text:e.category),date=TextEditingController(text:e.rawDate??e.date),location=TextEditingController(text:e.location),description=TextEditingController(text:e.description);
    String? banner=e.bannerUrl;
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('Edit Event'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:title,decoration:const InputDecoration(labelText:'Title')),TextField(controller:category,decoration:const InputDecoration(labelText:'Category')),
      TextField(controller:date,decoration:const InputDecoration(labelText:'Date (YYYY-MM-DD)')),TextField(controller:location,decoration:const InputDecoration(labelText:'Location')),
      TextField(controller:description,minLines:3,maxLines:5,decoration:const InputDecoration(labelText:'Description')),
      if(banner!=null)ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.network(banner!,height:90,width:double.infinity,fit:BoxFit.cover)),
      OutlinedButton.icon(onPressed:()async{
        final picked=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:85,maxWidth:1600);
        if(picked==null)return;
        try{
          final bytes=await picked.readAsBytes();final ext=picked.name.split('.').last.toLowerCase();
          final safe=['jpg','jpeg','png','webp'].contains(ext)?ext:'jpg';
          final path='${_uid}/events/${DateTime.now().microsecondsSinceEpoch}_banner.$safe';
          await Supabase.instance.client.storage.from('post-media').uploadBinary(path,bytes,
            fileOptions:FileOptions(contentType:safe=='png'?'image/png':safe=='webp'?'image/webp':'image/jpeg'));
          banner=Supabase.instance.client.storage.from('post-media').getPublicUrl(path);
        }catch(err){_notice('Banner upload failed: $err');}
      },icon:const Icon(Icons.image_outlined),label:const Text('Change Banner'))
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const LocalizedText('Cancel')),FilledButton(onPressed:()async{
      if(DateTime.tryParse(date.text.trim())==null||title.text.trim().isEmpty||description.text.trim().isEmpty){_notice('Required fields aur valid date bharein.');return;}
      try{await Supabase.instance.client.from('community_events_v289').update({'title':title.text.trim(),'category':category.text.trim(),'event_date':date.text.trim(),'location':location.text.trim(),'description':description.text.trim(),'banner_url':banner,'updated_at':DateTime.now().toUtc().toIso8601String()}).eq('id',e.id).eq('organizer_id',_uid!);if(ctx.mounted)Navigator.pop(ctx);if(mounted){Navigator.pop(context);}}
      catch(err){_notice('Event update nahi hua: $err');}
    },child:const Text('Save'))]));
    title.dispose();category.dispose();date.dispose();location.dispose();description.dispose();
  }
  Widget _info(IconData icon,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[Icon(icon,color:blue,size:18),const SizedBox(width:8),Expanded(child:Text(value))]));
}

class EventMemberProfileScreen extends StatefulWidget{
  final String userId;
  const EventMemberProfileScreen({super.key,required this.userId});
  @override State<EventMemberProfileScreen> createState()=>_EventMemberProfileScreenState();
}
class _EventMemberProfileScreenState extends State<EventMemberProfileScreen>{
  Map<String,dynamic>? profile;bool loading=true;
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    try{final p=await Supabase.instance.client.from('profiles').select('user_id,full_name,headline,institution,location,research_interests,about,avatar_url,skills,education,experience,publications').eq('user_id',widget.userId).maybeSingle();if(mounted)setState(() { profile=p; loading=false; });}
    catch(e){if(mounted)setState(()=>loading=false);}
  }
  Future<void> _message()async{
    final uid=Supabase.instance.client.auth.currentUser?.id;if(uid==null)return;
    try{
      if (!await _hasAcceptedConnection(uid, widget.userId)) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat केवल accepted connection के बाद शुरू हो सकती है।'))); return; }
      final c=Supabase.instance.client;
      final mine=await c.from('conversation_members').select('conversation_id').eq('user_id',uid);
      final theirs=await c.from('conversation_members').select('conversation_id').eq('user_id',widget.userId);
      final theirsIds=theirs.map((r)=>'${r['conversation_id']}').toSet();String? cid;
      for(final r in mine){final id='${r['conversation_id']}';if(theirsIds.contains(id)){final ms=await c.from('conversation_members').select('user_id').eq('conversation_id',id);if(ms.length==2){cid=id;break;}}}
      if(cid==null){final r=await c.from('conversations').insert({'created_by':uid}).select('id').single();cid='${r['id']}';await c.from('conversation_members').insert([{'conversation_id':cid,'user_id':uid},{'conversation_id':cid,'user_id':widget.userId}]);}
      final p=profile??{};final chat=DemoChat('${p['full_name']??'Member'}','${p['headline']??p['institution']??'सदस्य'}','नई बातचीत शुरू करें','',0,const Color(0xFF315A86),conversationId:cid,otherUserId:widget.userId);
      if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>SupabaseChatScreen(chat:chat)));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Chat open nahi ho saka: $e')));}
  }
  @override Widget build(BuildContext context){
    final p=profile??{};
    return Scaffold(appBar:AppBar(title:const LocalizedText('Professional Profile')),body:loading?const Center(child:CircularProgressIndicator(color:gold)):profile==null?const Center(child:Text('Profile available nahi hai.')):ListView(padding:const EdgeInsets.all(16),children:[
      CircleAvatar(radius:42,backgroundColor:navy,backgroundImage:p['avatar_url']!=null?NetworkImage('${p['avatar_url']}'):null,child:p['avatar_url']==null?const Icon(Icons.person,color:gold,size:40):null),
      const SizedBox(height:12),
      Center(child:Text('${p['full_name']??'Member'}',style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold,color:navy))),
      if (_isRealPublicProfileValue(p['headline']?.toString())) Center(child:Text(p['headline'].toString().trim(),textAlign:TextAlign.center)),
      if (_profileListText(p['research_interests']).isNotEmpty) Center(child:Padding(padding:const EdgeInsets.only(top:4),child:Text(_profileListText(p['research_interests']),textAlign:TextAlign.center))),
      if (_isRealPublicProfileValue(p['location']?.toString())) Center(child:Padding(padding:const EdgeInsets.only(top:4),child:Text(p['location'].toString().trim()))),
      if(Supabase.instance.client.auth.currentUser?.id!=widget.userId)Padding(padding:const EdgeInsets.symmetric(vertical:14),child:FilledButton.icon(onPressed:_message,icon:const Icon(Icons.chat),label:const Text('Message'))),
      if(_isRealPublicProfileValue(p['about']?.toString()))_section('About',p['about'].toString().trim()),
      ..._profileListSection('Skills', p['skills']),
      ..._profileListSection('Education', p['education']),
      ..._profileListSection('Experience', p['experience']),
      ..._profileListSection('Publications', p['publications']),
    ]));
  }
  String _profileListText(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).join(' • ');
    final value = (raw ?? '').toString().trim();
    return _isRealPublicProfileValue(value) ? value : '';
  }
  List<Widget> _profileListSection(String title, dynamic raw) {
    final values = raw is List ? raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList() : <String>[];
    if (values.isEmpty) return const <Widget>[];
    return <Widget>[_section(title, values.join('\n'))];
  }
  Widget _section(String title,String value)=>Card(margin:const EdgeInsets.only(top:12),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.bold,color:navy)),const SizedBox(height:6),Text(value)])));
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
  Future<void> send([String? suggested]) async {
    final question = (suggested ?? input.text).trim();
    if (question.isEmpty || busy) return;
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sanskrit AI उपयोग करने के लिए login करें।'))); return;
    }
    setState(() { busy = true; conversation.add({'role':'user','text':question}); input.clear(); });
    try {
      final result = await Supabase.instance.client.functions.invoke('sanskrit-ai', body: {'messages': conversation.map((m) => {'role':m['role'],'content':m['text']}).toList()});
      final data = result.data;
      final answer = data is Map ? (data['answer'] ?? data['error'] ?? '').toString() : '';
      if (answer.isEmpty) throw Exception('AI service returned an empty response.');
      if (mounted) setState(() => conversation.add({'role':'assistant','text':answer}));
    } catch (e) {
      if (mounted) { setState(() { if (conversation.isNotEmpty && conversation.last['role']=='user') conversation.removeLast(); }); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI उत्तर नहीं मिला: $e'))); }
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override void dispose() { input.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: LocalizedText('Sanskrit AI Assistant', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(tooltip: tr('Clear chat'), onPressed: () => setState(() => conversation.clear()), icon: const Icon(Icons.delete_outline))]),
    body: Column(children: [
      Container(width: double.infinity, margin: const EdgeInsets.fromLTRB(14, 8, 14, 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)), child: Row(children: [Icon(Icons.auto_awesome, color: gold, size: 30), SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [LocalizedText('संस्कृत ज्ञान सहायक', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)), LocalizedText('व्याकरण • अनुवाद • श्लोक • अध्ययन', style: TextStyle(color: Colors.white70, fontSize: 12))]))])),
      if (conversation.isEmpty) Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [LocalizedText('नमस्कार! आज आप क्या जानना चाहते हैं?', style: TextStyle(color: navy, fontSize: 20, fontWeight: FontWeight.bold)), SizedBox(height: 7), LocalizedText('नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।'), SizedBox(height: 16), ...prompts.map((p) => Card(color: Colors.white, child: ListTile(leading: const Icon(Icons.lightbulb_outline, color: navy), title: LocalizedText(p, style: const TextStyle(fontSize: 13)), trailing: const Icon(Icons.arrow_forward_ios, size: 14), onTap: () => send(p))))]))
      else Expanded(child: ListView.builder(padding: const EdgeInsets.all(14), itemCount: conversation.length + (busy ? 1 : 0), itemBuilder: (context, i) { if (i == conversation.length) return Padding(padding: EdgeInsets.all(12), child: Align(alignment: Alignment.centerLeft, child: CircularProgressIndicator())); final m = conversation[i]; final mine = m['role'] == 'user'; return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(constraints: const BoxConstraints(maxWidth: 310), margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: mine ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: mine ? null : Border.all(color: Colors.black12)), child: Text(m['text']!, style: TextStyle(color: mine ? Colors.white : navy, height: 1.4)))); })),
      Container(padding: EdgeInsets.fromLTRB(12, 9, 12, MediaQuery.of(context).padding.bottom + 10), color: Colors.white, child: Row(children: [Expanded(child: TextField(controller: input, minLines: 1, maxLines: 4, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: InputDecoration(hint: LocalizedText('अपना संस्कृत प्रश्न लिखें...'), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)))), SizedBox(width: 8), IconButton.filled(onPressed: busy ? null : () => send(), style: IconButton.styleFrom(backgroundColor: navy, foregroundColor: gold), icon: const Icon(Icons.send))])),
      Padding(padding: EdgeInsets.fromLTRB(14, 0, 14, 8), child: LocalizedText('AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.black54))),
    ]),
  );
}

class AboutPlatformScreen extends StatelessWidget {
  const AboutPlatformScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: LocalizedText('About Sanskrit Professional Network', style: const TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset('assets/sanskrit_network_logo.png', width: 68, height: 68, fit: BoxFit.contain)),
          const SizedBox(height: 12),
          const Text('Sanskrit Professional Network', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          const Text('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 13)),
          const SizedBox(height: 10),
          LocalizedText('यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।', style: const TextStyle(color: Colors.white, height: 1.45)),
        ])),
      const SizedBox(height: 14),
      _aboutSection(context, Icons.flag_outlined, 'हमारा उद्देश्य', 'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।'),
      _aboutSection(context, Icons.visibility_outlined, 'हमारा दृष्टिकोण', 'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।'),
      _aboutSection(context, Icons.grid_view_rounded, 'मुख्य सुविधाएँ', 'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।'),
      _aboutSection(context, Icons.groups_outlined, 'हमारा समुदाय', 'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।'),
      const SizedBox(height: 12),
      Center(child: LocalizedText('Version 1.0 • Sanskrit Professional Network', style: const TextStyle(color: Colors.black45, fontSize: 11))),
    ]),
  );
  static Widget _aboutSection(BuildContext context, IconData icon, String title, String body) => Card(
    color: Colors.white, margin: const EdgeInsets.only(bottom: 10),
    child: Padding(padding: const EdgeInsets.all(15), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: navy, size: 23), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LocalizedText(title, style: const TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 6), LocalizedText(body, style: const TextStyle(height: 1.45, color: Colors.black87)),
      ])),
    ])),
  );
}

class DemoChat {
  final String name, role;
  String lastMessage, time;
  int unread;
  final Color avatarColor;
  /// Demo-only presence state; real presence requires the connected backend.
  final bool isOnline;
  /// Non-null only for conversations loaded from Supabase.
  final String? conversationId;
  final String? otherUserId;
  final String? avatarUrl;
  final List<ChatMessage> messages = [];
  DemoChat(this.name, this.role, this.lastMessage, this.time, this.unread, this.avatarColor,
      {this.isOnline = false, this.conversationId, this.otherUserId, this.avatarUrl});
}
class ChatMessage {
  String text;
  final String time;
  final bool mine;
  final String? id;
  final DateTime? createdAt;
  /// Demo receipt states: false/false = sent, true/false = delivered, true/true = read.
  bool delivered;
  bool read;
  bool deletedForEveryone;
  String? replyTo;
  final String? attachmentUrl;
  final String? attachmentType;
  final String? attachmentName;
  ChatMessage(this.text, this.time, this.mine,
      {this.delivered = false, this.read = false,
      this.deletedForEveryone = false, this.replyTo, this.id, this.createdAt,
      this.attachmentUrl, this.attachmentType, this.attachmentName});
}
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override State<MessagesScreen> createState() => _MessagesScreenState();
}
class _MessagesScreenState extends State<MessagesScreen> {
  String query = '';
  bool loading = false;
  String? loadError;
  List<DemoChat> liveChats = [];
  final List<DemoChat> demoChats = <DemoChat>[];

  bool get _hasLiveSession =>
      SupabaseConfig.isConfigured && Supabase.instance.client.auth.currentUser != null;
  List<DemoChat> get chats => _hasLiveSession ? liveChats : <DemoChat>[];

  @override void initState() {
    super.initState();
    if (_hasLiveSession) _loadLiveChats();
  }

  Future<void> _loadLiveChats() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    setState(() { loading = true; loadError = null; });
    try {
      final memberships = await client.from('conversation_members')
          .select('conversation_id')
          .eq('user_id', user.id);
      final loaded = <DemoChat>[];
      for (final membership in memberships) {
        final conversationId = membership['conversation_id'] as String;
        // Opening the Messages inbox confirms that incoming messages reached this account.
        try {
          await client.rpc('mark_conversation_messages_delivered', params: {
            'p_conversation_id': conversationId,
          });
        } catch (e) {
          debugPrint('Delivered receipt update failed: $e');
        }
        final members = await client.from('conversation_members')
            .select('user_id, profiles(full_name,headline,institution,last_seen_at,avatar_url)')
            .eq('conversation_id', conversationId);
        final other = members.firstWhere(
          (m) => m['user_id'] != user.id,
          orElse: () => <String, dynamic>{},
        );
        if (other.isEmpty) continue;
        final profile = other['profiles'] as Map<String, dynamic>? ?? {};
        final name = (profile['full_name'] as String?)?.trim();
        final role = [
          (profile['headline'] as String?)?.trim() ?? '',
          (profile['institution'] as String?)?.trim() ?? '',
        ].where((v) => v.isNotEmpty).join(' • ');
        final messageRows = await client.from('messages')
            .select('body,created_at,sender_id,attachment_type,attachment_name')
            .eq('conversation_id', conversationId)
            .order('created_at', ascending: false)
            .limit(1);
        final last = messageRows.isEmpty ? null : messageRows.first;
        final lastText = last == null ? 'नई बातचीत शुरू करें' : (last['attachment_type'] == 'audio' ? '🎤 Voice message' : (last['attachment_type'] != null ? '📎 ${last['attachment_name'] ?? 'Attachment'}' : (last['body'] as String? ?? '')));
        final time = last == null ? '' : _chatTime(last['created_at'] as String?);
        final lastSeen = DateTime.tryParse(profile['last_seen_at']?.toString() ?? '')?.toUtc();
        final online = lastSeen != null && DateTime.now().toUtc().difference(lastSeen).inSeconds <= 65;
        loaded.add(DemoChat(
          name?.isNotEmpty == true ? name! : 'Sanskrit Network Member',
          role.isEmpty ? 'सदस्य' : role,
          lastText, time, 0, const Color(0xFF315A86),
          isOnline: online,
          conversationId: conversationId,
          otherUserId: other['user_id'] as String?,
          avatarUrl: profile['avatar_url']?.toString(),
        ));
      }
      loaded.sort((a, b) => b.time.compareTo(a.time));
      if (mounted) setState(() { liveChats = loaded; loading = false; });
    } catch (e) {
      if (mounted) setState(() { loading = false; loadError = e.toString(); });
    }
  }

  String _chatTime(String? value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return TimeOfDay.fromDateTime(date).format(context);
    }
    return '${date.day}/${date.month}';
  }

  Future<void> _startNewChat() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await client.from('profiles')
          .select('user_id,full_name,headline,institution,avatar_url')
          .neq('user_id', user.id)
          .order('full_name');
      if (!mounted) return;
      if (rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('अभी कोई अन्य registered member उपलब्ध नहीं है।')));
        return;
      }
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, isScrollControlled: true, showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(height: MediaQuery.of(sheetContext).size.height * .7,
            child: Column(children: [
              const Padding(padding: EdgeInsets.all(16), child: Text('नई बातचीत शुरू करें',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy))),
              Expanded(child: ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final row = rows[i] as Map<String, dynamic>;
                  final name = (row['full_name'] as String?)?.trim();
                  final subtitle = [
                    (row['headline'] as String?)?.trim() ?? '',
                    (row['institution'] as String?)?.trim() ?? '',
                  ].where((v) => v.isNotEmpty).join(' • ');
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: navy,
                      backgroundImage: (row['avatar_url']?.toString().isNotEmpty == true)
                          ? NetworkImage(row['avatar_url'].toString()) : null,
                      child: (row['avatar_url']?.toString().isNotEmpty == true) ? null :
                        Text((name?.isNotEmpty == true ? name![0] : 'S'), style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(name?.isNotEmpty == true ? name! : 'Member'),
                    subtitle: Text(subtitle.isEmpty ? 'Sanskrit Network member' : subtitle),
                    onTap: () => Navigator.pop(sheetContext, row),
                  );
                },
              )),
            ]),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      final otherId = selected['user_id'] as String;
      // Reuse an existing one-to-one conversation if one already exists.
      for (final chat in liveChats) {
        if (chat.otherUserId == otherId && chat.conversationId != null) {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => SupabaseChatScreen(chat: chat))).then((_) => _loadLiveChats());
          return;
        }
      }
      final created = await client.from('conversations')
          .insert({'created_by': user.id}).select('id').single();
      final conversationId = created['id'] as String;
      await client.from('conversation_members').insert([
        {'conversation_id': conversationId, 'user_id': user.id},
        {'conversation_id': conversationId, 'user_id': otherId},
      ]);
      final profile = selected;
      final name = (profile['full_name'] as String?)?.trim();
      final role = [
        (profile['headline'] as String?)?.trim() ?? '',
        (profile['institution'] as String?)?.trim() ?? '',
      ].where((v) => v.isNotEmpty).join(' • ');
      final chat = DemoChat(name?.isNotEmpty == true ? name! : 'Member',
        role.isEmpty ? 'सदस्य' : role, 'नई बातचीत शुरू करें', '',
        0, const Color(0xFF315A86),
        conversationId: conversationId, otherUserId: otherId, avatarUrl: profile['avatar_url']?.toString());
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => SupabaseChatScreen(chat: chat))).then((_) => _loadLiveChats());
      await _loadLiveChats();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('नई बातचीत शुरू नहीं हो सकी: $e')));
    }
  }

  @override Widget build(BuildContext context) {
    final visible = chats.where((c) => '${c.name} ${c.role}'.toLowerCase().contains(query.toLowerCase())).toList();
    final unreadTotal = chats.fold<int>(0, (sum, c) => sum + c.unread);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: tr('Menu'), onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
        title: LocalizedText('सन्देशाः', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (_hasLiveSession) IconButton(tooltip: 'Refresh', onPressed: _loadLiveChats, icon: const Icon(Icons.refresh)),
          Padding(padding: const EdgeInsets.only(right: 16), child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: gold.withOpacity(.25), borderRadius: BorderRadius.circular(18)),
              child: LocalizedText('$unreadTotal unread', style: const TextStyle(color: navy, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          )),
        ],
      ),
      floatingActionButton: _hasLiveSession
          ? FloatingActionButton(onPressed: _startNewChat, backgroundColor: navy,
              child: const Icon(Icons.edit, color: gold))
          : null,
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(15, 6, 15, 12),
          child: TextField(onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(hintText: tr('बातचीत या व्यक्ति खोजें...'), prefixIcon: const Icon(Icons.search)))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
          child: Row(children: [
            Expanded(child: LocalizedText('हाल की बातचीत', style: TextStyle(color: navy, fontSize: 17, fontWeight: FontWeight.bold))),
            LocalizedText('${visible.length} chats', style: const TextStyle(color: Colors.black45, fontSize: 12)),
          ])),
        if (loading) const LinearProgressIndicator(minHeight: 2),
        if (loadError != null) Padding(padding: const EdgeInsets.all(10),
          child: Text('Messages load nahi ho paaye: $loadError', style: const TextStyle(color: Colors.red, fontSize: 11))),
        Expanded(child: visible.isEmpty
          ? Center(child: LocalizedText(_hasLiveSession
              ? (loading ? 'बातचीत लोड हो रही है...' : 'अभी कोई बातचीत नहीं है। नई बातचीत शुरू करें।')
              : 'कोई बातचीत नहीं मिली।'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
              itemBuilder: (context, index) {
                final chat = visible[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                  leading: Stack(clipBehavior: Clip.none, children: [
                    CircleAvatar(radius: 26, backgroundColor: chat.avatarColor,
                      backgroundImage: chat.avatarUrl != null && chat.avatarUrl!.isNotEmpty ? NetworkImage(chat.avatarUrl!) : null,
                      child: chat.avatarUrl == null || chat.avatarUrl!.isEmpty
                          ? Text(chat.name.isEmpty ? '?' : chat.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold))
                          : null),
                    if (chat.isOnline) Positioned(right: -1, bottom: -1, child: Container(width: 13, height: 13, decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
                  ]),
                  title: Text(chat.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
                  subtitle: Padding(padding: const EdgeInsets.only(top: 4),
                    child: Text(chat.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54))),
                  trailing: Text(chat.time, style: const TextStyle(fontSize: 11, color: Colors.black45)),
                  onTap: () {
                    if (chat.conversationId != null) {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => SupabaseChatScreen(chat: chat)))
                        .then((_) => _loadLiveChats());
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('यह conversation live database से जुड़ी नहीं है।')),
                      );
                    }
                  },
                );
              },
            )),
      ]),
    );
  }
}

Future<bool> _hasAcceptedConnection(String firstUserId, String secondUserId) async {
  if (firstUserId.isEmpty || secondUserId.isEmpty || firstUserId == secondUserId) return false;
  final rows = await Supabase.instance.client.from('connections').select('id')
    .eq('status', 'accepted')
    .or('and(requester_id.eq.$firstUserId,receiver_id.eq.$secondUserId),and(requester_id.eq.$secondUserId,receiver_id.eq.$firstUserId)')
    .limit(1);
  return rows.isNotEmpty;
}

class SupabaseChatScreen extends StatefulWidget {
  final DemoChat chat;
  const SupabaseChatScreen({super.key, required this.chat});
  @override State<SupabaseChatScreen> createState() => _SupabaseChatScreenState();
}

class _SupabaseChatScreenState extends State<SupabaseChatScreen> {
  final controller = TextEditingController();
  final scrollController = ScrollController();
  final List<ChatMessage> messages = [];
  RealtimeChannel? channel;
  bool loading = true;
  bool _connectionAllowed = false;
  bool sending = false;
  bool recording = false;
  bool _otherOnline = false;
  Timer? _presenceTimer;
  String? error;
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingMessageId;

  SupabaseClient get _client => Supabase.instance.client;
  String get _conversationId => widget.chat.conversationId!;

  @override
  void initState() {
    super.initState();
    _authorizeChatAndStart();
  }

  Future<void> _authorizeChatAndStart() async {
    final uid = _client.auth.currentUser?.id;
    final other = widget.chat.otherUserId;
    try {
      if (uid == null || other == null || !await _hasAcceptedConnection(uid, other)) {
        if (mounted) setState(() { _connectionAllowed = false; loading = false; error = 'Chat केवल accepted connections के बीच उपलब्ध है।'; });
        return;
      }
      if (!mounted) return;
      setState(() => _connectionAllowed = true);
      _loadMessages();
      _refreshOtherPresence();
      _presenceTimer = Timer.periodic(const Duration(seconds: 20), (_) { _sendPresenceHeartbeat(); _refreshOtherPresence(); });
      _sendPresenceHeartbeat();
      channel = _client.channel('chat-$_conversationId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public', table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id', value: _conversationId),
        callback: (payload) {
          unawaited(_addRow(payload.newRecord));
          if (payload.newRecord['sender_id']?.toString() !=
              _client.auth.currentUser?.id) {
            _markIncomingDeliveredAndRead();
          }
        },
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public', table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id', value: _conversationId),
        callback: (payload) => _updateReceipt(payload.newRecord),
      )
      ..subscribe();
    } catch (e) {
      if (mounted) setState(() { _connectionAllowed = false; loading = false; error = 'Connection verify nahi ho saka: $e'; });
    }
  }

  Future<void> _sendPresenceHeartbeat() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    try { await _client.from('profiles').update({'last_seen_at': DateTime.now().toUtc().toIso8601String()}).eq('user_id', id); } catch (_) {}
  }

  Future<void> _refreshOtherPresence() async {
    final id = widget.chat.otherUserId;
    if (id == null || id.isEmpty) return;
    try {
      final row = await _client.from('profiles').select('last_seen_at').eq('user_id', id).maybeSingle();
      final seen = DateTime.tryParse(row?['last_seen_at']?.toString() ?? '')?.toUtc();
      final online = seen != null && DateTime.now().toUtc().difference(seen).inSeconds <= 65;
      if (mounted && online != _otherOnline) setState(() => _otherOnline = online);
    } catch (_) {}
  }

  Future<void> _addRow(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null) return;
    final index = messages.indexWhere((m) => m.id == id);
    final senderId = row['sender_id']?.toString();
    final currentId = _client.auth.currentUser?.id;
    final created = DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal();
    final deliveredAt = row['delivered_at']?.toString();
    final readAt = row['read_at']?.toString();
    final storagePath = row['attachment_url']?.toString();
    String? playableUrl;
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        playableUrl = await _client.storage
            .from('chat-media')
            .createSignedUrl(storagePath, 3600);
      } catch (e) {
        debugPrint('Chat attachment URL error: $e');
      }
    }
    if (!mounted) return;
    final message = ChatMessage(
      row['body']?.toString() ?? '',
      created == null ? '' : TimeOfDay.fromDateTime(created).format(context),
      senderId == currentId,
      id: id,
      createdAt: created,
      delivered: deliveredAt != null,
      read: readAt != null,
      attachmentUrl: playableUrl,
      attachmentType: row['attachment_type']?.toString(),
      attachmentName: row['attachment_name']?.toString(),
      deletedForEveryone: row['body']?.toString() == 'यह संदेश हटा दिया गया',
    );
    setState(() {
      if (index >= 0) {
        messages[index].delivered = message.delivered;
        messages[index].read = message.read;
      } else {
        messages.add(message);
      }
      messages.sort((a, b) => (a.createdAt ?? DateTime(2000))
          .compareTo(b.createdAt ?? DateTime(2000)));
      if (messages.isNotEmpty) {
        widget.chat.lastMessage = messages.last.attachmentType == 'audio'
            ? '🎤 Voice message'
            : messages.last.attachmentType != null
                ? '📎 ${messages.last.attachmentName ?? 'Attachment'}'
                : messages.last.text;
        widget.chat.time = messages.last.time;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _updateReceipt(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null || !mounted) return;
    final index = messages.indexWhere((m) => m.id == id);
    if (index < 0) return;
    setState(() {
      messages[index].delivered = row['delivered_at'] != null;
      messages[index].read = row['read_at'] != null;
      if (row['body'] != null) { messages[index].text = row['body'].toString(); messages[index].deletedForEveryone = row['body'].toString() == 'यह संदेश हटा दिया गया'; }
    });
  }

  Future<void> _loadMessages() async {
    try {
      final rows = await _client.from('messages')
        .select('id,body,sender_id,created_at,delivered_at,read_at,attachment_url,attachment_type,attachment_name')
        .eq('conversation_id', _conversationId)
        .order('created_at');
      for (final row in rows) {
        await _addRow(Map<String, dynamic>.from(row));
      }
      if (mounted) setState(() { loading = false; error = null; });
      await _markIncomingDeliveredAndRead();
    } catch (e) {
      if (mounted) setState(() { loading = false; error = e.toString(); });
    }
  }

  Future<void> _markIncomingDeliveredAndRead() async {
    try {
      await _client.rpc('mark_conversation_messages_read', params: {
        'p_conversation_id': _conversationId,
      });
    } catch (e) {
      // Keep the conversation usable if receipt RPC has not been installed yet.
      debugPrint('Message receipt update failed: $e');
    }
  }

  Future<void> _editSupabaseMessage(ChatMessage message) async {
    if (!message.mine || message.deletedForEveryone || message.id == null || message.attachmentType != null) return;
    final editController = TextEditingController(text: message.text);
    final updated = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const LocalizedText('Edit message'),
      content: TextField(controller: editController, autofocus: true, minLines: 1, maxLines: 5),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const LocalizedText('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, editController.text.trim()), child: const LocalizedText('Save'))],
    ));
    editController.dispose();
    if (updated == null || updated.isEmpty || updated == message.text) return;
    try {
      final saved = await _client.from('messages')
          .update({'body': updated, 'delivered_at': null, 'read_at': null})
          .eq('id', message.id!)
          .eq('sender_id', _client.auth.currentUser!.id)
          .select('id')
          .maybeSingle();
      if (saved == null) throw Exception('Database permission denied or message not found.');
      if (mounted) setState(() { message.text = updated; message.delivered = false; message.read = false; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message edit nahi hua: $e')));
    }
  }

  Future<void> _deleteSupabaseMessage(ChatMessage message) async {
    if (!message.mine || message.id == null) return;
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const LocalizedText('Delete message?'), content: const Text('यह संदेश बातचीत से सभी के लिए हट जाएगा।'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const LocalizedText('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const LocalizedText('Delete'))],
    ));
    if (confirm != true) return;
    try {
      final saved = await _client.from('messages')
          .update({
            'body': 'यह संदेश हटा दिया गया',
            'attachment_url': null,
            'attachment_type': null,
            'attachment_name': null,
          })
          .eq('id', message.id!)
          .eq('sender_id', _client.auth.currentUser!.id)
          .select('id')
          .maybeSingle();
      if (saved == null) throw Exception('Database permission denied or message not found.');
      if (mounted) setState(() { message.text = 'यह संदेश हटा दिया गया'; message.deletedForEveryone = true; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message delete nahi hua: $e')));
    }
  }

  void _showSupabaseMessageActions(ChatMessage message) {
    showModalBottomSheet(context: context, showDragHandle: true, builder: (sheet) => SafeArea(child: Wrap(children: [
      if (message.mine && !message.deletedForEveryone && message.attachmentType == null) ListTile(leading: const Icon(Icons.edit_outlined), title: const LocalizedText('Edit message'), onTap: () { Navigator.pop(sheet); _editSupabaseMessage(message); }),
      if (message.mine) ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const LocalizedText('Delete for everyone'), onTap: () { Navigator.pop(sheet); _deleteSupabaseMessage(message); }),
      ListTile(leading: const Icon(Icons.close), title: const LocalizedText('Cancel'), onTap: () => Navigator.pop(sheet)),
    ])));
  }

  Future<void> _sendMessage() async {
    if (!_connectionAllowed) return;
    final text = controller.text.trim();
    final user = _client.auth.currentUser;
    if (text.isEmpty || user == null || sending) return;
    setState(() => sending = true);
    try {
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': text,
      });
      controller.clear();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('संदेश नहीं भेजा जा सका: $e')));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _sendPickedAttachment() async {
    if (!_connectionAllowed || sending) return;
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
        withData: false,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final localPath = file.path;
      if (localPath == null || localPath.isEmpty) {
        throw Exception('File path nahi mila. Dobara select karein.');
      }
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Login required');
      final ext = (file.extension ?? '').toLowerCase();
      String type = 'document';
      if (['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(ext)) {
        type = 'image';
      } else if (['mp4', 'mov', 'm4v', 'webm'].contains(ext)) {
        type = 'video';
      } else if (['mp3', 'm4a', 'aac', 'wav', 'ogg'].contains(ext)) {
        type = 'audio';
      }
      if (file.size > 50 * 1024 * 1024) {
        throw Exception('File size 50 MB se kam honi chahiye.');
      }
      setState(() => sending = true);
      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final storagePath = '$_conversationId/${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      final contentType = file.extension == null ? 'application/octet-stream' : _chatMimeType(ext);
      await _client.storage.from('chat-media').upload(
        storagePath,
        io.File(localPath),
        fileOptions: FileOptions(contentType: contentType, upsert: false),
      );
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': '',
        'attachment_url': storagePath,
        'attachment_type': type,
        'attachment_name': file.name,
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attachment send nahi hua: $e')));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  String _chatMimeType(String ext) {
    const types = {
      'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png',
      'webp': 'image/webp', 'gif': 'image/gif', 'mp4': 'video/mp4',
      'mov': 'video/quicktime', 'm4v': 'video/x-m4v', 'webm': 'video/webm',
      'pdf': 'application/pdf', 'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain', 'mp3': 'audio/mpeg', 'm4a': 'audio/mp4',
      'aac': 'audio/aac', 'wav': 'audio/wav', 'ogg': 'audio/ogg',
    };
    return types[ext] ?? 'application/octet-stream';
  }

  Future<void> _startVoiceRecording() async {
    if (!_connectionAllowed || recording || sending) return;
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice message ke liye microphone permission dein.')));
        return;
      }
      final user = _client.auth.currentUser;
      if (user == null) throw Exception('Login required');
      final path = '${io.Directory.systemTemp.path}/spn_voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      if (mounted) setState(() { recording = true; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recording start nahi hui: $e')));
    }
  }

  Future<void> _stopAndSendVoice() async {
    if (!recording || sending) return;
    setState(() { recording = false; sending = true; });
    try {
      final path = await _recorder.stop();
      final user = _client.auth.currentUser;
      if (path == null || user == null) return;
      final file = io.File(path);
      if (!await file.exists() || await file.length() < 500) return;
      final storagePath = '$_conversationId/${user.id}/${DateTime.now().microsecondsSinceEpoch}_voice.m4a';
      await _client.storage.from('chat-media').upload(
        storagePath, file,
        fileOptions: const FileOptions(contentType: 'audio/mp4', upsert: false),
      );
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': '',
        'attachment_url': storagePath,
        'attachment_type': 'audio',
        'attachment_name': 'Voice message',
      });
      try { await file.delete(); } catch (_) {}
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voice message send nahi hua: $e')));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Widget _attachmentView(ChatMessage message) {
    if (message.deletedForEveryone) return const SizedBox.shrink();
    final url = message.attachmentUrl;
    final type = message.attachmentType;
    if (url == null || type == null) return const SizedBox.shrink();
    if (type == 'image') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: GestureDetector(
          onTap: () => showDialog(context: context, builder: (_) => Dialog(
            child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)))),
          child: ClipRRect(borderRadius: BorderRadius.circular(10),
            child: Image.network(url, width: 220, height: 170, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Text('Image load nahi hui'))),
        ),
      );
    }
    if (type == 'audio') {
      final isPlaying = _playingMessageId == message.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () async {
              try {
                if (isPlaying) {
                  await _audioPlayer.stop();
                  if (mounted) setState(() => _playingMessageId = null);
                } else {
                  await _audioPlayer.stop();
                  await _audioPlayer.play(UrlSource(url));
                  if (mounted) setState(() => _playingMessageId = message.id);
                  _audioPlayer.onPlayerComplete.first.then((_) {
                    if (mounted) setState(() => _playingMessageId = null);
                  });
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Audio play nahi hua: $e')));
              }
            },
            icon: Icon(isPlaying ? Icons.stop_circle : Icons.play_circle_fill,
              size: 34, color: message.mine ? gold : navy),
          ),
          Text('Voice message', style: TextStyle(color: message.mine ? Colors.white : navy)),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: () async {
          final uri = Uri.tryParse(url);
          if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
        },
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(type == 'video' ? Icons.play_circle_fill : Icons.insert_drive_file,
            color: message.mine ? gold : navy, size: 30),
          const SizedBox(width: 6),
          Flexible(child: Text(message.attachmentName ?? (type == 'video' ? 'Video' : 'Document'),
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: message.mine ? Colors.white : navy))),
        ]),
      ),
    );
  }

  Widget _receipt(ChatMessage message) {
    if (!message.mine) return const SizedBox.shrink();
    if (message.read) {
      return const Icon(Icons.done_all, size: 15, color: Color(0xFF42A5F5));
    }
    if (message.delivered) {
      return const Icon(Icons.done_all, size: 15, color: Colors.white60);
    }
    return const Icon(Icons.check, size: 15, color: Colors.white60);
  }

  @override void dispose() {
    _presenceTimer?.cancel();
    if (channel != null) _client.removeChannel(channel!);
    controller.dispose();
    scrollController.dispose();
    _recorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) {
    if (!_connectionAllowed && !loading) return Scaffold(
      appBar: AppBar(title: Text(widget.chat.name)),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.lock_outline, size: 54, color: navy), const SizedBox(height: 12),
        Text(error ?? 'Chat केवल accepted connections के बीच उपलब्ध है।', textAlign: TextAlign.center),
        const SizedBox(height: 12), FilledButton(onPressed: () => Navigator.pop(context), child: const Text('वापस जाएँ')),
      ]))),
    );
    return Scaffold(
    appBar: AppBar(title: Row(children: [
      CircleAvatar(radius: 18, backgroundColor: widget.chat.avatarColor,
        backgroundImage: widget.chat.avatarUrl != null && widget.chat.avatarUrl!.isNotEmpty ? NetworkImage(widget.chat.avatarUrl!) : null,
        child: widget.chat.avatarUrl == null || widget.chat.avatarUrl!.isEmpty
            ? Text(widget.chat.name.isEmpty ? '?' : widget.chat.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) : null),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.chat.name, style: const TextStyle(fontSize: 16, color: navy, fontWeight: FontWeight.bold)),
        _otherOnline ? const LocalizedText('Online', style: TextStyle(fontSize: 10, color: Colors.green)) : Text(widget.chat.role, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ])),
      Container(width: 11, height: 11, decoration: BoxDecoration(color: _otherOnline ? Colors.green : Colors.grey, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5))),
    ])),
    body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.all(8),
        color: gold.withOpacity(.15),
        child: const Text('संदेश आपके खाते में सुरक्षित हैं',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: navy))),
      if (loading) const LinearProgressIndicator(minHeight: 2),
      if (error != null) Padding(padding: const EdgeInsets.all(8),
        child: Text('Messages load error: $error', style: const TextStyle(color: Colors.red, fontSize: 11))),
      Expanded(child: messages.isEmpty
        ? Center(child: Text(loading ? 'संदेश लोड हो रहे हैं...' : 'बातचीत शुरू करें।',
            style: const TextStyle(color: Colors.black54)))
        : ListView.builder(controller: scrollController, padding: const EdgeInsets.all(14),
          itemCount: messages.length, itemBuilder: (context, index) {
            final m = messages[index];
            return Align(alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
              child: GestureDetector(onLongPress: () => _showSupabaseMessageActions(m), child: Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
                decoration: BoxDecoration(color: m.mine ? navy : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: m.mine ? null : Border.all(color: Colors.black12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  _attachmentView(m),
                  if (m.text.isNotEmpty)
                    Align(alignment: Alignment.centerLeft,
                      child: Text(m.text, style: TextStyle(color: m.mine ? Colors.white : navy, fontSize: 14))),
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(m.time, style: TextStyle(color: m.mine ? Colors.white60 : Colors.black38, fontSize: 9)),
                    if (m.mine) const SizedBox(width: 4),
                    if (m.mine) _receipt(m),
                  ]),
                ]),
              )));
          })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
        child: Row(children: [
          IconButton(
            tooltip: 'Photo, video ya document attach karein',
            onPressed: sending ? null : _sendPickedAttachment,
            icon: const Icon(Icons.attach_file_rounded, color: navy)),
          Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 4,
            textInputAction: TextInputAction.send, onSubmitted: (_) => _sendMessage(),
            decoration: const InputDecoration(hintText: 'सन्देश लिखें...',
              contentPadding: EdgeInsets.symmetric(horizontal: 13, vertical: 12)))),
          const SizedBox(width: 3),
          IconButton(
            tooltip: recording ? 'Recording band karke bhejein' : 'Voice message record karein',
            onPressed: sending ? null : (recording ? _stopAndSendVoice : _startVoiceRecording),
            icon: Icon(recording ? Icons.stop_circle : Icons.mic,
              color: recording ? Colors.red : navy, size: 27)),
          CircleAvatar(radius: 22, backgroundColor: navy,
            child: IconButton(onPressed: sending ? null : _sendMessage,
              icon: sending
                ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: gold))
                : const Icon(Icons.send_rounded, color: gold, size: 19))),
        ]))),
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
        editingMessage!.delivered = false;
        editingMessage!.read = false;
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
            ListTile(leading: const Icon(Icons.edit_outlined, color: navy), title: LocalizedText('Edit message'), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { editingMessage = message; replyingTo = null; controller.text = message.text; });
            }),
          if (!message.deletedForEveryone)
            ListTile(leading: const Icon(Icons.reply, color: navy), title: LocalizedText('Reply'), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { replyingTo = message; editingMessage = null; });
            }),
          ListTile(leading: const Icon(Icons.delete_outline, color: Colors.deepOrange), title: LocalizedText('Delete for me'), onTap: () {
            Navigator.pop(sheetContext);
            setState(() {
              messages.remove(message);
              if (messages.isEmpty) { widget.chat.lastMessage = ''; }
              else { widget.chat.lastMessage = messages.last.text; }
            });
          }),
          if (message.mine && !message.deletedForEveryone)
            ListTile(leading: const Icon(Icons.delete_forever_outlined, color: Colors.red), title: LocalizedText('Delete for everyone'), onTap: () {
              Navigator.pop(sheetContext);
              setState(() { message.text = 'यह संदेश हटा दिया गया'; message.deletedForEveryone = true; message.replyTo = null; });
            }),
          ListTile(leading: const Icon(Icons.close), title: LocalizedText('Cancel'), onTap: () => Navigator.pop(sheetContext)),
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
        onTap: () => _openPublicProfileFromAnywhere(context, name: widget.chat.name, role: widget.chat.role, userId: widget.chat.otherUserId),
        child: Row(children: [
          Stack(clipBehavior: Clip.none, children: [
            CircleAvatar(backgroundColor: widget.chat.avatarColor,
              backgroundImage: widget.chat.avatarUrl != null && widget.chat.avatarUrl!.isNotEmpty ? NetworkImage(widget.chat.avatarUrl!) : null,
              child: widget.chat.avatarUrl == null || widget.chat.avatarUrl!.isEmpty ? Text(widget.chat.name.isEmpty ? '?' : widget.chat.name.substring(0, 1), style: const TextStyle(color: Colors.white)) : null),
            if (widget.chat.isOnline) Positioned(right: -1, bottom: -1, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: const Color(0xFF22C55E), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
          ]),
          SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.chat.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
            Row(children: [
              if (widget.chat.isOnline) Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle)),
              if (widget.chat.isOnline) SizedBox(width: 4),
              Flexible(child: Text(widget.chat.role, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.black54))),
            ]),
          ])),
        ]),
      ),
    ),
    body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), color: gold.withOpacity(.15), child: LocalizedText('इस बातचीत के लिए live Supabase conversation उपलब्ध नहीं है।', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: navy))),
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
                    Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 6), padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: m.mine ? Colors.white.withOpacity(.12) : gold.withOpacity(.18), borderRadius: BorderRadius.circular(7)), child: LocalizedText('↪ ${m.replyTo}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: m.mine ? Colors.white70 : navy, fontSize: 11))),
                  Align(alignment: Alignment.centerLeft, child: Text(m.text, style: TextStyle(color: m.mine ? (m.deletedForEveryone ? Colors.white60 : Colors.white) : (m.deletedForEveryone ? Colors.black38 : navy), fontSize: 14, fontStyle: m.deletedForEveryone ? FontStyle.italic : FontStyle.normal))),
                  SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (m.mine && !m.deletedForEveryone) Padding(padding: const EdgeInsets.only(right: 4), child: LocalizedText('Long press for options', style: const TextStyle(color: Colors.white38, fontSize: 8))),
                    Text(m.time, style: TextStyle(color: m.mine ? Colors.white60 : Colors.black38, fontSize: 9)),
                    if (m.mine && !m.deletedForEveryone) ...[
                      SizedBox(width: 4),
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
            tooltip: tr('Demo attachment'),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                builder: (sheetContext) => SafeArea(child: Wrap(children: [
                  ListTile(leading: const Icon(Icons.image, color: blue), title: LocalizedText('Photo भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('🖼️ Photo attachment (Demo)', TimeOfDay.now().format(context), true))); }),
                  ListTile(leading: const Icon(Icons.videocam, color: blue), title: LocalizedText('Video भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('🎬 Video attachment (Demo)', TimeOfDay.now().format(context), true))); }),
                  ListTile(leading: const Icon(Icons.insert_drive_file, color: blue), title: LocalizedText('Document भेजें (Demo)'), onTap: () { Navigator.pop(sheetContext); setState(() => messages.add(ChatMessage('📎 Document attachment (Demo)', TimeOfDay.now().format(context), true))); }),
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
              hintText: tr('सन्देश लिखें...'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              suffixIcon: IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined),
                onPressed: _showEmojiPicker,
              ),
            ),
          )),
          SizedBox(width: 7),
          CircleAvatar(radius: 23, backgroundColor: navy, child: IconButton(onPressed: sendMessage, icon: const Icon(Icons.send_rounded, color: gold, size: 20))),
        ]),
      )),
    ]),
  );
}
class NetworkPerson {
  final String name, role, institution, expertise, location;
  final String about;
  /// Demo-only category. Empty means no verified badge.
  final String badgeType;
  /// Set only for profiles loaded from Supabase.
  final String? userId;
  final String? avatarUrl;
  final String? coverUrl;
  String? connectionId;
  String connectionStatus; // none, pending_outgoing, pending_incoming, accepted
  bool connected;
  bool following;
  bool followsMe;
  NetworkPerson(this.name, this.role, this.institution, this.expertise, this.location,
      {String badgeType = '', this.connected = false, this.following = false,
       this.followsMe = false, this.userId, this.avatarUrl, this.coverUrl,
       this.connectionId, this.connectionStatus = 'none', this.about = ''})
      : badgeType = badgeType;
}
/// Opens a public profile from any feature using the shared demo directory.
/// If the person is not yet in the directory, a lightweight demo profile is created.
Future<void> _openPublicProfileFromAnywhere(
  BuildContext context, {
  required String name,
  required String role,
  String institution = '',
  String expertise = '',
  String location = '',
  String? userId,
}) async {
  // A real account UID always takes precedence over name-based demo lookup.
  if (userId != null && userId.trim().isNotEmpty && SupabaseConfig.isConfigured) {
    try {
      final row = await Supabase.instance.client.from('profiles')
          .select('user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url')
          .eq('user_id', userId.trim()).maybeSingle();
      if (row == null) throw Exception('इस सदस्य की प्रोफ़ाइल उपलब्ध नहीं है।');
      final person = NetworkPerson(
        (row['full_name']?.toString().trim().isNotEmpty == true)
            ? row['full_name'].toString().trim() : name,
        (row['headline']?.toString().trim().isNotEmpty == true)
            ? row['headline'].toString().trim()
            : (row['role']?.toString().trim().isNotEmpty == true ? row['role'].toString() : role),
        row['institution']?.toString() ?? institution,
        ((row['research_interests'] as List?) ?? const []).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • ').trim().isNotEmpty
            ? ((row['research_interests'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • '))
            : (row['expertise'] ?? '').toString(),
        (row['location'] ?? '').toString(),
        userId: row['user_id']?.toString(),
        about: (row['about'] ?? '').toString(),
        badgeType: '',
        avatarUrl: row['avatar_url']?.toString(),
        coverUrl: row['cover_url']?.toString(),
      );
      if (!context.mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => PublicProfessionalProfileScreen(person: person)));
      return;
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('प्रोफ़ाइल नहीं खुल सकी: $e')));
      return;
    }
  }

  // Do not manufacture a fake profile when a signed-in backend record lacks
  // its author UID. That would create duplicate-looking demo members.
  final signedInUser = SupabaseConfig.isConfigured
      ? Supabase.instance.client.auth.currentUser
      : null;
  if (signedInUser != null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('इस सदस्य की वास्तविक Profile ID उपलब्ध नहीं है।')),
    );
    return;
  }

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('वास्तविक सदस्य की profile देखने के लिए login आवश्यक है।')),
  );
  return;
}

String badgeTypeForDesignation(String designation) {
  // A self-declared role/headline is not proof of identity or qualification.
  // Verified badges must come only from an Admin-approved backend record.
  return '';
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
      case authority: return 'Academic Leadership';
      case academic: return 'Academic Professional';
      case phd: return 'Doctoral Researcher';
      case student: return 'Student';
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
      message: VerifiedBadgeStyle.label(type),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: showLabel ? 9 : 5, vertical: showLabel ? 6 : 4),
        decoration: BoxDecoration(
          color: c.withOpacity(.16),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: c, width: 1.2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(VerifiedBadgeStyle.icon(type), size: showLabel ? 16 : 17, color: c),
          SizedBox(width: 2),
          Icon(Icons.check_circle, size: showLabel ? 13 : 12, color: c),
          if (showLabel) ...[
            SizedBox(width: 5),
            Text(VerifiedBadgeStyle.label(type), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
          ],
        ]),
      ),
    );
  }
}
class ConnectionsScreen extends StatefulWidget {
  final int initialTab;
  const ConnectionsScreen({super.key, this.initialTab = 0});
  @override State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}
class _ConnectionsScreenState extends State<ConnectionsScreen> {
  late int tab = widget.initialTab.clamp(0, 4).toInt();
  String query = '';
  bool _loading = false;
  bool _usingSupabase = false;
  final List<NetworkPerson> people = <NetworkPerson>[];

  @override
  void initState() {
    super.initState();
    final signedIn = SupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null;
    if (signedIn) {
      // Clear local demo directory before the first frame to prevent a flash.
      people.clear();
    }
    _loadSupabaseMembers();
  }

  Future<void> _loadSupabaseMembers() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final client = Supabase.instance.client;
      final current = client.auth.currentUser;
      if (current == null) return; // Guest Login stays in local Demo Mode.
      if (mounted) setState(() => _loading = true);
      final rows = await client.from('profiles')
          .select('user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url')
          .neq('user_id', current.id).order('full_name');
      final connectionRows = await client.from('connections')
          .select('id,requester_id,receiver_id,status')
          .or('requester_id.eq.${current.id},receiver_id.eq.${current.id}');
      final followRows = await client.from('follows')
          .select('follower_id,following_id')
          .or('follower_id.eq.${current.id},following_id.eq.${current.id}');
      final byUser = <String, Map<String, dynamic>>{};
      for (final raw in connectionRows) {
        final row = Map<String, dynamic>.from(raw);
        final otherId = row['requester_id'] == current.id ? row['receiver_id'] : row['requester_id'];
        byUser[otherId.toString()] = row;
      }
      final loaded = <NetworkPerson>[];
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final id = row['user_id'].toString();
        final relation = byUser[id];
        final status = relation?['status']?.toString() ?? 'none';
        final outgoing = relation != null && relation['requester_id'] == current.id;
        String connectionStatus = 'none';
        if (status == 'accepted') connectionStatus = 'accepted';
        else if (status == 'declined') connectionStatus = 'declined';
        else if (status == 'pending') connectionStatus = outgoing ? 'pending_outgoing' : 'pending_incoming';
        loaded.add(NetworkPerson(
          (row['full_name'] ?? 'Sanskrit Member').toString(),
          (row['headline'] ?? row['role'] ?? '').toString(),
          (row['institution'] ?? '').toString(),
          (row['expertise'] ?? '').toString(),
          (row['location'] ?? '').toString(),
          userId: id,
          about: (row['about'] ?? '').toString(),
          badgeType: '',
          avatarUrl: row['avatar_url']?.toString(),
          coverUrl: row['cover_url']?.toString(),
          connectionId: relation?['id']?.toString(),
          connectionStatus: connectionStatus,
          connected: connectionStatus == 'accepted',
          following: followRows.any((f) => f['follower_id'] == current.id && f['following_id'] == id),
          followsMe: followRows.any((f) => f['follower_id'] == id && f['following_id'] == current.id),
        ));
      }
      if (!mounted) return;
      setState(() {
        people
          ..clear()
          ..addAll(loaded);
        _usingSupabase = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Members load nahi ho sake: $e')),
      );
    }
  }

  List<NetworkPerson> get filtered {
    final q = query.trim().toLowerCase();
    return people.where((p) {
      final matches = q.isEmpty || '${p.name} ${p.role} ${p.institution} ${p.expertise} ${p.location}'.toLowerCase().contains(q);
      if (!matches) return false;
      if (tab == 1) return p.connectionStatus == 'accepted' || (!_usingSupabase && p.connected);
      if (tab == 2) return p.followsMe;
      if (tab == 3) return p.following;
      if (tab == 4) return p.connectionStatus == 'none' || p.connectionStatus == 'declined' || (!_usingSupabase && !p.connected);
      return true;
    }).toList();
  }

  Future<void> _followAction(NetworkPerson p) async {
    if (p.userId == null) {
      _showConnectionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    if (!_usingSupabase && SupabaseConfig.isConfigured) {
      _showConnectionMessage('Members data अभी load नहीं हुआ। कृपया refresh करके दोबारा प्रयास करें।');
      return;
    }
    if (!_usingSupabase) {
      setState(() => p.following = !p.following);
      return;
    }
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      if (p.following) {
        await client.from('follows').delete()
            .eq('follower_id', user.id).eq('following_id', p.userId!);
      } else {
        await client.from('follows').insert({'follower_id': user.id, 'following_id': p.userId});
      }
      if (mounted) setState(() => p.following = !p.following);
    } catch (e) {
      _showConnectionMessage('Follow status update nahi hua: $e');
    }
  }

  Future<void> _connectionAction(NetworkPerson p) async {
    if (p.userId == null) {
      _showConnectionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    if (!_usingSupabase && SupabaseConfig.isConfigured) {
      _showConnectionMessage('Members data अभी load नहीं हुआ। कृपया refresh करके दोबारा प्रयास करें।');
      return;
    }
    if (!_usingSupabase) {
      _showConnectionMessage('वास्तविक connection के लिए login और Supabase connection आवश्यक है।');
      return;
    }

    final client = Supabase.instance.client;
    final current = client.auth.currentUser;
    if (current == null || current.id == p.userId) return;

    try {
      // Re-read the relationship from Supabase. The profile card can be stale,
      // so never rely only on p.connectionStatus before inserting.
      final outgoing = await client.from('connections')
          .select('id,status')
          .eq('requester_id', current.id)
          .eq('receiver_id', p.userId!)
          .maybeSingle();

      final incoming = await client.from('connections')
          .select('id,status')
          .eq('requester_id', p.userId!)
          .eq('receiver_id', current.id)
          .maybeSingle();

      if (outgoing != null) {
        final status = (outgoing['status'] ?? '').toString();
        final id = outgoing['id'].toString();

        if (status == 'accepted') {
          if (!mounted) return;
          setState(() { p.connectionId = id; p.connectionStatus = 'accepted'; p.connected = true; });
          _showConnectionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          final cancelled = await client.from('connections').delete()
              .eq('id', id).eq('requester_id', current.id).eq('status', 'pending')
              .select('id').maybeSingle();
          if (cancelled == null) throw Exception('Request cancel नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।');
          if (!mounted) return;
          setState(() { p.connectionId = null; p.connectionStatus = 'none'; p.connected = false; });
          _showConnectionMessage('Connection request cancel कर दी गई। अब आप दोबारा request भेज सकते हैं।');
          return;
        }
        // Reuse the existing unique row when a previous request was declined.
        if (status == 'declined') {
          await client.from('connections')
              .update({'status': 'pending', 'updated_at': DateTime.now().toUtc().toIso8601String()})
              .eq('id', id)
              .eq('requester_id', current.id);
          if (!mounted) return;
          setState(() { p.connectionId = id; p.connectionStatus = 'pending_outgoing'; p.connected = false; });
          _showConnectionMessage('Connection request दोबारा भेज दी गई।');
          return;
        }
      }

      if (incoming != null) {
        final status = (incoming['status'] ?? '').toString();
        final id = incoming['id'].toString();
        if (status == 'accepted') {
          if (!mounted) return;
          setState(() { p.connectionId = id; p.connectionStatus = 'accepted'; p.connected = true; });
          _showConnectionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          // Accept the existing incoming request instead of inserting a
          // second row for the same pair.
          final accepted = await client.from('connections')
              .update({'status': 'accepted', 'updated_at': DateTime.now().toUtc().toIso8601String()})
              .eq('id', id).eq('receiver_id', current.id).eq('status', 'pending')
              .select('id,status').maybeSingle();
          if (accepted == null || accepted['status'] != 'accepted') {
            throw Exception('Request accept नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।');
          }
          if (!mounted) return;
          setState(() { p.connectionId = id; p.connectionStatus = 'accepted'; p.connected = true; });
          _showConnectionMessage('Connection request accept हो गई।');
          return;
        }
      }

      final result = await client.from('connections').insert({
        'requester_id': current.id,
        'receiver_id': p.userId,
        'status': 'pending',
      }).select('id').single();

      if (!mounted) return;
      setState(() {
        p.connectionId = result['id'].toString();
        p.connectionStatus = 'pending_outgoing';
        p.connected = false;
      });
      _showConnectionMessage('Connection request bhej di gayi.');
    } catch (e) {
      _showConnectionMessage('Connection update nahi hua: $e');
    }
  }

  Future<void> _declineRequest(NetworkPerson p) async {
    if (p.connectionId == null) return;
    final current = Supabase.instance.client.auth.currentUser;
    if (current == null) return;
    try {
      await Supabase.instance.client.from('connections')
        .update({'status': 'declined', 'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', p.connectionId!).eq('receiver_id', current.id);
      if (!mounted) return;
      setState(() { p.connectionStatus = 'none'; p.connectionId = null; });
      _showConnectionMessage('Request decline kar di gayi.');
    } catch (e) { _showConnectionMessage('Request decline nahi hui: $e'); }
  }

  Future<void> _disconnectConnection(NetworkPerson p) async {
    final current = Supabase.instance.client.auth.currentUser;
    if (current == null || p.userId == null || p.connectionStatus != 'accepted') return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Disconnect?'),
      content: Text('${p.name} को Connections से हटाना चाहते हैं?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Disconnect')),
      ],
    ));
    if (confirmed != true) return;
    try {
      await Supabase.instance.client.from('connections').delete()
          .or('and(requester_id.eq.${current.id},receiver_id.eq.${p.userId}),and(requester_id.eq.${p.userId},receiver_id.eq.${current.id})')
          .eq('status', 'accepted');
      if (!mounted) return;
      setState(() {
        p.connectionId = null;
        p.connectionStatus = 'none';
        p.connected = false;
      });
      _showConnectionMessage('Connection हटा दिया गया।');
    } catch (e) {
      _showConnectionMessage('Disconnect नहीं हो सका: $e');
    }
  }

  void _showConnectionMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override Widget build(BuildContext context) {
    final counts = [people.length, people.where((p) => p.connectionStatus == 'accepted' || (!_usingSupabase && p.connected)).length,
      people.where((p) => p.followsMe).length,
      people.where((p) => p.following).length,
      people.where((p) => p.connectionStatus == 'none' || (!_usingSupabase && !p.connected)).length];
    final labels = ['सभी', 'सम्बन्ध', 'Followers', 'Following', 'सुझाव'];
    return Scaffold(
      appBar: AppBar(leading: IconButton(tooltip: tr('Menu'), onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)), title: LocalizedText('सम्बन्धाः एवं नेटवर्क', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => setState(() { tab = 4; query = ''; }), icon: const Icon(Icons.person_add_alt_1_outlined))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(15, 8, 15, 12), child: TextField(onChanged: (v) => setState(() => query = v), decoration: InputDecoration(hintText: tr('नाम, संस्था या विशेषज्ञता खोजें...'), prefixIcon: Icon(Icons.search), suffixIcon: Icon(Icons.tune)))),
        SizedBox(height: 92, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: List.generate(5, (i) => GestureDetector(
          onTap: () => setState(() => tab = i),
          child: Container(width: 112, margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: tab == i ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: tab == i ? gold : Colors.black12)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [LocalizedText('${counts[i]}', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: tab == i ? gold : navy)), LocalizedText(labels[i], style: TextStyle(fontSize: 12, color: tab == i ? Colors.white : navy, fontWeight: FontWeight.w600))]))
        )))),
        Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 8), child: Row(children: [Expanded(child: LocalizedText(['संस्कृत समुदाय', 'आपके सम्बन्ध', 'आपके अनुयायी', 'जिन्हें आप Follow करते हैं', 'आपके लिए सुझाव'][tab], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy))), LocalizedText('${filtered.length} परिणाम', style: const TextStyle(color: Colors.black54, fontSize: 12))])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : filtered.isEmpty ? Center(child: LocalizedText(_usingSupabase ? 'अभी कोई सदस्य या सम्बन्ध नहीं मिला।' : 'कोई परिणाम नहीं मिला। खोज बदलकर देखें।')) : ListView.builder(padding: const EdgeInsets.fromLTRB(13, 0, 13, 16), itemCount: filtered.length, itemBuilder: (context, i) => _personCard(filtered[i]))),
      ]),
    );
  }

  void _openMemberProfile(NetworkPerson p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: p)));
  }

  Widget _personCard(NetworkPerson p) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(onTap: () => _openMemberProfile(p), child: CircleAvatar(radius: 25, backgroundColor: navy,
        backgroundImage: p.avatarUrl != null && p.avatarUrl!.isNotEmpty ? NetworkImage(p.avatarUrl!) : null,
        child: p.avatarUrl == null || p.avatarUrl!.isEmpty ? Text(p.name.isEmpty ? '?' : p.name.substring(0, 1), style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 20)) : null)),
      SizedBox(width: 11),
      Expanded(child: InkWell(onTap: () => _openMemberProfile(p), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Flexible(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 15))), if (p.badgeType.isNotEmpty) ...[SizedBox(width: 5), VerifiedBadge(type: p.badgeType)]]), if (_isRealPublicProfileValue(p.role)) Text(p.role.trim(), style: const TextStyle(color: Colors.black87, fontSize: 13)), SizedBox(height: 3), if (_isRealPublicProfileValue(p.institution)) Text(p.institution.trim(), style: const TextStyle(color: Colors.black54, fontSize: 12)), if (_isRealPublicProfileValue(p.location)) Text(p.location.trim(), style: const TextStyle(color: Colors.black45, fontSize: 11))]))),
      if (_usingSupabase && p.userId != null)
        PopupMenuButton<String>(
          onSelected: (value) { if (value == 'disconnect') _disconnectConnection(p); },
          itemBuilder: (_) => [
            if (p.connectionStatus == 'accepted') const PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
          ],
          icon: const Icon(Icons.more_horiz, color: Colors.black45),
        )
      else const Icon(Icons.more_horiz, color: Colors.black45)
    ]),
    if (_isRealPublicProfileValue(p.expertise)) SizedBox(height: 9), if (_isRealPublicProfileValue(p.expertise)) Row(children: [const Icon(Icons.auto_awesome_outlined, size: 15, color: blue), SizedBox(width: 6), Expanded(child: Text(p.expertise.trim(), style: const TextStyle(fontSize: 12, color: blue))) ]),
    Divider(height: 20),
    if (p.connectionStatus == 'pending_incoming' && _usingSupabase)
      Row(children: [Expanded(child: OutlinedButton(onPressed: () => _declineRequest(p), child: const LocalizedText('Decline'))), SizedBox(width: 9), Expanded(child: FilledButton(onPressed: () => _connectionAction(p), style: FilledButton.styleFrom(backgroundColor: navy), child: const LocalizedText('Accept')))])
    else
      Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => _followAction(p), icon: Icon(p.following ? Icons.check : Icons.add, size: 17), label: LocalizedText(p.following ? 'Following' : 'Follow'), style: OutlinedButton.styleFrom(foregroundColor: navy))), SizedBox(width: 9), Expanded(child: FilledButton.icon(onPressed: p.connectionStatus == 'accepted' ? null : () => _connectionAction(p), icon: Icon(p.connectionStatus == 'accepted' ? Icons.check : Icons.person_add_alt_1, size: 17), label: LocalizedText(p.connectionStatus == 'accepted' ? 'Connected' : p.connectionStatus == 'pending_outgoing' ? 'Request Sent · Cancel' : 'Connect'), style: FilledButton.styleFrom(backgroundColor: navy)))])
  ])));
}
class ProfessionalSearchScreen extends StatefulWidget {
  const ProfessionalSearchScreen({super.key});
  @override State<ProfessionalSearchScreen> createState() => _ProfessionalSearchScreenState();
}

class _ProfessionalSearchScreenState extends State<ProfessionalSearchScreen> {
  final TextEditingController searchController = TextEditingController();
  final List<NetworkPerson> _members = [];
  bool _loading = true;
  String _error = '';
  String category = 'सभी';

  @override void initState() { super.initState(); _loadMembers(); }

  Future<void> _loadMembers() async {
    if (mounted) setState(() { _loading = true; _error = ''; });
    try {
      if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
        throw Exception('वास्तविक सदस्य खोजने के लिए पहले Login करें।');
      }
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final rows = await Supabase.instance.client.from('profiles')
        .select('user_id,full_name,role,headline,institution,about,expertise,location,avatar_url,cover_url')
        .neq('user_id', uid).order('full_name').limit(500);
      final loaded = <NetworkPerson>[];
      for (final row in List<Map<String,dynamic>>.from(rows)) {
        final name = (row['full_name'] ?? '').toString().trim();
        final id = (row['user_id'] ?? '').toString();
        if (id.isEmpty || name.isEmpty) continue;
        final role = (row['headline'] ?? row['role'] ?? '').toString();
        loaded.add(NetworkPerson(name, role, (row['institution'] ?? '').toString(),
          (row['expertise'] ?? '').toString(), (row['location'] ?? '').toString(),
          userId: id, about: (row['about'] ?? '').toString(), avatarUrl: row['avatar_url']?.toString(), coverUrl: row['cover_url']?.toString(),
          badgeType: ''));
      }
      if (mounted) setState(() { _members..clear()..addAll(loaded); _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; _members.clear(); });
    }
  }

  List<NetworkPerson> get results {
    final q = searchController.text.trim().toLowerCase();
    return _members.where((p) {
      final text = '${p.name} ${p.role} ${p.institution}'.toLowerCase();
      final match = q.isEmpty || text.contains(q);
      final role = category == 'सभी' ||
        (category == 'विद्यार्थी' && p.role.toLowerCase().contains('student')) ||
        (category == 'शिक्षक' && (p.role.contains('प्राध्यापक') || p.role.contains('शिक्षक') || p.role.toLowerCase().contains('teacher'))) ||
        (category == 'शोधकर्ता' && (p.role.contains('शोध') || p.role.toLowerCase().contains('research'))) ||
        (category == 'आचार्य' && p.role.contains('आचार्य')) ||
        (category == 'लेखक' && (p.role.contains('लेखक') || p.role.toLowerCase().contains('author')));
      return match && role;
    }).toList();
  }

  void _openMember(NetworkPerson p) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: p)));

  @override void dispose() { searchController.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    final found = results;
    return Scaffold(
      appBar: AppBar(title: const LocalizedText('व्यावसायिक अन्वेषणम्', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(tooltip: tr('Refresh'), onPressed: _loadMembers, icon: const Icon(Icons.refresh))]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(15, 10, 15, 8), child: TextField(
          controller: searchController, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: tr('नाम, पद या संस्था खोजें...'), prefixIcon: const Icon(Icons.search),
            suffixIcon: searchController.text.isEmpty ? null : IconButton(onPressed: () { searchController.clear(); setState(() {}); }, icon: const Icon(Icons.close))),
        )),
        SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
          children: ['सभी','विद्यार्थी','शिक्षक','शोधकर्ता','आचार्य','लेखक'].map((v) => Padding(padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(label: Text(v), selected: category == v, selectedColor: navy,
              labelStyle: TextStyle(color: category == v ? gold : navy), onSelected: (_) => setState(() => category = v)))).toList())),
        Padding(padding: const EdgeInsets.all(12), child: Row(children: [const Expanded(child: Text('वास्तविक सदस्य', style: TextStyle(fontWeight: FontWeight.bold, color: navy))), Text('${found.length} परिणाम')])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error.isNotEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error, textAlign: TextAlign.center), const SizedBox(height: 12), FilledButton(onPressed: _loadMembers, child: const Text('फिर प्रयास करें'))])))
          : found.isEmpty ? const Center(child: Text('कोई वास्तविक सदस्य नहीं मिला।'))
          : ListView.builder(padding: const EdgeInsets.fromLTRB(13, 0, 13, 18), itemCount: found.length, itemBuilder: (_, i) {
            final p = found[i];
            return Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 9), child: ListTile(
              onTap: () => _openMember(p), leading: CircleAvatar(backgroundColor: navy,
                backgroundImage: p.avatarUrl?.isNotEmpty == true ? NetworkImage(p.avatarUrl!) : null,
                child: p.avatarUrl?.isNotEmpty == true ? null : Text(p.name.substring(0,1), style: const TextStyle(color: gold))),
              title: Text(p.name, style: const TextStyle(color: navy, fontWeight: FontWeight.bold)),
              subtitle: Text([p.role,p.institution].where((v)=>v.trim().isNotEmpty).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right, color: navy),
            ));
          })),
      ]),
    );
  }
}

String postTimeLabel(DateTime? value) {
  if (value == null) return '';
  final local = value.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);
  final hindi = appLanguage.value == 'हिन्दी' || appLanguage.value == 'संस्कृतम्';
  if (difference.isNegative || difference.inSeconds < 60) {
    return hindi ? 'अभी-अभी' : 'Just now';
  }
  if (difference.inMinutes < 60) {
    final n = difference.inMinutes;
    return hindi ? '$n मिनट पहले' : '$n min ago';
  }
  if (difference.inHours < 24 && now.day == local.day) {
    final n = difference.inHours;
    return hindi ? '$n घंटे पहले' : '$n hr ago';
  }
  final yesterday = DateTime(now.year, now.month, now.day)
      .difference(DateTime(local.year, local.month, local.day)).inDays == 1;
  if (yesterday) return hindi ? 'कल' : 'Yesterday';
  const monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const monthsHi = ['जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून',
    'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर'];
  final month = hindi ? monthsHi[local.month - 1] : monthsEn[local.month - 1];
  return '${local.day} $month ${local.year}';
}

class DemoPostData {
  final String name, role, tags, mediaType, mediaLabel;
  final String? id;
  final String? authorId;
  final String? mediaUrl;
  final String? avatarUrl;
  final DateTime? createdAt;
  final bool isBackend;
  String text;
  int likes;
  final List<String> comments;
  final List<String?> commentIds;
  final List<String?> commentAuthorIds;
  bool liked;
  bool saved;
  DemoPostData({
    required this.name, required this.role, required this.text, required this.tags,
    this.mediaType = '', this.mediaLabel = '', this.likes = 0, this.liked = false, this.saved = false,
    this.id, this.authorId, this.mediaUrl, this.avatarUrl, this.createdAt, this.isBackend = false,
    List<String>? comments,
    List<String?>? commentIds,
    List<String?>? commentAuthorIds,
  }) : comments = comments ?? [],
       commentIds = commentIds ?? [],
       commentAuthorIds = commentAuthorIds ?? [];
}
class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});
  @override State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}
class _HomeFeedScreenState extends State<HomeFeedScreen> {

  final Map<String, String> _translatedPostText = <String, String>{};
  final Set<String> _translatingPostIds = <String>{};
  final Map<String, String> _translationTargets = <String, String>{};

  static const Map<String, String> _translationLanguages = {
    'English': 'en-IN', 'हिन्दी': 'hi-IN', 'संस्कृतम्': 'sa-IN',
    'বাংলা': 'bn-IN', 'ગુજરાતી': 'gu-IN', 'मराठी': 'mr-IN',
    'தமிழ்': 'ta-IN', 'తెలుగు': 'te-IN', 'ಕನ್ನಡ': 'kn-IN',
    'മലയാളം': 'ml-IN', 'ਪੰਜਾਬੀ': 'pa-IN', 'ଓଡ଼ିଆ': 'od-IN',
    'অসমীয়া': 'as-IN', 'اردو': 'ur-IN', 'नेपाली': 'ne-IN',
    'मैथिली': 'mai-IN', 'कोंकणी': 'kok-IN', 'डोगरी': 'doi-IN',
    'কাশ্মীরি': 'ks-IN', 'سنڌي': 'sd-IN', 'संथाली': 'sat-IN',
    'बड़ो': 'brx-IN', 'মণিপুরী': 'mni-IN',
  };

  String _postTranslationKey(DemoPostData post) =>
      post.id ?? 'local-${post.name}-${post.text.hashCode}';

  String _defaultTargetLanguageCode() =>
      appLanguage.value.toLowerCase().contains('english') ? 'en-IN' : 'hi-IN';

  Future<void> _choosePostTranslation(DemoPostData post) async {
    final key = _postTranslationKey(post);
    String sourceCode = RegExp(r'[A-Za-z]').hasMatch(post.text) ? 'en-IN' : 'hi-IN';
    String targetCode = _defaultTargetLanguageCode();
    if (sourceCode == targetCode) targetCode = targetCode == 'en-IN' ? 'hi-IN' : 'en-IN';

    final sourceChoice = ValueNotifier<String>(sourceCode);
    final targetChoice = ValueNotifier<String>(targetCode);
    final selected = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Translate post / पोस्ट का अनुवाद'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Align(alignment: Alignment.centerLeft, child: Text('From / किस भाषा से')),
          const SizedBox(height: 5),
          ValueListenableBuilder<String>(
            valueListenable: sourceChoice,
            builder: (_, value, __) => DropdownButtonFormField<String>(
              value: value, isExpanded: true,
              items: _translationLanguages.entries.map((e) =>
                DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
              onChanged: (v) { if (v != null) sourceChoice.value = v; },
            ),
          ),
          const SizedBox(height: 12),
          const Align(alignment: Alignment.centerLeft, child: Text('To / किस भाषा में')),
          const SizedBox(height: 5),
          ValueListenableBuilder<String>(
            valueListenable: targetChoice,
            builder: (_, value, __) => DropdownButtonFormField<String>(
              value: value, isExpanded: true,
              items: _translationLanguages.entries.map((e) =>
                DropdownMenuItem(value: e.value, child: Text(e.key))).toList(),
              onChanged: (v) { if (v != null) targetChoice.value = v; },
            ),
          ),
          const SizedBox(height: 10),
          const Text('Up to 2,000 characters per request.',
            style: TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Translate')),
        ],
      ),
    );

    if (selected != true || !mounted) return;
    final source = sourceChoice.value;
    final target = targetChoice.value;
    if (source == target) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose two different languages.')));
      return;
    }
    final input = post.text.trim();
    if (input.isEmpty) return;
    if (input.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post is over 2,000 characters. Please use shorter text.')));
      return;
    }
    final client = Supabase.instance.client;
    if (!SupabaseConfig.isConfigured || client.auth.currentSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to translate posts. / अनुवाद के लिए लॉगिन करें।')));
      return;
    }

    setState(() => _translatingPostIds.add(key));
    try {
      final response = await client.functions.invoke('translate-post', body: {
        'input': input,
        'source_language_code': source,
        'target_language_code': target,
      });
      final data = response.data;
      final translated = data is Map ? data['translated_text']?.toString() : null;
      if (response.status < 200 || response.status >= 300 || translated == null || translated.isEmpty) {
        throw Exception('Translation service returned an invalid response.');
      }
      if (!mounted) return;
      String targetLabel = 'Translation';
      for (final entry in _translationLanguages.entries) {
        if (entry.value == target) { targetLabel = entry.key; break; }
      }
      setState(() {
        _translatedPostText[key] = translated;
        _translationTargets[key] = targetLabel;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Translation failed: ${e.toString().replaceFirst('Exception: ', '')}')));
      debugPrint('Sarvam translation error: $e');
    } finally {
      if (mounted) setState(() => _translatingPostIds.remove(key));
    }
  }

  void _hidePostTranslation(DemoPostData post) {
    final key = _postTranslationKey(post);
    setState(() {
      _translatedPostText.remove(key);
      _translationTargets.remove(key);
    });
  }

  String feedFilter = 'सभी';
  bool _feedLoading = false;
  String? _feedError;
  String? _composerAvatarUrl;
  bool _composerAvatarLoading = false;
  SupabaseClient? get _feedClient =>
      SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  User? get _feedUser => _feedClient?.auth.currentUser;
  bool get _backendFeedEnabled => _feedUser != null;

  @override
  void initState() {
    super.initState();
    if (_backendFeedEnabled) {
      // Prevent the six local sample posts from flashing before live feed loads.
      posts.clear();
    }
    _loadComposerProfilePhoto();
    if (_backendFeedEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadBackendFeed());
    }
  }

  Future<void> _loadComposerProfilePhoto() async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null) return;
    if (mounted) setState(() => _composerAvatarLoading = true);
    try {
      final row = await client.from('profiles')
          .select('avatar_url')
          .eq('user_id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _composerAvatarUrl = row?['avatar_url']?.toString();
        _composerAvatarLoading = false;
      });
    } catch (e) {
      debugPrint('Composer profile photo load error: $e');
      if (mounted) setState(() => _composerAvatarLoading = false);
    }
  }

  Future<void> _loadBackendFeed() async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null) return;
    if (mounted) setState(() { _feedLoading = true; _feedError = null; });
    try {
      final rawPosts = await client.from('posts').select(
        'id,author_id,body,post_type,media_urls,created_at'
      ).eq('moderation_status', 'published')
       .neq('visibility', 'private')
       .order('created_at', ascending: false)
       .limit(100);

      final postRows = List<Map<String, dynamic>>.from(rawPosts);
      if (postRows.isEmpty) {
        if (mounted) setState(() { posts.clear(); _feedLoading = false; });
        return;
      }

      final postIds = postRows.map((e) => e['id'].toString()).toList();
      final authorIds = postRows.map((e) => e['author_id'].toString()).toSet().toList();
      final rawProfiles = await client.from('profiles').select(
        'user_id,full_name,role,headline,institution,avatar_url'
      ).inFilter('user_id', authorIds);
      final profiles = <String, Map<String, dynamic>>{
        for (final row in List<Map<String, dynamic>>.from(rawProfiles))
          row['user_id'].toString(): row,
      };

      final rawComments = await client.from('post_comments').select(
        'id,post_id,author_id,body'
      ).inFilter('post_id', postIds).order('created_at');
      final commentRows = List<Map<String, dynamic>>.from(rawComments);
      final commentAuthorIds = commentRows.map((e) => e['author_id'].toString()).toSet().toList();
      final commentProfiles = commentAuthorIds.isEmpty ? <String, Map<String, dynamic>>{} :
        <String, Map<String, dynamic>>{
          for (final row in List<Map<String, dynamic>>.from(await client.from('profiles')
            .select('user_id,full_name').inFilter('user_id', commentAuthorIds)))
            row['user_id'].toString(): row,
        };

      final rawLikes = await client.from('post_likes').select('post_id,user_id')
        .inFilter('post_id', postIds);
      final likeRows = List<Map<String, dynamic>>.from(rawLikes);
      final rawSaved = await client.from('saved_posts').select('post_id')
        .eq('user_id', user.id).inFilter('post_id', postIds);
      final savedIds = List<Map<String, dynamic>>.from(rawSaved)
        .map((e) => e['post_id'].toString()).toSet();

      final loaded = <DemoPostData>[];
      for (final row in postRows) {
        final id = row['id'].toString();
        final authorId = row['author_id'].toString();
        final profile = profiles[authorId] ?? {};
        final ownComments = commentRows.where((e) => e['post_id'].toString() == id);
        final ownCommentRows = ownComments.toList();
        final comments = ownCommentRows.map((e) {
          final cp = commentProfiles[e['author_id'].toString()] ?? {};
          final name = (cp['full_name'] ?? 'Member').toString();
          return '$name: ${(e['body'] ?? '').toString()}';
        }).toList();
        final commentIds = ownCommentRows.map<String?>((e) => e['id']?.toString()).toList();
        final commentAuthorIds = ownCommentRows.map<String?>((e) => e['author_id']?.toString()).toList();
        final ownLikes = likeRows.where((e) => e['post_id'].toString() == id);
        final liked = ownLikes.any((e) => e['user_id'].toString() == user.id);
        final mediaUrls = List<String>.from(row['media_urls'] ?? const []);
        final postType = (row['post_type'] ?? 'text').toString();
        loaded.add(DemoPostData(
          id: id, authorId: authorId, mediaUrl: mediaUrls.isNotEmpty ? mediaUrls.first : null,
          createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal(),
          isBackend: true,
          name: (profile['full_name'] ?? 'Sanskrit Member').toString(),
          role: (profile['headline'] ?? profile['institution'] ?? profile['role'] ?? 'Community Member').toString(),
          avatarUrl: profile['avatar_url']?.toString(),
          text: (row['body'] ?? '').toString(),
          tags: '#Sanskrit #Community',
          mediaType: mediaUrls.isNotEmpty ? postType : '',
          mediaLabel: mediaUrls.isNotEmpty ? Uri.decodeComponent(mediaUrls.first.split('/').last.split('?').first) : '',
          likes: ownLikes.length, liked: liked, saved: savedIds.contains(id),
          comments: comments, commentIds: commentIds, commentAuthorIds: commentAuthorIds,
        ));
      }
      if (mounted) setState(() {
        posts
          ..clear()
          ..addAll(loaded);
        _feedLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _feedError = 'Feed load nahi ho saka: $e';
        _feedLoading = false;
      });
    }
  }

  Future<void> _toggleBackendLike(DemoPostData post) async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null || post.id == null) return;
    try {
      if (post.liked) {
        await client.from('post_likes').delete()
          .eq('post_id', post.id!).eq('user_id', user.id);
        if (mounted) setState(() { post.liked = false; post.likes = post.likes > 0 ? post.likes - 1 : 0; });
      } else {
        await client.from('post_likes').insert({'post_id': post.id, 'user_id': user.id});
        if (mounted) setState(() { post.liked = true; post.likes += 1; });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Like update nahi hua: $e')));
    }
  }

  Future<void> _toggleBackendSave(DemoPostData post) async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null || post.id == null) return;
    try {
      if (post.saved) {
        await client.from('saved_posts').delete()
          .eq('post_id', post.id!).eq('user_id', user.id);
      } else {
        await client.from('saved_posts').insert({'post_id': post.id, 'user_id': user.id});
      }
      if (mounted) setState(() => post.saved = !post.saved);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save update nahi hua: $e')));
    }
  }
  final Set<DemoPostData> _expandedPosts = <DemoPostData>{};
  final List<DemoPostData> posts = <DemoPostData>[];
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
  Future<void> _refreshFeed() async {
    if (_backendFeedEnabled) {
      await _loadBackendFeed();
    } else {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) setState(() {});
    }
  }
  void _openSearch() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfessionalSearchScreen()));
  void _showNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }
  void _showCreatePost(String type) {
    final textController = TextEditingController();
    String media = type == 'Photo' ? 'photo' : type == 'Video' ? 'video' : type == 'Event' ? 'event' : '';
    String mediaLabel = media == 'photo' ? 'Photo' : media == 'video' ? 'Video' : media == 'event' ? 'Event' : '';
    Uint8List? selectedBytes;
    String? selectedFileName;
    String? selectedMimeType;
    bool uploading = false;

    Future<void> chooseAttachment(StateSetter modalSetState, String kind) async {
      try {
        if (kind == 'photo') {
          final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2200);
          if (picked == null) return;
          final bytes = await picked.readAsBytes();
          modalSetState(() {
            media = 'photo'; selectedBytes = bytes; selectedFileName = picked.name;
            selectedMimeType = _mimeForName(picked.name, fallback: 'image/jpeg'); mediaLabel = picked.name;
          });
        } else if (kind == 'video') {
          final picked = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 5));
          if (picked == null) return;
          final bytes = await picked.readAsBytes();
          if (bytes.length > 20 * 1024 * 1024) throw Exception('Video 20 MB se chhota hona chahiye.');
          modalSetState(() {
            media = 'video'; selectedBytes = bytes; selectedFileName = picked.name;
            selectedMimeType = _mimeForName(picked.name, fallback: 'video/mp4'); mediaLabel = picked.name;
          });
        } else if (kind == 'document') {
          final result = await FilePicker.platform.pickFiles(
            type: FileType.custom, allowedExtensions: ['pdf', 'doc', 'docx'], withData: true,
          );
          if (result == null || result.files.isEmpty) return;
          final file = result.files.single;
          final bytes = file.bytes;
          if (bytes == null) throw Exception('File read nahi ho payi. Dobara select karein.');
          if (bytes.length > 20 * 1024 * 1024) throw Exception('Document 20 MB se chhota hona chahiye.');
          modalSetState(() {
            media = 'document'; selectedBytes = bytes; selectedFileName = file.name;
            selectedMimeType = _mimeForName(file.name, fallback: 'application/pdf'); mediaLabel = file.name;
          });
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text('File select nahi hui: $e')));
      }
    }

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(builder: (context, modalSetState) => Padding(
        padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(context).viewInsets.bottom + 18),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: LocalizedText('नई पोस्ट बनाएँ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy))), IconButton(onPressed: uploading ? null : () => Navigator.pop(sheetContext), icon: const Icon(Icons.close))]),
          SizedBox(height: 10),
          TextField(controller: textController, autofocus: true, minLines: 3, maxLines: 6,
            decoration: InputDecoration(hintText: tr('आज आप क्या साझा करना चाहेंगे?'), alignLabelWithHint: true)),
          SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _mediaChoice('Photo', Icons.photo, 'photo', media, (v) => chooseAttachment(modalSetState, v)),
            _mediaChoice('Video', Icons.videocam, 'video', media, (v) => chooseAttachment(modalSetState, v)),
            _mediaChoice('Event', Icons.event, 'event', media, (v) => modalSetState(() { media = v; selectedBytes = null; selectedFileName = null; mediaLabel = 'Event'; })),
            _mediaChoice('Document', Icons.picture_as_pdf, 'document', media, (v) => chooseAttachment(modalSetState, v)),
          ]),
          if (selectedFileName != null) Container(width: double.infinity, margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(12), border: Border.all(color: gold)),
            child: Row(children: [Icon(media == 'video' ? Icons.video_file : media == 'photo' ? Icons.image : Icons.picture_as_pdf, color: blue, size: 28), SizedBox(width: 10), Expanded(child: Text(selectedFileName!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: navy, fontWeight: FontWeight.w600))), IconButton(onPressed: () => modalSetState(() { selectedBytes = null; selectedFileName = null; selectedMimeType = null; }), icon: const Icon(Icons.close))])),
          if (_backendFeedEnabled) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Photo, video aur PDF/DOC/DOCX file Supabase Storage mein upload hongi. 20 MB tak.', style: TextStyle(fontSize: 11, color: Colors.black54))),
          SizedBox(height: 15),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: navy),
            icon: uploading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
            label: Text(uploading ? 'Uploading...' : 'Share Post'),
            onPressed: uploading ? null : () async {
              final body = textController.text.trim();
              if (body.isEmpty && selectedBytes == null && media != 'event') {
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: LocalizedText('पोस्ट में कुछ लिखें या attachment चुनें।')));
                return;
              }
              final client = _feedClient;
              final user = _feedUser;
              if (client != null && user != null) {
                if (media.isNotEmpty && media != 'event' && selectedBytes == null) {
                  ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Pehle file select karein.')));
                  return;
                }
                String? uploadedPath;
                try {
                  modalSetState(() => uploading = true);
                  final List<String> mediaUrls = [];
                  if (selectedBytes != null && selectedFileName != null) {
                    final safeName = selectedFileName!.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
                    uploadedPath = '${user.id}/posts/${DateTime.now().microsecondsSinceEpoch}_$safeName';
                    await client.storage.from('post-media').uploadBinary(
                      uploadedPath!, selectedBytes!,
                      fileOptions: FileOptions(contentType: selectedMimeType ?? 'application/octet-stream', upsert: false),
                    );
                    mediaUrls.add(client.storage.from('post-media').getPublicUrl(uploadedPath!));
                  }
                  final postType = media.isEmpty || media == 'event' ? 'text' : media;
                  await client.from('posts').insert({
                    'author_id': user.id,
                    'body': body,
                    'post_type': postType,
                    'media_urls': mediaUrls,
                    'visibility': 'public',
                  });
                  if (!mounted) return;
                  Navigator.pop(sheetContext);
                  await _loadBackendFeed();
                  ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Aapki post successfully publish ho gayi.')));
                } catch (e) {
                  if (uploadedPath != null) {
                    try { await client.storage.from('post-media').remove([uploadedPath!]); } catch (_) {}
                  }
                  if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text('Post/upload nahi hua: $e')));
                } finally {
                  if (mounted && sheetContext.mounted) modalSetState(() => uploading = false);
                }
                return;
              }
              ScaffoldMessenger.of(this.context).showSnackBar(
                const SnackBar(content: Text('पोस्ट publish करने के लिए login और Supabase connection आवश्यक है।')),
              );
            },
          )),
        ])),
      )),
    ).whenComplete(textController.dispose);
  }
  String _mimeForName(String name, {required String fallback}) {
    switch (name.split('.').last.toLowerCase()) {
      case 'jpg': case 'jpeg': return 'image/jpeg';
      case 'png': return 'image/png';
      case 'webp': return 'image/webp';
      case 'mp4': return 'video/mp4';
      case 'pdf': return 'application/pdf';
      case 'doc': return 'application/msword';
      case 'docx': return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default: return fallback;
    }
  }
  Widget _mediaChoice(String label, IconData icon, String value, String selected, ValueChanged<String> onTap) =>
    OutlinedButton.icon(onPressed: () => onTap(value), icon: Icon(icon, size: 18), label: Text(label),
      style: OutlinedButton.styleFrom(foregroundColor: selected == value ? Colors.white : navy,
        backgroundColor: selected == value ? navy : Colors.white));
  void _editPost(DemoPostData post) {
    final controller = TextEditingController(text: post.text);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: LocalizedText('Edit Post'),
      content: TextField(controller: controller, minLines: 3, maxLines: 6, decoration: InputDecoration(hintText: tr('पोस्ट अपडेट करें...'))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: LocalizedText('Cancel')),
        FilledButton(onPressed: () {
          final updatedText = controller.text.trim();
          if (updatedText.isNotEmpty) {
            if (post.isBackend && post.id != null) {
              _feedClient?.from('posts').update({'body': updatedText, 'updated_at': DateTime.now().toUtc().toIso8601String()})
                .eq('id', post.id!).then((_) {
                  if (mounted) setState(() => post.text = updatedText);
                }).catchError((e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Post update nahi hui: $e')));
                });
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('यह पोस्ट Supabase पर उपलब्ध नहीं है; कोई local बदलाव नहीं किया गया।')),
              );
            }
          }
          Navigator.pop(ctx);
        }, child: LocalizedText('Save')),
      ],
    )).whenComplete(controller.dispose);
  }
  void _editComment(DemoPostData post, int index) {
    if (index >= post.comments.length) return;
    final current = post.comments[index];
    final backendComment = post.isBackend && index < post.commentIds.length && post.commentIds[index] != null;
    final user = _feedUser;
    if (backendComment && (user == null || post.commentAuthorIds[index] != user.id)) return;
    final prefix = current.contains(': ') ? current.substring(0, current.indexOf(': ') + 2) : '';
    final controller = TextEditingController(text: prefix.isEmpty ? current : current.substring(prefix.length));
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: LocalizedText('Edit comment'),
      content: TextField(controller: controller, autofocus: true, minLines: 1, maxLines: 4),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: LocalizedText('Cancel')),
        FilledButton(onPressed: () async {
          final value = controller.text.trim();
          if (value.isEmpty) return;
          try {
            if (backendComment) {
              final saved = await _feedClient!.from('post_comments').update({
                'body': value,
              }).eq('id', post.commentIds[index]!).eq('author_id', user!.id)
                .select('id').maybeSingle();
              if (saved == null) throw Exception('Permission denied or comment not found.');
              if (!mounted) return;
              setState(() => post.comments[index] = value);
              await _loadBackendFeed();
            } else {
              setState(() => post.comments[index] = '$prefix$value');
            }
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (e) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Comment update nahi hua: $e')));
          }
        }, child: LocalizedText('Save')),
      ],
    )).whenComplete(controller.dispose);
  }

  void _deleteComment(DemoPostData post, int index) {
    if (index >= post.comments.length) return;
    final backendComment = post.isBackend && index < post.commentIds.length && post.commentIds[index] != null;
    final user = _feedUser;
    if (backendComment && (user == null || post.commentAuthorIds[index] != user.id)) return;
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: LocalizedText('Delete comment?'),
      content: LocalizedText('यह comment हट जाएगा।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: LocalizedText('Cancel')),
        FilledButton(onPressed: () async {
          try {
            if (backendComment) {
              await _feedClient!.from('post_comments').delete()
                .eq('id', post.commentIds[index]!).eq('author_id', user!.id);
              if (!mounted) return;
              await _loadBackendFeed();
            } else {
              setState(() {
                post.comments.removeAt(index);
                if (index < post.commentIds.length) post.commentIds.removeAt(index);
                if (index < post.commentAuthorIds.length) post.commentAuthorIds.removeAt(index);
              });
            }
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (e) {
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Comment delete nahi hua: $e')));
          }
        }, child: LocalizedText('Delete')),
      ],
    ));
  }
  void _comment(DemoPostData post) {
    final c = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .78,
        minChildSize: .45,
        maxChildSize: .95,
        builder: (sheetContext, scrollController) => StatefulBuilder(
          builder: (sheetContext, refreshSheet) => Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Align(alignment: Alignment.centerLeft,
                  child: Text('Comments', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy))),
              ),
              const Divider(height: 1),
              Expanded(child: post.comments.isEmpty
                ? const Center(child: Text('अभी कोई comment नहीं है। पहले comment करें।'))
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: post.comments.length,
                    itemBuilder: (_, index) => ListTile(
                      dense: false,
                      leading: const CircleAvatar(child: Icon(Icons.person, size: 18)),
                      title: Text(post.comments[index]),
                      trailing: (post.isBackend
                        ? (index < post.commentAuthorIds.length && post.commentAuthorIds[index] == _feedUser?.id)
                        : post.comments[index].startsWith('आप: '))
                        ? PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') _editComment(post, index);
                              if (value == 'delete') _deleteComment(post, index);
                              refreshSheet(() {});
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit comment')),
                              PopupMenuItem(value: 'delete', child: Text('Delete comment')),
                            ],
                          ) : null,
                    ),
                  )),
              const Divider(height: 1),
              Padding(
                padding: EdgeInsets.fromLTRB(12, 8, 12, MediaQuery.of(ctx).viewInsets.bottom + 10),
                child: Row(children: [
                  Expanded(child: TextField(
                    controller: c,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(hintText: 'अपना comment लिखें...', isDense: true),
                  )),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: navy, foregroundColor: gold),
                    onPressed: () async {
                      final body = c.text.trim();
                      if (body.isEmpty) return;
                      final client = _feedClient;
                      final user = _feedUser;
                      if (client != null && user != null && post.id != null) {
                        try {
                          await client.from('post_comments').insert({'post_id': post.id, 'author_id': user.id, 'body': body});
                          if (mounted) {
                            Navigator.pop(ctx);
                            await _loadBackendFeed();
                          }
                        } catch (e) {
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Comment nahi bheja ja saka: $e')));
                        }
                      } else {
                        setState(() { post.comments.add('आप: $body'); post.commentIds.add(null); post.commentAuthorIds.add(_feedUser?.id); });
                        _recordDemoNotification('नया comment', 'आपकी पोस्ट पर comment जोड़ा गया।', 'comment');
                        refreshSheet(() {});
                        c.clear();
                      }
                    },
                    icon: const Icon(Icons.send),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(c.dispose);
  }
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 8), child: Row(children: [
        Container(height: 44, width: 44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: IconButton(tooltip: tr('Menu'), onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu, color: navy))),
        const SizedBox(width: 8),
        Expanded(child: SizedBox(height: 44, child: TextField(readOnly: true, onTap: _openSearch,
          decoration: InputDecoration(isDense: true, hint: LocalizedText('संस्कृत जगत में खोजें...'), prefixIcon: const Icon(Icons.search))))),
        const SizedBox(width: 8),
        Container(height: 44, width: 44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: const NotificationBellButton()),
      ])),
      Expanded(child: RefreshIndicator(onRefresh: _refreshFeed, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), children: [
        Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(13), child: Column(children: [
          InkWell(onTap: () => _showCreatePost('Post'), child: Row(children: [
            CircleAvatar(radius: 22, backgroundColor: navy,
              backgroundImage: (_composerAvatarUrl != null && _composerAvatarUrl!.isNotEmpty) ? NetworkImage(_composerAvatarUrl!) : null,
              child: (_composerAvatarUrl == null || _composerAvatarUrl!.isEmpty) ? Icon(_composerAvatarLoading ? Icons.hourglass_empty : Icons.person, color: gold) : null),
            const SizedBox(width: 10), Expanded(child: LocalizedText('आज आप क्या साझा करना चाहेंगे?', style: TextStyle(color: Colors.black54))),
            const Icon(Icons.edit_outlined, color: blue),
          ])),
          const Divider(height: 20),
          Wrap(alignment: WrapAlignment.spaceAround, spacing: 8, children: [
            TextButton.icon(onPressed: () => _showCreatePost('Photo'), icon: const Icon(Icons.image_outlined), label: LocalizedText('Photo')),
            TextButton.icon(onPressed: () => _showCreatePost('Video'), icon: const Icon(Icons.videocam_outlined), label: LocalizedText('Video')),
            TextButton.icon(onPressed: () => _showCreatePost('Article'), icon: const Icon(Icons.article_outlined), label: LocalizedText('Article')),
            TextButton.icon(onPressed: () => _showCreatePost('Event'), icon: const Icon(Icons.event_outlined), label: LocalizedText('Event')),
          ]),
        ]))),
        const SizedBox(height: 12),
        LocalizedText('आपके लिए', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
        if (_feedLoading) const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator(color: gold))),
        if (_feedError != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(_feedError!, style: const TextStyle(color: Colors.red, fontSize: 12))),
        const SizedBox(height: 8),
        SizedBox(height: 42, child: ListView(scrollDirection: Axis.horizontal, children: ['सभी', 'लेख', 'कार्यक्रम', 'वीडियो', 'फोटो'].map((filter) => Padding(
          padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: LocalizedText(filter), selected: feedFilter == filter,
            selectedColor: navy, labelStyle: TextStyle(color: feedFilter == filter ? gold : navy, fontWeight: FontWeight.w600),
            onSelected: (_) => setState(() => feedFilter = filter)),)).toList())),
        const SizedBox(height: 10),
        if (visiblePosts.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: LocalizedText('इस श्रेणी में अभी कोई पोस्ट नहीं है।', style: TextStyle(color: Colors.black54))))
        else ...visiblePosts.map((post) => _postCard(post)),
        const SizedBox(height: 20),
      ]))),
    ])),
  );
  Widget _postCard(DemoPostData post) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 13),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        GestureDetector(
          onTap: () => _openPublicProfileFromAnywhere(context, name: post.name, role: post.role, userId: post.authorId),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: navy,
            child: post.avatarUrl != null && post.avatarUrl!.trim().isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      post.avatarUrl!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.person, color: gold),
                      ),
                    ),
                  )
                : const Icon(Icons.person, color: gold),
          ),
        ),
        SizedBox(width: 9),
        Expanded(child: InkWell(
          onTap: () => _openPublicProfileFromAnywhere(context, name: post.name, role: post.role, userId: post.authorId),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(post.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
            Text(post.role, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            if (postTimeLabel(post.createdAt).isNotEmpty)
              Text(postTimeLabel(post.createdAt),
                style: const TextStyle(fontSize: 11, color: Colors.black45)),
          ]),
        )), PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') _editPost(post);
            if (value == 'save') {
              if (post.isBackend) { _toggleBackendSave(post); }
              else { setState(() => post.saved = !post.saved); }
            }
            if (value == 'delete') {
              showDialog(context: context, builder: (dialogContext) => AlertDialog(
                title: const Text('Delete post?'),
                content: const Text('यह पोस्ट स्थायी रूप से हट जाएगी।'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext), child: const LocalizedText('Cancel')),
                  FilledButton(onPressed: () async {
                    Navigator.pop(dialogContext);
                    if (post.isBackend && post.id != null) {
                      final client = _feedClient;
                      final user = _feedUser;
                      if (client == null || user == null) return;
                      try {
                        await client.from('posts').delete()
                          .eq('id', post.id!).eq('author_id', user.id);
                        if (mounted) setState(() => posts.remove(post));
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Post delete nahi hui: $e')));
                      }
                    } else {
                      setState(() => posts.remove(post));
                      _recordDemoNotification('Post deleted', 'आपकी feed से एक पोस्ट हटाई गई।', 'post');
                    }
                  }, child: const LocalizedText('Delete')),
                ],
              ));
            }
          },
          itemBuilder: (_) => [
            if (!post.isBackend || post.authorId == _feedUser?.id)
              const PopupMenuItem(value: 'edit', child: LocalizedText('Edit post')),
            PopupMenuItem(value: 'save', child: Text(post.saved ? 'Remove from saved' : 'Save post')),
            if (!post.isBackend || post.authorId == _feedUser?.id)
              const PopupMenuItem(value: 'delete', child: LocalizedText('Delete post')),
          ],
        )]),
      SizedBox(height: 12),
      if (post.text.isNotEmpty) ...[
        // SelectionArea enables normal long-press selection and copy on mobile/web.
        LayoutBuilder(builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: post.text, style: const TextStyle(height: 1.4)),
            textDirection: Directionality.of(context),
            maxLines: 4,
          )..layout(maxWidth: constraints.maxWidth);
          final hasOverflow = painter.didExceedMaxLines;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onLongPress: () async {
                await Clipboard.setData(ClipboardData(text: post.text));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Post text copied')));
              },
              child: SelectionArea(child: Text(post.text,
                maxLines: _expandedPosts.contains(post) ? null : 4,
                overflow: _expandedPosts.contains(post) ? TextOverflow.visible : TextOverflow.ellipsis,
                style: const TextStyle(height: 1.4))),
            ),
            if (hasOverflow) Align(alignment: Alignment.centerLeft, child: TextButton(
              onPressed: () => setState(() {
                if (_expandedPosts.contains(post)) { _expandedPosts.remove(post); }
                else { _expandedPosts.add(post); }
              }),
              child: Text(tr(_expandedPosts.contains(post) ? 'Show less' : 'Read more')),
            )),
          ]);
        }),
        Builder(builder: (context) {
          final key = _postTranslationKey(post);
          final translated = _translatedPostText[key];
          final busy = _translatingPostIds.contains(key);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Align(alignment: Alignment.centerLeft, child: TextButton.icon(
              onPressed: busy ? null : (translated == null
                  ? () => _choosePostTranslation(post)
                  : () => _hidePostTranslation(post)),
              icon: busy
                  ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.translate, size: 16),
              label: Text(busy ? 'Translating…' : (translated == null ? 'Translate post' : 'Show original')),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
            )),
            if (translated != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4, bottom: 5),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: navy.withOpacity(.10)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Translation / अनुवाद • ${_translationTargets[key] ?? ''}',
                    style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  SelectableText(translated, style: const TextStyle(height: 1.4)),
                ]),
              ),
          ]);
        }),
      ],
      if (post.mediaType.isNotEmpty) _mediaPreview(post),
      SizedBox(height: 8),
      Text(post.tags, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
      SizedBox(height: 5),
      LocalizedText('${post.likes} likes • ${post.comments.length} comments', style: const TextStyle(fontSize: 11, color: Colors.black54)),
      Divider(height: 18),
      Row(children: [
        Expanded(child: TextButton.icon(
          onPressed: post.isBackend
              ? () => _toggleBackendLike(post)
              : () => setState(() { post.liked = !post.liked; post.likes += post.liked ? 1 : -1; if (post.liked) _recordDemoNotification('Post liked', 'आपने ${post.name} की पोस्ट पसंद की।', 'like'); }),
          icon: Icon(post.liked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 18, color: post.liked ? blue : Colors.black54),
          label: Text(post.liked ? 'Liked' : 'Like', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        Expanded(child: TextButton.icon(
          onPressed: () => _comment(post),
          icon: const Icon(Icons.mode_comment_outlined, size: 18),
          label: LocalizedText('Comment', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        Expanded(child: TextButton.icon(
          onPressed: () async {
            final body = post.text.trim();
            final mediaLink = (post.mediaUrl ?? '').trim();
            // Do not emit an unhandled custom URI: Android may route it to Chrome/search.
            // A verified HTTPS App Link will be added after the domain is configured.
            final shareText = [
              'Sanskrit Professional Network',
              if (body.isNotEmpty) body,
              if (post.mediaType == 'video') '🎬 Video Post',
              if (post.mediaType == 'photo') '🖼 Photo Post',
              if (post.mediaType == 'document') '📄 Document Post',
              if (post.id != null) 'Post reference: ${post.id}',
              if (mediaLink.startsWith('https://')) 'Open media: $mediaLink',
            ].join('\n\n');

            // Share the actual media file along with the complete post text.
            // If a remote file cannot be fetched (large/expired/private URL),
            // fall back to sharing the full text and media URL instead of failing.
            if (mediaLink.startsWith('https://') || mediaLink.startsWith('http://')) {
              try {
                final uri = Uri.parse(mediaLink);
                final client = io.HttpClient()..connectionTimeout = const Duration(seconds: 20);
                final request = await client.getUrl(uri);
                final response = await request.close();
                if (response.statusCode >= 200 && response.statusCode < 300) {
                  final bytes = await response.fold<BytesBuilder>(
                    BytesBuilder(), (builder, chunk) => builder..add(chunk));
                  final data = bytes.takeBytes();
                  final pathName = uri.pathSegments.isEmpty ? 'post_media' : uri.pathSegments.last;
                  final ext = pathName.contains('.') ? pathName.split('.').last.toLowerCase() : '';
                  final mime = ext == 'mp4' ? 'video/mp4'
                      : (ext == 'mov' ? 'video/quicktime'
                      : (ext == 'png' ? 'image/png'
                      : (ext == 'webp' ? 'image/webp'
                      : (ext == 'pdf' ? 'application/pdf' : 'image/jpeg'))));
                  await SharePlus.instance.share(ShareParams(
                    text: shareText,
                    files: [XFile.fromData(data, name: pathName, mimeType: mime)],
                  ));
                } else {
                  await SharePlus.instance.share(ShareParams(text: shareText));
                }
                client.close(force: true);
              } catch (_) {
                await SharePlus.instance.share(ShareParams(text: shareText));
              }
            } else {
              await SharePlus.instance.share(ShareParams(text: shareText));
            }
          },
          icon: const Icon(Icons.share_outlined, size: 18),
          label: LocalizedText('Share', maxLines: 1, overflow: TextOverflow.ellipsis),
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3)),
        )),
        SizedBox(width: 38, child: IconButton(
          tooltip: post.saved ? 'Saved' : 'Save post',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 40),
          onPressed: post.isBackend
              ? () => _toggleBackendSave(post)
              : () => setState(() => post.saved = !post.saved),
          icon: Icon(post.saved ? Icons.bookmark : Icons.bookmark_border, color: post.saved ? blue : Colors.black54),
        )),
      ]),
    ])));
  Widget _mediaPreview(DemoPostData post) {
    final url = post.mediaUrl ?? ''; 
    final isVideo = post.mediaType == 'video';
    final isPhoto = post.mediaType == 'photo';
    final isDocument = post.mediaType == 'document';
    if (post.isBackend && url.startsWith('http')) {
      if (isPhoto) return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => FullscreenPhotoScreen(url: url))),
          child: ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.network(
            url, width: double.infinity, height: 230, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const _MediaLoadError('Photo load nahi hui'),
          )),
        ),
      );
      if (isVideo) return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: NetworkVideoPreview(url: url),
      );
      if (isDocument) return Container(
        margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(12), border: Border.all(color: gold)),
        child: Row(children: [const Icon(Icons.picture_as_pdf, size: 34, color: navy), const SizedBox(width: 10), Expanded(child: Text(Uri.decodeComponent(url.split('/').last), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: navy, fontWeight: FontWeight.w600))), TextButton(onPressed: () async {
          final uri = Uri.tryParse(url);
          if (uri != null && await canLaunchUrl(uri)) { await launchUrl(uri, mode: LaunchMode.externalApplication); }
        }, child: const Text('Open'))]),
      );
    }
    final icon = isVideo ? Icons.play_circle_fill : post.mediaType == 'event' ? Icons.event : isDocument ? Icons.picture_as_pdf : Icons.image;
    return Container(height: 155, width: double.infinity, margin: const EdgeInsets.only(top: 11), decoration: BoxDecoration(
      color: isPhoto ? const Color(0xFFE7E1D5) : navy.withOpacity(.08), borderRadius: BorderRadius.circular(13)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 42, color: isVideo ? navy : blue),
        SizedBox(height: 7),
        Text(post.mediaLabel, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)),
        LocalizedText('मीडिया उपलब्ध नहीं है।', style: TextStyle(fontSize: 10, color: Colors.black54)),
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
  List<DemoPostData> _saved = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final configured = SupabaseConfig.isConfigured;
    final user = configured ? Supabase.instance.client.auth.currentUser : null;
    if (user == null) {
      if (mounted) setState(() { _saved = []; _loading = false; });
      return;
    }
    try {
      final client = Supabase.instance.client;
      final savedRows = await client.from('saved_posts').select('post_id')
        .eq('user_id', user.id).order('created_at', ascending: false);
      final ids = List<Map<String, dynamic>>.from(savedRows)
        .map((r) => r['post_id'].toString()).toList();
      if (ids.isEmpty) {
        if (mounted) setState(() { _saved = []; _loading = false; });
        return;
      }
      final postRows = await client.from('posts').select(
        'id,author_id,body,post_type,media_urls,created_at')
        .inFilter('id', ids).eq('moderation_status', 'published');
      final rows = List<Map<String, dynamic>>.from(postRows);
      final authorIds = rows.map((r) => r['author_id'].toString()).toSet().toList();
      final profileRows = authorIds.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await client.from('profiles')
          .select('user_id,full_name,headline,institution').inFilter('user_id', authorIds));
      final profiles = {for (final r in profileRows) r['user_id'].toString(): r};
      final ordered = <DemoPostData>[];
      for (final id in ids) {
        for (final row in rows.where((r) => r['id'].toString() == id)) {
          final profile = profiles[row['author_id'].toString()] ?? {};
          final media = List<String>.from(row['media_urls'] ?? const []);
          ordered.add(DemoPostData(
            id: id, authorId: row['author_id'].toString(), isBackend: true,
            name: (profile['full_name'] ?? 'Sanskrit Member').toString(),
            role: (profile['headline'] ?? profile['institution'] ?? 'Community Member').toString(),
            text: (row['body'] ?? '').toString(), tags: '#Sanskrit #Community',
            mediaType: media.isEmpty ? '' : (row['post_type'] ?? '').toString(),
            mediaUrl: media.isEmpty ? null : media.first,
            mediaLabel: media.isEmpty ? '' : Uri.decodeComponent(media.first.split('/').last),
            saved: true,
          ));
        }
      }
      if (mounted) setState(() { _saved = ordered; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = '$e'; _loading = false; });
    }
  }

  Future<void> _removeSaved(DemoPostData post) async {
    final user = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser : null;
    try {
      if (user != null && post.id != null) {
        await Supabase.instance.client.from('saved_posts').delete()
          .eq('user_id', user.id).eq('post_id', post.id!);
      } else {
        throw Exception('Login required to update saved posts.');
      }
      if (mounted) setState(() => _saved.remove(post));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved post remove nahi hui: $e')));
    }
  }

  void _openOriginal(DemoPostData post) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SavedOriginalPostScreen(post: post)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Saved Posts | सुरक्षित पोस्ट')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: gold))
      : _error != null ? Center(child: Padding(
          padding: const EdgeInsets.all(20), child: Text('Saved posts load nahi hue: $_error')))
      : _saved.isEmpty ? Center(child: Padding(
          padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: const [
            Icon(Icons.bookmark_border, size: 58, color: Colors.black26),
            SizedBox(height: 12),
            LocalizedText('अभी कोई पोस्ट सुरक्षित नहीं है।',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
            SizedBox(height: 5),
            LocalizedText('Feed में bookmark icon दबाकर पोस्ट यहाँ जोड़ें।',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          ])))
      : RefreshIndicator(onRefresh: _loadSaved, child: ListView.builder(
          padding: const EdgeInsets.all(14), itemCount: _saved.length,
          itemBuilder: (context, index) {
            final post = _saved[index];
            return Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openOriginal(post),
                child: Padding(padding: const EdgeInsets.all(14), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(post.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
                        Text(post.role, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        if (postTimeLabel(post.createdAt).isNotEmpty)
                          Text(postTimeLabel(post.createdAt),
                            style: const TextStyle(fontSize: 11, color: Colors.black45)),
                      ])),
                      const Icon(Icons.open_in_new, color: blue),
                    ]),
                    const SizedBox(height: 10),
                    Text(post.text, maxLines: 4, overflow: TextOverflow.ellipsis),
                    if (post.mediaUrl != null) Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Media attached • ${post.mediaLabel}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: blue, fontSize: 12))),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Expanded(child: Text('Open original post',
                        style: TextStyle(color: blue, fontWeight: FontWeight.w600))),
                      TextButton.icon(onPressed: () => _removeSaved(post),
                        icon: const Icon(Icons.bookmark_remove_outlined),
                        label: const LocalizedText('Remove')),
                    ]),
                  ])),
              ));
          },
        )),
  );
}

class SavedOriginalPostScreen extends StatelessWidget {
  final DemoPostData post;
  const SavedOriginalPostScreen({super.key, required this.post});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Original Post')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(post.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
      Text(post.role, style: const TextStyle(color: Colors.black54)),
      if (postTimeLabel(post.createdAt).isNotEmpty)
        Padding(padding: const EdgeInsets.only(top: 3),
          child: Text(postTimeLabel(post.createdAt),
            style: const TextStyle(fontSize: 12, color: Colors.black45))),
      const SizedBox(height: 16),
      SelectableText(post.text, style: const TextStyle(height: 1.5)),
      if (post.mediaUrl != null && post.mediaType == 'photo')
        Padding(padding: const EdgeInsets.only(top: 14), child: Image.network(post.mediaUrl!)),
      if (post.mediaUrl != null && post.mediaType == 'video')
        Padding(padding: const EdgeInsets.only(top: 14),
          child: NetworkVideoPreview(url: post.mediaUrl!)),
      if (post.mediaUrl != null && post.mediaType == 'document')
        Padding(padding: const EdgeInsets.only(top: 14), child: SelectableText(post.mediaUrl!)),
      const SizedBox(height: 14),
      Text(post.tags, style: const TextStyle(color: blue)),
      const SizedBox(height: 10),
      const Text('This is the saved copy of the original post. Open the Feed to like or comment.',
        style: TextStyle(color: Colors.black54)),
    ]),
  );
}
class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({super.key});
  @override State<NotificationBellButton> createState() => _NotificationBellButtonState();
}
class _NotificationBellButtonState extends State<NotificationBellButton> {
  int unread = 0;
  RealtimeChannel? channel;
  @override void initState() {
    super.initState();
    _refreshCount();
  }
  Future<void> _refreshCount() async {
    if (!SupabaseConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await client.from('notifications').select('id')
        .eq('user_id', user.id).eq('is_read', false);
      if (mounted) setState(() => unread = rows.length);
      channel ??= client.channel('notification-bell-${user.id}')
        ..onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: user.id),
          callback: (_) { if (mounted) setState(() => unread++); })
        ..onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: user.id),
          callback: (_) => _refreshCount())
        ..subscribe();
    } catch (_) { /* Notifications screen displays the actionable backend error. */ }
  }
  @override void dispose() {
    if (channel != null && SupabaseConfig.isConfigured) Supabase.instance.client.removeChannel(channel!);
    super.dispose();
  }
  @override Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    IconButton(tooltip: tr('Notifications'), onPressed: () async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
      _refreshCount();
    }, icon: Icon(unread > 0 ? Icons.notifications_active : Icons.notifications_none, color: unread > 0 ? blue : navy)),
    if (unread > 0) Positioned(right: 3, top: 3, child: Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
      child: Text(unread > 99 ? '99+' : '$unread', textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
    )),
  ]);
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<DemoNotificationData> liveItems = [];
  bool loading = false;
  bool usingSupabase = false;
  String? loadError;
  RealtimeChannel? _channel;

  List<DemoNotificationData> get items {
    // A signed-in account must never see local demo notifications while the
    // Supabase query is still loading (or if that query fails).
    if (SupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null) {
      return liveItems;
    }
    if (usingSupabase) return liveItems;
    if (SupabaseConfig.isConfigured) return const [];
    return _notificationItems().reversed.toList();
  }

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (!SupabaseConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return; // Guest users have no locally fabricated notifications.
    setState(() => loading = true);
    try {
      final rows = await client.from('notifications')
          .select('id,title,body,notification_type,related_id,is_read,created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);
      final loaded = rows.map<DemoNotificationData>((raw) {
        final row = Map<String, dynamic>.from(raw);
        return DemoNotificationData(
          id: row['id'].toString(),
          title: row['title']?.toString() ?? 'सूचना',
          message: row['body']?.toString() ?? '',
          type: row['notification_type']?.toString() ?? 'general',
          relatedId: row['related_id']?.toString(),
          createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal(),
          isRead: row['is_read'] == true,
        );
      }).toList();
      if (!mounted) return;
      setState(() {
        liveItems = loaded;
        usingSupabase = true;
        loading = false;
        loadError = null;
      });
      _channel = client.channel('notifications-${user.id}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            final row = Map<String, dynamic>.from(payload.newRecord);
            final id = row['id']?.toString();
            if (id == null || liveItems.any((n) => n.id == id) || !mounted) return;
            setState(() {
              liveItems.insert(0, DemoNotificationData(
                id: id,
                title: row['title']?.toString() ?? 'सूचना',
                message: row['body']?.toString() ?? '',
                type: row['notification_type']?.toString() ?? 'general',
                relatedId: row['related_id']?.toString(),
                createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal(),
                isRead: row['is_read'] == true,
              ));
            });
          },
        )
        ..subscribe();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = e.toString();
      });
    }
  }

  Future<void> _markRead(DemoNotificationData item) async {
    if (item.isRead) return;
    if (!usingSupabase) {
      setState(() => item.isRead = true);
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('notifications')
          .update({'is_read': true})
          .eq('id', item.id)
          .eq('user_id', user.id);
      if (mounted) setState(() => item.isRead = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('सूचना अपडेट नहीं हुई: $e')));
    }
  }

  Future<void> _openNotificationDestination(DemoNotificationData item) async {
    if (!usingSupabase) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final type = item.type.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    final relatedId = item.relatedId?.trim();

    Future<void> openProfile(String profileId) async {
      final rows = await client.from('profiles')
          .select('user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url')
          .eq('user_id', profileId).limit(1);
      if (rows.isEmpty) throw Exception('संबंधित Profile नहीं मिली।');
      final row = Map<String, dynamic>.from(rows.first);
      final person = NetworkPerson(
        row['full_name']?.toString().trim().isNotEmpty == true
            ? row['full_name'].toString().trim() : 'Network Member',
        row['headline']?.toString().trim().isNotEmpty == true ? row['headline'].toString() : (row['role']?.toString() ?? ''),
        row['institution']?.toString() ?? '',
        ((row['research_interests'] as List?) ?? const []).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • ').trim().isNotEmpty
            ? ((row['research_interests'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • '))
            : (row['expertise'] ?? '').toString(),
        (row['location'] ?? '').toString(),
        userId: row['user_id']?.toString(),
        about: (row['about'] ?? '').toString(),
        badgeType: '',
        avatarUrl: row['avatar_url']?.toString(),
        coverUrl: row['cover_url']?.toString(),
      );
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => PublicProfessionalProfileScreen(person: person)));
    }

    try {
      // Message notifications store the conversation ID in related_id.
      if (type.contains('message') || type.contains('chat')) {
        if (relatedId == null || relatedId.isEmpty) throw Exception('Chat की जानकारी उपलब्ध नहीं है।');
        String? conversationId;
        final messageRows = await client.from('messages')
            .select('conversation_id').eq('id', relatedId).limit(1);
        if (messageRows.isNotEmpty) {
          conversationId = messageRows.first['conversation_id'].toString();
        } else {
          final conversationRows = await client.from('conversations')
              .select('id').eq('id', relatedId).limit(1);
          if (conversationRows.isNotEmpty) conversationId = relatedId;
        }
        if (conversationId == null) throw Exception('Conversation नहीं मिली।');
        final memberRows = await client.from('conversation_members')
            .select('user_id').eq('conversation_id', conversationId)
            .neq('user_id', user.id).limit(1);
        final otherId = memberRows.isEmpty ? null : memberRows.first['user_id'].toString();
        String name = 'Member';
        String role = 'Sanskrit Network member';
        String? otherAvatarUrl;
        if (otherId != null) {
          final profileRows = await client.from('profiles')
              .select('full_name,headline,institution,avatar_url').eq('user_id', otherId).limit(1);
          if (profileRows.isNotEmpty) {
            final profile = profileRows.first;
            otherAvatarUrl = profile['avatar_url']?.toString();
            name = profile['full_name']?.toString().trim().isNotEmpty == true
                ? profile['full_name'].toString().trim() : name;
            role = [profile['headline']?.toString() ?? '', profile['institution']?.toString() ?? '']
                .where((v) => v.trim().isNotEmpty).join(' • ');
            if (role.isEmpty) role = 'Sanskrit Network member';
          }
        }
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => SupabaseChatScreen(
          chat: DemoChat(name, role, item.message, '', 0, navy,
              conversationId: conversationId, otherUserId: otherId, avatarUrl: otherAvatarUrl))));
        return;
      }

      // A profile-share notification should carry the shared member's auth UID.
      if (type.contains('profile') || type.contains('share_profile')) {
        if (relatedId == null || relatedId.isEmpty) throw Exception('Shared Profile की जानकारी उपलब्ध नहीं है।');
        await openProfile(relatedId);
        return;
      }

      // Connection request/accepted notifications reference a row in connections.
      if (type.contains('connection')) {
        if (relatedId != null && relatedId.isNotEmpty) {
          final rows = await client.from('connections')
              .select('requester_id,receiver_id,status').eq('id', relatedId).limit(1);
          if (rows.isNotEmpty) {
            final row = rows.first;
            final otherId = row['requester_id'].toString() == user.id
                ? row['receiver_id'].toString() : row['requester_id'].toString();
            // Open the member profile for a direct, useful destination; Connections
            // remains one tap away from the profile's network controls.
            try { await openProfile(otherId); return; } catch (_) { /* fallback below */ }
          }
        }
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionsScreen()));
        return;
      }

      if (type.contains('support') || type.contains('ticket')) {
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(ticketId: relatedId)));
        return;
      }

      // Job application and job status notifications open the Jobs area.
      if (type.contains('job') || type.contains('application')) {
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const JobsScreen()));
        return;
      }

      // Post/comment/like notifications return the user to the community feed.
      if (type.contains('post') || type.contains('comment') || type.contains('like')) {
        if (!mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeFeedScreen()));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Notification नहीं खुल सकी: $e')));
    }
  }

  Future<void> _markAllRead() async {
    if (!usingSupabase) {
      setState(() {
        for (final item in _notificationItems()) {
          item.isRead = true;
        }
      });
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
      if (mounted) setState(() {
        for (final item in liveItems) { item.isRead = true; }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('सभी सूचनाएँ अपडेट नहीं हुईं: $e')));
    }
  }

  @override
  void dispose() {
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentItems = items;
    final unread = currentItems.where((n) => !n.isRead).length;
    return Scaffold(
      appBar: AppBar(
        title: LocalizedText('Notifications | सूचनाएँ'),
        actions: [
          TextButton(
            onPressed: unread == 0 ? null : _markAllRead,
            child: LocalizedText('Mark all read'),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
              ? Center(child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off, size: 38, color: Colors.black45),
                    const SizedBox(height: 10),
                    const Text('सूचनाएँ लोड नहीं हो सकीं।'),
                    const SizedBox(height: 6),
                    Text(loadError!, textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    TextButton(onPressed: _loadNotifications, child: const Text('फिर प्रयास करें')),
                  ]),
                ))
              : currentItems.isEmpty
                  ? Center(child: LocalizedText('अभी कोई notification नहीं है।'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: currentItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 7),
                      itemBuilder: (context, index) {
                        final n = currentItems[index];
                        final icon = n.type.contains('job')
                            ? Icons.work_outline
                            : n.type.contains('connection')
                                ? Icons.people_outline
                                : n.type.contains('message')
                                    ? Icons.chat_bubble_outline
                                    : Icons.notifications_none;
                        return Card(
                          color: n.isRead ? Colors.white : gold.withOpacity(.12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: navy,
                              child: Icon(icon, color: gold),
                            ),
                            title: Text(n.title, style: const TextStyle(
                                fontWeight: FontWeight.w600, color: navy)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.message),
                                const SizedBox(height: 3),
                                Text(
                                  '${n.createdAt.day}/${n.createdAt.month}/${n.createdAt.year}  ${TimeOfDay.fromDateTime(n.createdAt).format(context)}',
                                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                                ),
                              ],
                            ),
                            trailing: n.isRead
                                ? const Icon(Icons.check, color: Colors.black26)
                                : const Icon(Icons.circle, size: 9, color: blue),
                            onTap: () async {
                              await _markRead(n);
                              await _openNotificationDestination(n);
                            },
                          ),
                        );
                      },
                    ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12),
        child: OutlinedButton.icon(
          onPressed: unread == 0 ? null : _markAllRead,
          icon: const Icon(Icons.done_all),
          label: LocalizedText('सभी पढ़े हुए करें ($unread unread)'),
        ),
      ),
    );
  }
}

class DemoJob {
  final String title, organization, location, type, salary, description;
  final String? id, ownerId;
  final String? mediaUrl, mediaType;
  String? applicationId;
  String applicationStatus;
  int applicants;
  bool applied;
  bool saved;
  final bool isBackend;
  DemoJob(
    this.title, this.organization, this.location, this.type, this.salary,
    this.description, {
    this.id, this.ownerId, this.mediaUrl, this.mediaType, this.applicationId, this.applicationStatus = 'submitted',
    this.applicants = 0, this.applied = false, this.saved = false,
    this.isBackend = false,
  });
}

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _typeFilter = 'सभी';
  bool _loadingJobs = false;
  String? _jobsError;
  final List<DemoJob> jobs = <DemoJob>[];

  SupabaseClient? get _client {
    try {
      if (!SupabaseConfig.isConfigured) return null;
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  User? get _user => _client?.auth.currentUser;

  @override
  void initState() {
    super.initState();
    _loadSupabaseJobs();
  }

  Future<void> _loadSupabaseJobs() async {
    final client = _client;
    final user = _user;
    if (client == null || user == null) return;
    setState(() { _loadingJobs = true; _jobsError = null; });
    try {
      final publicRows = await client.from('jobs').select(
        'id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status,moderation_status'
      ).eq('status', 'open').eq('moderation_status', 'approved')
       .order('created_at', ascending: false);

      final ownRows = await client.from('jobs').select(
        'id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status,moderation_status'
      ).eq('owner_id', user.id).order('created_at', ascending: false);

      final byId = <String, Map<String, dynamic>>{};
      for (final row in [...publicRows, ...ownRows]) {
        byId[row['id'].toString()] = Map<String, dynamic>.from(row);
      }

      final applicationRows = await client.from('job_applications')
          .select('id,job_id,status')
          .eq('applicant_id', user.id);
      final applications = <String, Map<String, dynamic>>{};
      for (final row in applicationRows) {
        applications[row['job_id'].toString()] = Map<String, dynamic>.from(row);
      }

      final loaded = <DemoJob>[];
      for (final row in byId.values) {
        final jobId = row['id'].toString();
        final application = applications[jobId];
        loaded.add(DemoJob(
          (row['title'] ?? '').toString(),
          (row['institution'] ?? '').toString(),
          (row['location'] ?? '').toString(),
          (row['employment_type'] ?? 'Full-time').toString(),
          'वेतन चर्चा योग्य',
          (row['description'] ?? '').toString(),
          id: jobId,
          ownerId: row['owner_id']?.toString(),
          mediaUrl: row['media_url']?.toString(),
          mediaType: row['media_type']?.toString(),
          applicationId: application?['id']?.toString(),
          applicationStatus: (application?['status'] ?? 'submitted').toString(),
          applied: application != null && application['status'] != 'withdrawn',
          isBackend: true,
        ));
      }
      if (!mounted) return;
      setState(() {
        jobs.removeWhere((job) => job.isBackend);
        jobs.insertAll(0, loaded);
      });
    } catch (e) {
      if (mounted) setState(() => _jobsError = 'Jobs load nahi ho sake: $e');
    } finally {
      if (mounted) setState(() => _loadingJobs = false);
    }
  }

  List<DemoJob> get _filteredJobs {
    final q = _searchController.text.trim().toLowerCase();
    final visibleJobs = _user != null ? jobs.where((job) => job.isBackend).toList() : jobs;
    return visibleJobs.where((job) {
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

  void _openCollection({required bool saved, bool owned = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobCollectionScreen(
          title: owned ? 'My Posted Jobs' : (saved ? 'Saved Jobs | सुरक्षित नौकरियाँ' : 'My Applications | मेरे आवेदन'),
          jobs: jobs,
          showSaved: saved,
          showOwned: owned,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Future<void> _postJob() async {
    final title = TextEditingController();
    final org = TextEditingController();
    final desc = TextEditingController();
    final location = TextEditingController(text: 'भारत / Remote');
    XFile? jobMedia;
    String jobMediaType = '';
    String type = 'Full-time';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          LocalizedText('Post a Job', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
          SizedBox(height: 12),
          TextField(controller: title, decoration: InputDecoration(labelText: tr('Job title'))),
          SizedBox(height: 9),
          TextField(controller: org, decoration: InputDecoration(labelText: tr('Organization'))),
          SizedBox(height: 9),
          TextField(controller: location, decoration: InputDecoration(labelText: tr('Location'))),
          SizedBox(height: 9),
          DropdownButtonFormField<String>(
            value: type,
            decoration: InputDecoration(labelText: tr('Employment type')),
            items: ['Full-time','Part-time','Research','Freelance','Contract']
                .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) { if (v != null) setSheetState(() => type = v); },
          ),
          SizedBox(height: 9),
          TextField(controller: desc, maxLines: 3, decoration: InputDecoration(labelText: tr('Job description'))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: () async { final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1800); if (f != null) setSheetState(() { jobMedia = f; jobMediaType = 'image'; }); }, icon: const Icon(Icons.image_outlined), label: const Text('Add Photo')),
            OutlinedButton.icon(onPressed: () async { final f = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3)); if (f != null) setSheetState(() { jobMedia = f; jobMediaType = 'video'; }); }, icon: const Icon(Icons.videocam_outlined), label: const Text('Add Video')),
            OutlinedButton.icon(onPressed: () async { final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf','doc','docx'], withData: false); if (r != null && r.files.single.path != null) setSheetState(() { jobMedia = XFile(r.files.single.path!, name: r.files.single.name); jobMediaType = 'document'; }); }, icon: const Icon(Icons.attach_file), label: const Text('Document')),
          ]),
          if (jobMedia != null) Row(children: [const Icon(Icons.attachment, color: blue), Expanded(child: Text(jobMedia!.name, maxLines: 1, overflow: TextOverflow.ellipsis)), IconButton(onPressed: () => setSheetState(() { jobMedia = null; jobMediaType = ''; }), icon: const Icon(Icons.close))]),
          SizedBox(height: 13),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () async {
              if (title.text.trim().isEmpty || org.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Job title aur organization zaroori hain.')));
                return;
              }
              final client = _client;
              final user = _user;
              try {
                if (client != null && user != null) {
                  String? uploadedMediaUrl;
                  if (jobMedia != null) {
                    final ext = jobMedia!.name.split('.').last.toLowerCase();
                    final mediaFile = io.File(jobMedia!.path);
                    if (await mediaFile.length() > 50 * 1024 * 1024) throw Exception('Attachment 50 MB se chhota hona chahiye.');
                    final safeName = jobMedia!.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
                    final mediaPath = '${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
                    await client.storage.from('job-media').upload(mediaPath, mediaFile, fileOptions: FileOptions(contentType: jobMediaType == 'image' ? (ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : 'image/$ext') : (jobMediaType == 'video' ? (ext == 'mov' ? 'video/quicktime' : 'video/mp4') : (ext == 'doc' ? 'application/msword' : (ext == 'docx' ? 'application/vnd.openxmlformats-officedocument.wordprocessingml.document' : 'application/pdf'))), upsert: false));
                    uploadedMediaUrl = mediaPath;
                  }
                  final row = await client.from('jobs').insert({
                    'owner_id': user.id,
                    'title': title.text.trim(),
                    'institution': org.text.trim(),
                    'location': location.text.trim(),
                    'employment_type': type,
                    'description': desc.text.trim(),
                    'media_url': uploadedMediaUrl,
                    'media_type': jobMediaType.isEmpty ? null : jobMediaType,
                  }).select('id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status,moderation_status').single();
                  final job = DemoJob(
                    row['title'].toString(), row['institution'].toString(),
                    row['location'].toString(), row['employment_type'].toString(),
                    'वेतन चर्चा योग्य', row['description'].toString(),
                    id: row['id'].toString(), ownerId: user.id, mediaUrl: row['media_url']?.toString(), mediaType: row['media_type']?.toString(), isBackend: true,
                  );
                  if (mounted) setState(() => jobs.insert(0, job));
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Job submit ho gayi. Public listing ke liye admin approval zaroori hai.')),
                  );
                } else {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Job publish करने के लिए login और Supabase connection आवश्यक है।')),
                  );
                }
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Job post nahi hui: $e')));
              }
            },
            child: LocalizedText('Publish Job'),
          )),
        ])),
      )),
    );
    title.dispose(); org.dispose(); desc.dispose(); location.dispose();
  }

  Future<void> _apply(DemoJob job) async {
    final client = _client;
    final user = _user;
    if (job.applied) {
      final withdraw = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: LocalizedText('आवेदन वापस लें?'),
        content: LocalizedText('क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: LocalizedText('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: LocalizedText('Withdraw application')),
        ],
      ));
      if (withdraw != true || !mounted) return;
      try {
        if (job.isBackend && client != null && user != null && job.applicationId != null) {
          await client.from('job_applications').delete()
              .eq('id', job.applicationId!).eq('applicant_id', user.id);
        }
        setState(() {
          job.applied = false;
          job.applicationId = null;
          job.applicants = (job.applicants - 1).clamp(0, 1 << 30).toInt();
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LocalizedText('आवेदन वापस ले लिया गया।')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Application withdraw nahi hua: $e')));
      }
      return;
    }

    final coverNote = TextEditingController();
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: LocalizedText('कृपया आवेदन की पुष्टि करें'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        LocalizedText('आप इस पद के लिए आवेदन भेजने जा रहे हैं:'),
        const SizedBox(height: 8),
        Text(job.title, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
        Text(job.organization, style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 10),
        TextField(controller: coverNote, maxLines: 3, decoration: InputDecoration(labelText: tr('Cover note (optional)'))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: LocalizedText('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: LocalizedText('आवेदन की पुष्टि करें')),
      ],
    ));
    if (confirm == true && mounted) {
      try {
        if (job.isBackend && job.id != null && client != null && user != null) {
          final row = await client.from('job_applications').insert({
            'job_id': job.id,
            'applicant_id': user.id,
            'cover_note': coverNote.text.trim(),
          }).select('id,status').single();
          setState(() {
            job.applied = true;
            job.applicationId = row['id'].toString();
            job.applicationStatus = row['status'].toString();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('वास्तविक आवेदन के लिए login और live Job record आवश्यक है।')),
          );
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Application submitted successfully.')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Application submit nahi hua: $e')));
      }
    }
    coverNote.dispose();
  }

  Widget _jobMediaPreview(DemoJob job) {
    final client = _client;
    if (client == null || job.mediaUrl == null || job.mediaUrl!.isEmpty) return const SizedBox.shrink();
    final url = client.storage.from('job-media').getPublicUrl(job.mediaUrl!);
    if (job.mediaType == 'image') {
      return GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url))), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(url, height: 190, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Text('Attachment load nahi hua'))));
    }
    if (job.mediaType == 'video') return NetworkVideoPreview(url: url);
    return ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.picture_as_pdf, color: navy), title: const Text('Job attachment'), onTap: () async { await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication); });
  }

  Widget _jobCard(DemoJob job) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 11),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(backgroundColor: cream, child: Icon(Icons.work_outline, color: navy)),
          SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(job.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
            Text(job.organization, style: const TextStyle(color: Colors.black54)),
            if (job.isBackend && job.ownerId == _user?.id)
              const Text('Your listing • Admin review may be pending', style: TextStyle(fontSize: 10, color: Colors.deepOrange)),
          ])),
          IconButton(
            tooltip: job.saved ? 'Remove saved job' : 'Save job',
            onPressed: () => setState(() => job.saved = !job.saved),
            icon: Icon(job.saved ? Icons.bookmark : Icons.bookmark_border, color: job.saved ? blue : Colors.black54),
          ),
          Chip(label: Text(job.type, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact),
        ]),
        SizedBox(height: 8),
        Text(job.description, style: const TextStyle(height: 1.35)),
        if (job.mediaUrl != null && job.mediaUrl!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: _jobMediaPreview(job)),
        SizedBox(height: 9),
        Wrap(spacing: 12, runSpacing: 5, children: [
          _jobInfo(Icons.location_on_outlined, job.location),
          _jobInfo(Icons.currency_rupee, job.salary),
          if (job.applicants > 0) _jobInfo(Icons.people_outline, '${job.applicants} applicants'),
          if (job.applied) _jobInfo(Icons.assignment_turned_in_outlined, job.applicationStatus),
        ]),
        SizedBox(height: 10),
        if (!(job.isBackend && job.ownerId == _user?.id))
          SizedBox(width: double.infinity, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: navy),
            onPressed: () => _apply(job),
            icon: Icon(job.applied ? Icons.check : Icons.send),
            label: LocalizedText(job.applied ? 'Applied • Withdraw' : 'Apply Now'),
          )),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(tooltip: tr('Menu'), onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
      title: LocalizedText('Jobs & Opportunities', style: TextStyle(fontWeight: FontWeight.bold)),
      actions: [
        PopupMenuButton<String>(
          tooltip: tr('Career tools'),
          onSelected: (value) {
            if (value == 'saved') _openCollection(saved: true);
            if (value == 'applications') _openCollection(saved: false);
            if (value == 'posted') _openCollection(saved: false, owned: true);
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'saved', child: ListTile(leading: Icon(Icons.bookmark_outline), title: LocalizedText('Saved Jobs'), contentPadding: EdgeInsets.zero)),
            PopupMenuItem(value: 'applications', child: ListTile(leading: Icon(Icons.assignment_outlined), title: LocalizedText('My Applications'), contentPadding: EdgeInsets.zero)),
            PopupMenuItem(value: 'posted', child: ListTile(leading: Icon(Icons.work_outline), title: LocalizedText('My Posted Jobs'), contentPadding: EdgeInsets.zero)),
          ],
        ),
        IconButton(onPressed: _postJob, icon: const Icon(Icons.add_box_outlined), tooltip: tr('Post a Job')),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _loadSupabaseJobs,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LocalizedText('संस्कृत जगत में अपना अगला अवसर खोजें', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 6), LocalizedText('Teaching • Research • Translation • Content • Online Classes', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ])),
        SizedBox(height: 12),
        Card(color: Colors.white, child: ListTile(
          leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: gold.withOpacity(.20), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.event_available, color: navy)),
          title: LocalizedText('Events & Competitions', style: TextStyle(color: navy, fontWeight: FontWeight.bold)),
          subtitle: LocalizedText('सम्मेलन • संगोष्ठी • कार्यशाला • प्रतियोगिताएँ'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: navy),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsCompetitionsScreen())),
        )),
        SizedBox(height: 8),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hint: LocalizedText('Job, संस्था, स्थान या skill खोजें...'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty ? null : IconButton(onPressed: () => setState(() => _searchController.clear()), icon: const Icon(Icons.close)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        SizedBox(height: 10),
        SizedBox(height: 42, child: ListView(
          scrollDirection: Axis.horizontal,
          children: ['सभी', 'Full-time', 'Part-time', 'Research', 'Freelance', 'Contract'].map((type) => Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(type), selected: _typeFilter == type, selectedColor: navy,
              labelStyle: TextStyle(color: _typeFilter == type ? gold : navy, fontWeight: FontWeight.w600),
              onSelected: (_) => setState(() => _typeFilter = type),
            ),
          )).toList(),
        )),
        SizedBox(height: 12),
        Row(children: [
          Expanded(child: LocalizedText('उपलब्ध अवसर', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy))),
          LocalizedText('${_filteredJobs.length} Jobs', style: const TextStyle(color: Colors.black54)),
        ]),
        if (_loadingJobs) const LinearProgressIndicator(),
        if (_jobsError != null) Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(_jobsError!, style: const TextStyle(color: Colors.red)),
        ),
        SizedBox(height: 8),
        if (_filteredJobs.isEmpty)
          Padding(padding: EdgeInsets.all(28), child: Center(child: LocalizedText('कोई Job नहीं मिली। Search या filter बदलकर देखें।', textAlign: TextAlign.center)))
        else
          ..._filteredJobs.map(_jobCard),
      ]),
    ),
  );

  Widget _jobInfo(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 15, color: blue), SizedBox(width: 4), Text(text, style: const TextStyle(fontSize: 11, color: Colors.black54)),
  ]);
}

class JobCollectionScreen extends StatefulWidget {
  final String title;
  final List<DemoJob> jobs;
  final bool showSaved;
  final bool showOwned;
  const JobCollectionScreen({
    super.key,
    required this.title,
    required this.jobs,
    required this.showSaved,
    this.showOwned = false,
  });
  @override
  State<JobCollectionScreen> createState() => _JobCollectionScreenState();
}

class _JobCollectionScreenState extends State<JobCollectionScreen> {
  Widget _jobMediaPreview(DemoJob job) {
    if (job.mediaUrl == null || job.mediaUrl!.isEmpty) {
      return const SizedBox.shrink();
    }
    SupabaseClient? client;
    try {
      if (SupabaseConfig.isConfigured) client = Supabase.instance.client;
    } catch (_) {}
    if (client == null) return const SizedBox.shrink();

    final url = client.storage.from('job-media').getPublicUrl(job.mediaUrl!);
    if (job.mediaType == 'image') {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            url,
            height: 190,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Text('Attachment load nahi hua'),
          ),
        ),
      );
    }
    if (job.mediaType == 'video') return NetworkVideoPreview(url: url);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.picture_as_pdf, color: navy),
      title: const Text('Job attachment'),
      onTap: () async {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = (() { try { return Supabase.instance.client.auth.currentUser?.id; } catch (_) { return null; } })();
    final items = widget.jobs.where((job) {
      if (widget.showOwned) return job.ownerId != null && job.ownerId == currentUser;
      return widget.showSaved ? job.saved : job.applied;
    }).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: items.isEmpty
          ? Center(child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.showSaved ? Icons.bookmark_border : (widget.showOwned ? Icons.work_outline : Icons.assignment_outlined), size: 58, color: Colors.black26),
                SizedBox(height: 12),
                Text(
                  widget.showSaved ? 'अभी कोई Job सुरक्षित नहीं है।' :
                  widget.showOwned ? 'You have not posted any jobs yet.' :
                  'अभी आपने किसी Job के लिए आवेदन नहीं किया है।',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy),
                ),
              ]),
            ))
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
                      SizedBox(height: 8),
                      LocalizedText('${job.location} • ${job.type}'),
                      Text(job.salary, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
                      if (job.mediaUrl != null && job.mediaUrl!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: _jobMediaPreview(job)),
                      if (job.isBackend && !widget.showSaved)
                        Text('Application: ${job.applicationStatus}', style: const TextStyle(color: blue)),
                      if (!widget.showOwned)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () async {
                              if (widget.showSaved) {
                                setState(() => job.saved = false);
                              } else {
                                try {
                                  if (job.isBackend && job.applicationId != null && currentUser != null) {
                                    await Supabase.instance.client.from('job_applications').delete()
                                        .eq('id', job.applicationId!).eq('applicant_id', currentUser);
                                  }
                                  setState(() { job.applied = false; job.applicationId = null; });
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Action failed: $e')));
                                }
                              }
                            },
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
// Public profile fields must never expose editor hints or demo placeholders.
bool _isRealPublicProfileValue(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return false;
  final normalized = value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  const placeholderPhrases = <String>[
    'आपकी university',
    'आपकी यूनिवर्सिटी',
    'आपकी संस्था',
    'आपकी university / institution',
    'your university',
    'your institution',
    'university / institution',
    'अपने बारे में',
    'यहाँ लिखें',
    'यहां लिखें',
    'write about yourself',
    'tell us about yourself',
    'add your',
    'enter your',
    'उदाहरण',
    'demo university',
    'demo certificate',
  ];
  if (placeholderPhrases.any(normalized.contains)) return false;
  if (normalized == 'भारत' && value.length <= 5) return false;
  return true;
}

class PublicProfessionalProfileScreen extends StatefulWidget {
  final NetworkPerson person;
  const PublicProfessionalProfileScreen({super.key, required this.person});
  @override
  State<PublicProfessionalProfileScreen> createState() => _PublicProfessionalProfileScreenState();
}
class _PublicProfessionalProfileScreenState extends State<PublicProfessionalProfileScreen> {
  late NetworkPerson _profilePerson;
  bool _startingChat = false;
  bool _postsLoading = false;
  bool _followUpdating = false;
  bool _connectionUpdating = false;
  bool _blockUpdating = false;
  bool _ownProfileSaving = false;
  final ScrollController _profileScrollController = ScrollController();
  final GlobalKey _postsSectionKey = GlobalKey();
  bool _isBlockedByMe = false;
  bool _isBlockedByThem = false;
  int _followersCount = 0, _connectionsCount = 0, _postsCount = 0;
  String _followersVisibility = 'everyone';
  List<Map<String, dynamic>> _memberPosts = [];

  @override
  void initState() {
    super.initState();
    _profilePerson = widget.person;
    _loadMemberPosts();
    _refreshBlockStatus();
  }

  @override
  void dispose() {
    _profileScrollController.dispose();
    super.dispose();
  }

  void _showProfileActionMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _followAction(NetworkPerson person) async {
    if (_followUpdating) return;
    final targetId = person.userId;
    if (targetId == null || targetId.isEmpty) {
      _showProfileActionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final current = client?.auth.currentUser;
    if (client == null || current == null) {
      _showProfileActionMessage('Follow करने के लिए पहले login करें।');
      return;
    }
    if (current.id == targetId) return;

    setState(() => _followUpdating = true);
    try {
      if (person.following) {
        await client.from('follows').delete()
            .eq('follower_id', current.id).eq('following_id', targetId);
      } else {
        await client.from('follows').insert({
          'follower_id': current.id,
          'following_id': targetId,
        });
      }
      if (!mounted) return;
      setState(() {
        person.following = !person.following;
        _profilePerson.following = person.following;
      });
      _showProfileActionMessage(person.following ? 'अब आप इन्हें Follow कर रहे हैं।' : 'आपने Follow हटाया।');
    } catch (e) {
      _showProfileActionMessage('Follow status update नहीं हुआ: $e');
    } finally {
      if (mounted) setState(() => _followUpdating = false);
    }
  }

  Future<void> _connectionAction(NetworkPerson person) async {
    if (_connectionUpdating) return;
    final targetId = person.userId;
    if (targetId == null || targetId.isEmpty) {
      _showProfileActionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final current = client?.auth.currentUser;
    if (client == null || current == null) {
      _showProfileActionMessage('Connection के लिए पहले login करें।');
      return;
    }
    if (current.id == targetId) return;

    setState(() => _connectionUpdating = true);
    try {
      final outgoing = await client.from('connections')
          .select('id,status').eq('requester_id', current.id)
          .eq('receiver_id', targetId).maybeSingle();
      final incoming = await client.from('connections')
          .select('id,status').eq('requester_id', targetId)
          .eq('receiver_id', current.id).maybeSingle();

      if (outgoing != null) {
        final id = outgoing['id'].toString();
        final status = (outgoing['status'] ?? '').toString();
        if (status == 'accepted') {
          if (mounted) setState(() { person.connectionId = id; person.connectionStatus = 'accepted'; person.connected = true; });
          _showProfileActionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          final removed = await client.from('connections').delete()
              .eq('id', id).eq('requester_id', current.id).eq('status', 'pending')
              .select('id').maybeSingle();
          if (removed == null) throw Exception('Request cancel नहीं हुई। Refresh करके फिर प्रयास करें।');
          if (mounted) setState(() { person.connectionId = null; person.connectionStatus = 'none'; person.connected = false; });
          _showProfileActionMessage('Connection request cancel कर दी गई। अब दोबारा भेज सकते हैं।');
          return;
        }
        if (status == 'declined') {
          await client.from('connections').update({
            'status': 'pending',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', id).eq('requester_id', current.id);
          if (mounted) setState(() { person.connectionId = id; person.connectionStatus = 'pending_outgoing'; person.connected = false; });
          _showProfileActionMessage('Connection request दोबारा भेज दी गई।');
          return;
        }
      }

      if (incoming != null) {
        final id = incoming['id'].toString();
        final status = (incoming['status'] ?? '').toString();
        if (status == 'accepted') {
          if (mounted) setState(() { person.connectionId = id; person.connectionStatus = 'accepted'; person.connected = true; });
          _showProfileActionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          final acceptedRow = await client.from('connections').update({
            'status': 'accepted',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', id).eq('receiver_id', current.id)
            .eq('status', 'pending').select('id,status').maybeSingle();
          if (acceptedRow == null || acceptedRow['status'] != 'accepted') {
            throw Exception('Request accept नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।');
          }
          if (mounted) setState(() {
            person.connectionId = id;
            person.connectionStatus = 'accepted';
            person.connected = true;
          });
          _showProfileActionMessage('Connection request accept हो गई।');
          return;
        }
      }

      final result = await client.from('connections').insert({
        'requester_id': current.id,
        'receiver_id': targetId,
        'status': 'pending',
      }).select('id').single();
      if (!mounted) return;
      setState(() {
        person.connectionId = result['id'].toString();
        person.connectionStatus = 'pending_outgoing';
        person.connected = false;
      });
      _showProfileActionMessage('Connection request भेज दी गई।');
    } catch (e) {
      _showProfileActionMessage('Connection update नहीं हुआ: $e');
    } finally {
      if (mounted) setState(() => _connectionUpdating = false);
    }
  }

  Future<void> _openProfileFollowers() async {
    final targetId = _profilePerson.userId;
    final viewerId = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser?.id : null;
    if (targetId == null || targetId.isEmpty || viewerId == null) return;
    try {
      final raw = await Supabase.instance.client.rpc('get_visible_profile_followers', params: {'p_profile_id': targetId});
      final result = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      if (result['allowed'] != true) {
        if (!mounted) return;
        await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Followers निजी हैं'),
          content: const Text('Followers देखने के लिए कृपया इस व्यक्ति को Follow करें या Connection Request भेजें। सूची देखने की अनुमति Connection स्वीकार होने पर मिलेगी।'),
          actions: [
            TextButton(onPressed: () async { Navigator.pop(ctx); await _followAction(_profilePerson); }, child: Text(_profilePerson.following ? 'Following' : 'Follow')),
            FilledButton(onPressed: () async { Navigator.pop(ctx); await _connectionAction(_profilePerson); }, style: FilledButton.styleFrom(backgroundColor: navy), child: Text(_profilePerson.connectionStatus == 'pending_outgoing' ? 'Request Sent' : 'Connect')),
          ],
        ));
        return;
      }
      final rows = List<Map<String, dynamic>>.from(result['followers'] as List? ?? const []);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileFollowersListScreen(rows: rows)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Followers list नहीं खुल सकी: $e')));
    }
  }

  Future<void> _openOwnConnections() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => const ConnectionsScreen(initialTab: 1),
    ));
  }

  Future<void> _openProfileConnections() async {
    final targetId = _profilePerson.userId;
    if (targetId == null || targetId.isEmpty || !SupabaseConfig.isConfigured) return;
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => ProfileConnectionsListScreen(profileId: targetId, profileName: _profilePerson.name),
    ));
  }

  Future<void> _openOwnFollowers() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => const ConnectionsScreen(initialTab: 2),
    ));
  }

  Future<void> _scrollToOwnPosts() async {
    final targetContext = _postsSectionKey.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      alignment: 0.04,
    );
  }

  void _showOwnProfileEdit() {
    final nameController = TextEditingController(text: _profilePerson.name);
    final headlineController = TextEditingController(text: _profilePerson.role);
    final institutionController = TextEditingController(text: _profilePerson.institution);
    final locationController = TextEditingController(text: _profilePerson.location);
    final expertiseController = TextEditingController(text: _profilePerson.expertise);
    final aboutController = TextEditingController(text: _profilePerson.about);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 12, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Edit Profile', style: TextStyle(
                  fontSize: 21, fontWeight: FontWeight.bold, color: navy,
                )),
                const SizedBox(height: 12),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Full Name')),
                TextField(controller: headlineController, decoration: const InputDecoration(labelText: 'Professional Headline')),
                TextField(controller: institutionController, decoration: const InputDecoration(labelText: 'Institution')),
                TextField(controller: expertiseController, decoration: const InputDecoration(labelText: 'Specialization / विशेषज्ञता')),
                TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Location')),
                TextField(
                  controller: aboutController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'About / परिचय',
                    hintText: 'अपने बारे में, संस्कृत के क्षेत्र में रुचि, उद्देश्य और विशेषज्ञता यहाँ लिखें।',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _ownProfileSaving ? null : () async {
                      final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
                      final uid = client?.auth.currentUser?.id;
                      if (client == null || uid == null || _profilePerson.userId != uid) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Profile edit करने के लिए अपने account में login करें।')),
                        );
                        return;
                      }
                      if (mounted) setState(() => _ownProfileSaving = true);
                      setSheetState(() {});
                      try {
                        final updated = await client.from('profiles').update({
                          'full_name': nameController.text.trim(),
                          'headline': headlineController.text.trim(),
                          'institution': institutionController.text.trim(),
                          'expertise': expertiseController.text.trim(),
                          'location': locationController.text.trim(),
                          'about': aboutController.text.trim(),
                          'updated_at': DateTime.now().toUtc().toIso8601String(),
                        }).eq('user_id', uid).select('user_id').maybeSingle();
                        if (updated == null) throw Exception('Profile row नहीं मिली।');
                        if (!mounted) return;
                        setState(() {
                          _profilePerson = NetworkPerson(
                            nameController.text.trim(),
                            headlineController.text.trim(),
                            institutionController.text.trim(),
                            expertiseController.text.trim(),
                            locationController.text.trim(),
                            userId: uid,
                            about: aboutController.text.trim(),
                            badgeType: _profilePerson.badgeType,
                            avatarUrl: _profilePerson.avatarUrl,
                            coverUrl: _profilePerson.coverUrl,
                            connectionId: _profilePerson.connectionId,
                            connectionStatus: _profilePerson.connectionStatus,
                            connected: _profilePerson.connected,
                            following: _profilePerson.following,
                            followsMe: _profilePerson.followsMe,
                          );
                        });
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Profile successfully updated.')),
                        );
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Profile update नहीं हुई: $e')),
                        );
                      } finally {
                        if (mounted) setState(() => _ownProfileSaving = false);
                      }
                    },
                    icon: _ownProfileSaving
                        ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined),
                    label: Text(_ownProfileSaving ? 'Saving…' : 'Save Changes'),
                    style: FilledButton.styleFrom(backgroundColor: navy),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameController.dispose();
      headlineController.dispose();
      institutionController.dispose();
      locationController.dispose();
      expertiseController.dispose();
      aboutController.dispose();
    });
  }

  Future<void> _loadMemberPosts() async {
    final id = _profilePerson.userId;
    if (id == null || id.isEmpty || !SupabaseConfig.isConfigured) return;
    setState(() => _postsLoading = true);
    try {
      final client = Supabase.instance.client;
      final viewerId = client.auth.currentUser?.id;
      Future<dynamic> safeStats() async {
        try { return await client.rpc('get_profile_network_stats', params: {'p_profile_id': id}); }
        catch (e) { debugPrint('Profile stats RPC not available: $e'); return <Map<String, dynamic>>[]; }
      }
      final results = await Future.wait([
        client.from('profiles')
          .select('user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url,followers_visibility')
          .eq('user_id', id).maybeSingle(),
        client.from('posts').select('id,body,post_type,media_urls,created_at')
          .eq('author_id', id).eq('moderation_status', 'published')
          .order('created_at', ascending: false).limit(1000),
        safeStats(),
        viewerId == null ? Future.value(null) : client.from('follows').select('id')
          .eq('follower_id', viewerId).eq('following_id', id).maybeSingle(),
        viewerId == null ? Future.value(null) : client.from('connections').select('id,status,requester_id,receiver_id')
          .or('and(requester_id.eq.$viewerId,receiver_id.eq.$id),and(requester_id.eq.$id,receiver_id.eq.$viewerId)').limit(1).maybeSingle(),
      ]);
      final profile = results[0] as Map<String, dynamic>?;
      final statsRows = List<Map<String, dynamic>>.from(results[2] as List);
      final stats = statsRows.isNotEmpty ? statsRows.first : <String, dynamic>{};
      if (mounted) setState(() {
        if (profile != null) {
          final name = profile['full_name']?.toString().trim();
          final headline = profile['headline']?.toString().trim();
          final role = profile['role']?.toString().trim();
          _profilePerson = NetworkPerson(
            name != null && name.isNotEmpty ? name : _profilePerson.name,
            headline != null && headline.isNotEmpty
                ? headline
                : (role != null && role.isNotEmpty ? role : _profilePerson.role),
            profile['institution']?.toString() ?? _profilePerson.institution,
            ((profile['research_interests'] as List?) ?? const []).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • ').trim().isNotEmpty
                ? ((profile['research_interests'] as List).map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(' • '))
                : (profile['expertise'] ?? '').toString(),
            (profile['location'] ?? '').toString(),
            userId: _profilePerson.userId,
            about: (profile['about'] ?? '').toString(),
            badgeType: _profilePerson.badgeType,
            avatarUrl: profile['avatar_url']?.toString(),
            coverUrl: profile['cover_url']?.toString(),
            connectionId: _profilePerson.connectionId,
            connectionStatus: _profilePerson.connectionStatus,
            connected: _profilePerson.connected,
            following: _profilePerson.following,
            followsMe: _profilePerson.followsMe,
          );
        }
        _memberPosts = List<Map<String, dynamic>>.from(results[1]);
        _followersCount = (stats['followers_count'] as num?)?.toInt() ?? 0;
        _followersVisibility = (profile?['followers_visibility'] ?? 'everyone').toString();
        _connectionsCount = (stats['connections_count'] as num?)?.toInt() ?? 0;
        _postsCount = (stats['posts_count'] as num?)?.toInt() ?? _memberPosts.length;
        _profilePerson.following = results[3] != null;
        final relation = results[4] as Map<String, dynamic>?;
        final rawStatus = relation?['status']?.toString() ?? 'none';
        final outgoing = relation != null && relation['requester_id'] == viewerId;
        _profilePerson.connectionId = relation?['id']?.toString();
        // Database stores the generic value "pending"; the UI needs direction.
        _profilePerson.connectionStatus = rawStatus == 'pending'
            ? (outgoing ? 'pending_outgoing' : 'pending_incoming')
            : rawStatus;
        _profilePerson.connected = rawStatus == 'accepted';
      });
    } catch (e) {
      debugPrint('Public profile posts load error: $e');
    } finally {
      if (mounted) setState(() => _postsLoading = false);
    }
  }

  Future<void> _togglePublicFollow() async {
    if (_followUpdating) return;
    final p = _profilePerson;
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || p.userId == null || p.userId == uid) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Follow करने के लिए अपने account में login करें।')));
      return;
    }
    setState(() => _followUpdating = true);
    try {
      // Read the live relation first; this avoids duplicate inserts from stale UI state.
      final existing = await client.from('follows').select('id')
          .eq('follower_id', uid).eq('following_id', p.userId!).maybeSingle();
      if (existing != null) {
        await client.from('follows').delete()
            .eq('follower_id', uid).eq('following_id', p.userId!);
        p.following = false;
      } else {
        await client.from('follows').upsert(
          {'follower_id': uid, 'following_id': p.userId},
          onConflict: 'follower_id,following_id', ignoreDuplicates: true);
        p.following = true;
      }
      if (mounted) setState(() {});
      await _loadMemberPosts();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Follow update nahi hua: $e')));
    } finally {
      if (mounted) setState(() => _followUpdating = false);
    }
  }

  Future<void> _togglePublicConnection() async {
    final p = _profilePerson;
    // Pending outgoing requests are cancellable; after cancellation the user
    // may send another request whenever they wish. Accepted connections remain.
    if (_connectionUpdating || p.connected) return;
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || p.userId == null || p.userId == uid) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection के लिए अपने account में login करें।')));
      return;
    }
    setState(() => _connectionUpdating = true);
    try {
      // Re-read both directions to handle stale cards and reciprocal requests.
      final outgoing = await client.from('connections').select('id,status')
          .eq('requester_id', uid).eq('receiver_id', p.userId!).maybeSingle();
      final incoming = await client.from('connections').select('id,status')
          .eq('requester_id', p.userId!).eq('receiver_id', uid).maybeSingle();

      if (outgoing != null) {
        final id = outgoing['id'].toString();
        final status = outgoing['status']?.toString();
        if (status == 'accepted') {
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else if (status == 'pending') {
          // Cancel the outgoing request by deleting the pending relationship.
          // This makes a fresh request possible on the next tap.
          final cancelled = await client.from('connections').delete()
              .eq('id', id).eq('requester_id', uid).eq('status', 'pending')
              .select('id').maybeSingle();
          if (cancelled == null) throw Exception('Request cancel नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।');
          p.connectionId = null;
          p.connectionStatus = 'none';
          p.connected = false;
        } else {
          final updated = await client.from('connections').update({
            'status': 'pending',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', id).eq('requester_id', uid)
              .select('id,status').maybeSingle();
          if (updated == null) throw Exception('Request दोबारा नहीं भेजी जा सकी।');
          p.connectionId = id;
          p.connectionStatus = 'pending_outgoing';
          p.connected = false;
        }
      } else if (incoming != null) {
        final id = incoming['id'].toString();
        final status = incoming['status']?.toString();
        if (status == 'pending') {
          final accepted = await client.from('connections').update({
            'status': 'accepted',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', id).eq('receiver_id', uid).eq('status', 'pending')
              .select('id,status').maybeSingle();
          if (accepted == null || accepted['status'] != 'accepted') {
            throw Exception('Request accept नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।');
          }
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else if (status == 'accepted') {
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else {
          // A previously declined incoming request must not block a new
          // outgoing request from this user.
          await client.from('connections').delete().eq('id', id)
              .eq('receiver_id', uid).eq('status', 'declined');
          final row = await client.from('connections').insert({
            'requester_id': uid,
            'receiver_id': p.userId,
            'status': 'pending',
          }).select('id').single();
          p.connectionId = row['id'].toString();
          p.connectionStatus = 'pending_outgoing';
          p.connected = false;
        }
      } else {
        final row = await client.from('connections').insert({
          'requester_id': uid,
          'receiver_id': p.userId,
          'status': 'pending',
        }).select('id').single();
        p.connectionId = row['id'].toString();
        p.connectionStatus = 'pending_outgoing';
        p.connected = false;
      }
      if (mounted) setState(() {});
      await _loadMemberPosts();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection update nahi hua: $e')));
    } finally {
      if (mounted) setState(() => _connectionUpdating = false);
    }
  }

  Future<void> _refreshBlockStatus() async {
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null || uid == null || otherId == null || uid == otherId) return;
    try {
      final mine = await client.from('user_blocks').select('blocker_id')
          .eq('blocker_id', uid).eq('blocked_id', otherId).maybeSingle();
      final theirs = await client.from('user_blocks').select('blocker_id')
          .eq('blocker_id', otherId).eq('blocked_id', uid).maybeSingle();
      if (!mounted) return;
      setState(() {
        _isBlockedByMe = mine != null;
        _isBlockedByThem = theirs != null;
      });
    } catch (e) {
      debugPrint('Block status load failed: $e');
    }
  }

  Future<void> _setPublicBlock(bool shouldBlock) async {
    if (_blockUpdating) return;
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null || uid == null || otherId == null || uid == otherId) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(shouldBlock ? 'Block this user?' : 'Unblock this user?'),
        content: Text(shouldBlock
            ? 'यह सदस्य आपको connection request या message नहीं भेज पाएगा। आप दोनों के बीच नया connection भी नहीं बनेगा।'
            : 'यह सदस्य फिर से आपसे संपर्क कर सकेगा।'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(shouldBlock ? 'Block' : 'Unblock')),
        ],
      ));
    if (confirmed != true) return;
    setState(() => _blockUpdating = true);
    try {
      if (shouldBlock) {
        final existingBlock = await client.from('user_blocks').select('blocker_id')
            .eq('blocker_id', uid).eq('blocked_id', otherId).maybeSingle();
        if (existingBlock == null) {
          await client.from('user_blocks').insert(
            {'blocker_id': uid, 'blocked_id': otherId});
        }
        // Remove an existing relationship when the block is applied.
        await client.from('connections').delete()
            .or('and(requester_id.eq.$uid,receiver_id.eq.$otherId),and(requester_id.eq.$otherId,receiver_id.eq.$uid)');
        await client.from('follows').delete()
            .eq('follower_id', uid).eq('following_id', otherId);
      } else {
        await client.from('user_blocks').delete()
            .eq('blocker_id', uid).eq('blocked_id', otherId);
      }
      if (!mounted) return;
      setState(() {
        _isBlockedByMe = shouldBlock;
        if (shouldBlock) {
          _profilePerson.connected = false;
          _profilePerson.connectionId = null;
          _profilePerson.connectionStatus = 'none';
          _profilePerson.following = false;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(shouldBlock ? 'यूज़र ब्लॉक कर दिया गया।' : 'यूज़र अनब्लॉक कर दिया गया।')));
      if (!shouldBlock) await _refreshBlockStatus();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Block setting update नहीं हुई: $e')));
    } finally {
      if (mounted) setState(() => _blockUpdating = false);
    }
  }

  Future<void> _disconnectPublicConnection() async {
    final client = SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null || uid == null || otherId == null || !_profilePerson.connected) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Disconnect?'),
        content: Text('${_profilePerson.name} को अपनी Connections list से हटाना चाहते हैं?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Disconnect')),
        ],
      ));
    if (confirmed != true) return;
    setState(() => _connectionUpdating = true);
    try {
      await client.from('connections').delete()
          .or('and(requester_id.eq.$uid,receiver_id.eq.$otherId),and(requester_id.eq.$otherId,receiver_id.eq.$uid)')
          .eq('status', 'accepted');
      if (!mounted) return;
      setState(() {
        _profilePerson.connected = false;
        _profilePerson.connectionId = null;
        _profilePerson.connectionStatus = 'none';
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connection हटा दिया गया।')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Disconnect नहीं हो सका: $e')));
    } finally {
      if (mounted) setState(() => _connectionUpdating = false);
    }
  }

  Future<void> _startChat() async {
    final person = _profilePerson;
    final client = Supabase.instance.client;
    final currentUser = client.auth.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat शुरू करने के लिए पहले Login करें।')),
      );
      return;
    }
    if (person.userId == null || person.userId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।')),
      );
      return;
    }
    if (person.userId == currentUser.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('आप अपनी ही Profile से Chat शुरू नहीं कर सकते।')),
      );
      return;
    }

    setState(() => _startingChat = true);
    try {
      if (!await _hasAcceptedConnection(currentUser.id, person.userId!)) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('पहले Connection request स्वीकार होनी चाहिए।')));
        return;
      }
      String? conversationId;

      // Reuse an existing one-to-one conversation when one already exists.
      final myMemberships = await client
          .from('conversation_members')
          .select('conversation_id')
          .eq('user_id', currentUser.id);

      final myConversationIds = myMemberships
          .map((row) => row['conversation_id'].toString())
          .toSet()
          .toList();

      if (myConversationIds.isNotEmpty) {
        final matchingMemberships = await client
            .from('conversation_members')
            .select('conversation_id')
            .eq('user_id', person.userId!)
            .inFilter('conversation_id', myConversationIds)
            .limit(1);
        if (matchingMemberships.isNotEmpty) {
          conversationId = matchingMemberships.first['conversation_id'].toString();
        }
      }

      // Otherwise create a conversation and add both participants.
      if (conversationId == null) {
        final created = await client
            .from('conversations')
            .insert({'created_by': currentUser.id})
            .select('id')
            .single();
        conversationId = created['id'].toString();

        await client.from('conversation_members').insert([
          {'conversation_id': conversationId, 'user_id': currentUser.id},
          {'conversation_id': conversationId, 'user_id': person.userId},
        ]);
      }

      if (!mounted) return;
      final chat = DemoChat(
        person.name,
        person.role,
        '',
        'अब',
        0,
        navy,
        conversationId: conversationId,
        otherUserId: person.userId,
        avatarUrl: person.avatarUrl,
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SupabaseChatScreen(chat: chat)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chat शुरू नहीं हो पाई: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  void _showAvatarPreview() {
    showDialog(context: context, builder: (ctx) => Dialog(
      backgroundColor: Colors.black, insetPadding: const EdgeInsets.all(18),
      child: Stack(children: [
        InteractiveViewer(child: _profilePerson.avatarUrl != null && _profilePerson.avatarUrl!.isNotEmpty
          ? Image.network(_profilePerson.avatarUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.person, color: gold, size: 100))
          : Center(child: Text(_profilePerson.name.isEmpty ? '?' : _profilePerson.name.substring(0, 1), style: const TextStyle(fontSize: 90, color: gold)))),
        Positioned(right: 0, top: 0, child: IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white))),
      ]),
    ));
  }
  @override
  Widget build(BuildContext context) {
    final p = _profilePerson;
    final currentUid = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser?.id : null;
    final isOwnProfile = currentUid != null && p.userId == currentUid;
    return Scaffold(
      appBar: AppBar(
        title: LocalizedText('Professional Profile'),
        actions: [
          IconButton(
            tooltip: tr('Share profile'),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: LocalizedText('Profile link copy करने के लिए valid public profile URL आवश्यक है।')),
            ),
            icon: const Icon(Icons.share_outlined),
          ),
          if (p.userId != null && p.userId != Supabase.instance.client.auth.currentUser?.id)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'block') _setPublicBlock(true);
                if (value == 'unblock') _setPublicBlock(false);
                if (value == 'disconnect') _disconnectPublicConnection();
              },
              itemBuilder: (_) => [
                if (_profilePerson.connected) const PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
                PopupMenuItem(value: _isBlockedByMe ? 'unblock' : 'block', child: Text(_isBlockedByMe ? 'Unblock User' : 'Block User')),
              ],
            ),
        ],
      ),
      body: ListView(
        controller: _profileScrollController,
        children: [
          Stack(clipBehavior: Clip.none, children: [
            GestureDetector(onTap: p.coverUrl == null || p.coverUrl!.isEmpty ? null : () => showDialog(context: context, builder: (_) => Dialog(backgroundColor: Colors.black, child: InteractiveViewer(child: Image.network(p.coverUrl!, fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white, size: 48)))))), child: Container(
              height: 138,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, blue]),
                image: p.coverUrl == null || p.coverUrl!.isEmpty ? null : DecorationImage(image: NetworkImage(p.coverUrl!), fit: BoxFit.cover),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
            )),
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
                    backgroundImage: p.avatarUrl == null || p.avatarUrl!.isEmpty ? null : NetworkImage(p.avatarUrl!),
                    child: p.avatarUrl == null || p.avatarUrl!.isEmpty ? Text(p.name.isEmpty ? '?' : p.name.substring(0, 1),
                        style: const TextStyle(fontSize: 38, color: gold, fontWeight: FontWeight.bold)) : null,
                  ),
                ),
              ),
            ),
            Positioned(right: 18, bottom: 12, child: Icon(Icons.public, color: gold, size: 25)),
          ]),
          SizedBox(height: 54),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy))),
                if (p.badgeType.isNotEmpty) ...[SizedBox(width: 8), VerifiedBadge(type: p.badgeType)],
              ]),
              if (p.badgeType.isNotEmpty) ...[
                SizedBox(height: 7),
                VerifiedBadge(type: p.badgeType, showLabel: true),
                SizedBox(height: 5),
                LocalizedText('पद-आधारित परिचय बैज', style: TextStyle(fontSize: 11, color: Colors.black54)),
              ],
              SizedBox(height: 4),
              if (_isRealPublicProfileValue(p.role)) Text(p.role.trim(), style: const TextStyle(fontSize: 15, color: Colors.black87)),
              if (_isRealPublicProfileValue(p.expertise)) Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.interests_outlined, size: 15, color: Colors.black54),
                  const SizedBox(width: 5),
                  Expanded(child: Text(p.expertise.trim(), style: const TextStyle(color: Colors.black54))),
                ]),
              ),
              if (_isRealPublicProfileValue(p.location)) Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(children: [
                  const Icon(Icons.location_on_outlined, size: 15, color: Colors.black54),
                  const SizedBox(width: 4),
                  Expanded(child: Text(p.location.trim(), style: const TextStyle(color: Colors.black54))),
                ]),
              ),
              const SizedBox(height: 10),
              Row(children: [
                _publicStat('$_connectionsCount', 'Connections', onTap: isOwnProfile ? _openOwnConnections : _openProfileConnections),
                const SizedBox(width: 22),
                _publicStat('$_followersCount', 'Followers', onTap: _openProfileFollowers),
                const SizedBox(width: 22),
                _publicStat('$_postsCount', 'Posts', onTap: _scrollToOwnPosts),
              ]),
              if (isOwnProfile) ...[
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: OutlinedButton.icon(
                  onPressed: _ownProfileSaving ? null : _showOwnProfileEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit Profile'),
                )),
              ],
              SizedBox(height: 5),
              SizedBox(height: 16),
              if (_isBlockedByThem)
                Container(width: double.infinity, padding: const EdgeInsets.all(12), margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.red.withOpacity(.08), borderRadius: BorderRadius.circular(12)), child: const Text('इस सदस्य ने आपको ब्लॉक किया है।', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600))),
              if (_isBlockedByMe)
                Container(width: double.infinity, padding: const EdgeInsets.all(12), margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.orange.withOpacity(.10), borderRadius: BorderRadius.circular(12)), child: const Text('आपने इस सदस्य को ब्लॉक किया है। ऊपर ⋮ से Unblock कर सकते हैं।', style: TextStyle(color: navy, fontWeight: FontWeight.w600))),
              if (p.userId != null && p.userId != Supabase.instance.client.auth.currentUser?.id && !_isBlockedByMe && !_isBlockedByThem) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: navy),
                    onPressed: _startingChat ? null : _startChat,
                    icon: _startingChat
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.chat_bubble_outline_rounded),
                    label: Text(_startingChat ? 'Opening Chat…' : 'Chat'),
                  ),
                ),
                SizedBox(height: 10),
              ],
              if (p.userId != null && p.userId != Supabase.instance.client.auth.currentUser?.id && !_isBlockedByMe && !_isBlockedByThem)
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _followUpdating ? null : _togglePublicFollow,
                    icon: Icon(p.following ? Icons.check : Icons.add),
                    label: Text(p.following ? 'Following' : 'Follow'),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: navy),
                    onPressed: _connectionUpdating || p.connected ? null : _togglePublicConnection,
                    icon: Icon(p.connected ? Icons.check : p.connectionStatus == 'pending_outgoing' ? Icons.hourglass_top_rounded : Icons.person_add_alt_1),
                    label: Text(_connectionUpdating ? 'Please wait…' : p.connected ? 'Connected' : p.connectionStatus == 'pending_outgoing' ? 'Request Sent · Cancel' : p.connectionStatus == 'pending_incoming' ? 'Accept Request' : 'Connect'),
                  ),
                ),
              ]),
              SizedBox(height: 18),
              if (_isRealPublicProfileValue(p.about)) _publicSection('प्रोफ़ाइल परिचय', p.about.trim()),
              const SizedBox(height: 16),
              Container(
                key: _postsSectionKey,
                alignment: Alignment.centerLeft,
                child: const LocalizedText('Posts & Updates', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
              ),
              if (_postsLoading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
              if (!_postsLoading && _memberPosts.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('इस सदस्य की अभी कोई सार्वजनिक पोस्ट नहीं है।', style: TextStyle(color: Colors.black54))),
              ..._memberPosts.map((post) => _OwnProfilePostCard(
                post: post,
                authorName: p.name,
                avatarUrl: p.avatarUrl,
              )),
              SizedBox(height: 24),
            ]),
          ),
        ],
      ),
    );
  }
  Widget _publicStat(String value, String label, {VoidCallback? onTap}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy)),
        Text(tr(label), style: TextStyle(fontSize: 11, color: onTap == null ? Colors.black54 : blue)),
      ]),
    ),
  );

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
      SizedBox(height: 6),
      Text(value, style: const TextStyle(height: 1.4)),
    ]),
  );
}

class ProfileConnectionsListScreen extends StatefulWidget {
  final String profileId;
  final String profileName;
  const ProfileConnectionsListScreen({super.key, required this.profileId, required this.profileName});

  @override
  State<ProfileConnectionsListScreen> createState() => _ProfileConnectionsListScreenState();
}

class _ProfileConnectionsListScreenState extends State<ProfileConnectionsListScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _members = [];

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    try {
      final client = Supabase.instance.client;
      // Use the same accepted-connection source as the profile count RPC.
      // The server function also enforces the target profile's visibility setting.
      final profiles = await client.rpc('get_visible_profile_connections', params: {
        'p_profile_id': widget.profileId,
      });
      if (!mounted) return;
      setState(() {
        _members = List<Map<String, dynamic>>.from(profiles as List);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.profileName} • Connections')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('Connections list नहीं खुल सकी: $_error', textAlign: TextAlign.center)))
            : _members.isEmpty
                ? const Center(child: Text('अभी कोई accepted connection नहीं है।'))
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _members.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final row = _members[index];
                      final name = (row['full_name'] ?? 'Sanskrit Member').toString();
                      final role = (row['headline'] ?? row['role'] ?? '').toString();
                      final uid = (row['user_id'] ?? '').toString();
                      final avatar = (row['avatar_url'] ?? '').toString();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: navy,
                          foregroundColor: gold,
                          backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                          child: avatar.isEmpty ? Text(name.isEmpty ? '?' : name.characters.first) : null,
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)),
                        subtitle: Text(role),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: uid.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => PublicProfessionalProfileScreen(person: NetworkPerson(
                            name, role, (row['institution'] ?? '').toString(),
                            (row['expertise'] ?? '').toString(), (row['location'] ?? '').toString(),
                            userId: uid, avatarUrl: avatar.isEmpty ? null : avatar,
                            badgeType: '',
                          )),
                        )),
                      );
                    },
                  ),
  );
}

class ProfileFollowersListScreen extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  const ProfileFollowersListScreen({super.key, required this.rows});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Followers')),
    body: rows.isEmpty ? const Center(child: Text('अभी कोई follower नहीं है।')) : ListView.separated(
      padding: const EdgeInsets.all(14), itemCount: rows.length, separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final row = rows[index];
        final name = (row['full_name'] ?? 'Sanskrit Member').toString();
        final role = (row['headline'] ?? row['role'] ?? '').toString();
        final uid = (row['user_id'] ?? '').toString();
        final avatar = (row['avatar_url'] ?? '').toString();
        return ListTile(
          leading: CircleAvatar(backgroundColor: navy, foregroundColor: gold, backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar.isEmpty ? Text(name.isEmpty ? '?' : name.characters.first) : null),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, color: navy)), subtitle: Text(role), trailing: const Icon(Icons.chevron_right),
          onTap: uid.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: NetworkPerson(name, role, (row['institution'] ?? '').toString(), (row['about'] ?? '').toString(), (row['location'] ?? '').toString(), userId: uid, avatarUrl: avatar.isEmpty ? null : avatar, badgeType: '')))),
        );
      },
    ),
  );
}

class ProfessionalProfileScreen extends StatefulWidget {
  const ProfessionalProfileScreen({super.key});
  @override State<ProfessionalProfileScreen> createState() => _ProfessionalProfileScreenState();
}
class _ProfessionalProfileScreenState extends State<ProfessionalProfileScreen> {
  String? _profileEmail;
  bool _profileLoading = false;
  bool _profileSaving = false;
  String? _avatarUrl;
  String? _coverUrl;
  String _designationBadge = '';
  String _profileRole = '';
  String _followersVisibility = 'everyone';
  String _connectionsVisibility = 'everyone';
  int _followersCount = 0;
  int _connectionsCount = 0;
  int _postsCount = 0;
  bool _mediaUploading = false;
  bool _ownPostsLoading = false;
  List<Map<String, dynamic>> _ownPosts = [];

  Future<void> _loadOwnPosts() async {
    final user = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser : null;
    if (user == null) return;
    if (mounted) setState(() => _ownPostsLoading = true);
    try {
      final rows = await Supabase.instance.client.from('posts').select('id,body,post_type,media_urls,created_at,author_id').eq('author_id', user.id).eq('moderation_status','published').order('created_at', ascending:false).limit(100);
      if (mounted) setState(() => _ownPosts = List<Map<String,dynamic>>.from(rows));
    } catch (e) { debugPrint('Own posts load failed: $e'); }
    finally { if (mounted) setState(() => _ownPostsLoading = false); }
  }

  Future<void> _refreshProfileStats() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final client = Supabase.instance.client;
      final stats = await client.rpc('get_profile_network_stats', params: {
        'p_profile_id': user.id,
      });
      final row = stats is List && stats.isNotEmpty
          ? Map<String, dynamic>.from(stats.first as Map)
          : <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _followersCount = (row['followers_count'] as num?)?.toInt() ?? 0;
        _connectionsCount = (row['connections_count'] as num?)?.toInt() ?? 0;
        _postsCount = (row['posts_count'] as num?)?.toInt() ?? 0;
      });
    } catch (e) {
      debugPrint('Profile stats load error: $e');
    }
  }

  Future<void> _pickProfileImage({required bool cover}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo upload ke liye pehle login karein.')),
      );
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: navy),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: navy),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: cover ? 1800 : 1200,
    );
    if (file == null) return;
    setState(() => _mediaUploading = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last.toLowerCase();
      final safeExt = ['jpg', 'jpeg', 'png', 'webp'].contains(ext) ? ext : 'jpg';
      final path = '${user.id}/${cover ? 'cover' : 'avatar'}_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
      final client = Supabase.instance.client;
      await client.storage.from('avatars').uploadBinary(
        path, bytes,
        fileOptions: FileOptions(
          upsert: true,
          contentType: safeExt == 'png' ? 'image/png' : (safeExt == 'webp' ? 'image/webp' : 'image/jpeg'),
        ),
      );
      final url = client.storage.from('avatars').getPublicUrl(path);
      await client.from('profiles').update({
        (cover ? 'cover_url' : 'avatar_url'): url,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
      if (!mounted) return;
      setState(() {
        if (cover) { _coverUrl = url; } else { _avatarUrl = url; }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cover ? 'Cover photo save ho gayi.' : 'Profile photo save ho gayi.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo upload nahi hui: $e')),
      );
    } finally {
      if (mounted) setState(() => _mediaUploading = false);
    }
  }

  Future<void> _shareMyProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile share karne ke liye login karein.')),
      );
      return;
    }
    // Keep profile sharing as readable text until a verified HTTPS App Link
    // and Android intent handling are configured. Unhandled custom schemes
    // were opening Chrome/search instead of the intended profile.
    await SharePlus.instance.share(ShareParams(
      text: 'Sanskrit Professional Network\n'
          '$name\n'
          '${headline.trim().isEmpty ? '' : '$headline\n'}'
          '${institution.trim().isEmpty ? '' : '$institution\n'}'
          'Profile ID: ${user.id}\n'
          'Find this profile in the app by searching the name: $name',
    ));
  }

  Future<void> _saveProfilePrivacy(String kind, String value) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final column = kind == 'followers' ? 'followers_visibility' : 'connections_visibility';
    try {
      await Supabase.instance.client.from('profiles').update({column: value})
        .eq('user_id', user.id);
      if (!mounted) return;
      setState(() {
        if (kind == 'followers') { _followersVisibility = value; }
        else { _connectionsVisibility = value; }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Privacy setting save nahi hui: $e')),
      );
    }
  }

  void _showProfilePrivacy() {
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) =>
      StatefulBuilder(builder: (ctx, setSheet) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const LocalizedText('Profile Count Privacy', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 12),
          _privacyDropdown('Followers count', _followersVisibility, (v) async {
            await _saveProfilePrivacy('followers', v);
            setSheet(() {});
          }),
          _privacyDropdown('Connections count', _connectionsVisibility, (v) async {
            await _saveProfilePrivacy('connections', v);
            setSheet(() {});
          }),
          const SizedBox(height: 10),
        ]),
      )));
  }

  Widget _privacyDropdown(String title, String value, ValueChanged<String> onChanged) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      Expanded(child: Text(title)),
      DropdownButton<String>(value: value, items: const [
        DropdownMenuItem(value: 'everyone', child: LocalizedText('Everyone')),
        DropdownMenuItem(value: 'connections', child: LocalizedText('Connections')),
        DropdownMenuItem(value: 'only_me', child: LocalizedText('Only me')),
      ], onChanged: (v) { if (v != null) onChanged(v); }),
    ]));

  @override
  void initState() {
    super.initState();
    _loadSupabaseProfile();
    _loadOwnPosts();
  }

  Future<void> _loadSupabaseProfile() async {
    if (!SupabaseConfig.isConfigured) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      if (mounted) setState(() => _profileLoading = true);

      final row = await Supabase.instance.client
          .from('profiles')
          .select('full_name,role,headline,institution,location,expertise,about,avatar_url,cover_url,followers_visibility,connections_visibility,skills,education,experience,publications,languages,certificates,video_portfolio,research_interests,achievements')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      final metadataName = user.userMetadata?['full_name']?.toString() ?? '';
      final emailName = user.email?.split('@').first ?? '';
      final savedName = (row?['full_name'] ?? '').toString().trim();

      setState(() {
        _profileEmail = user.email;
        _avatarUrl = row?['avatar_url']?.toString();
        _coverUrl = row?['cover_url']?.toString();
        _profileRole = row?['role']?.toString() ?? '';
        _designationBadge = '';
        _followersVisibility = (row?['followers_visibility'] ?? 'everyone').toString();
        _connectionsVisibility = (row?['connections_visibility'] ?? 'everyone').toString();
        if (savedName.isNotEmpty) {
          name = savedName;
        } else if (metadataName.trim().isNotEmpty) {
          name = metadataName.trim();
        } else if (emailName.isNotEmpty && name == 'आपका नाम') {
          name = emailName;
        }

        final savedHeadline = (row?['headline'] ?? '').toString();
        final savedInstitution = (row?['institution'] ?? '').toString();
        final savedLocation = (row?['location'] ?? '').toString();
        final savedAbout = (row?['about'] ?? '').toString();
        final savedExpertise = (row?['expertise'] ?? '').toString();

        if (_isRealPublicProfileValue(savedHeadline)) headline = savedHeadline;
        if (_isRealPublicProfileValue(savedInstitution)) institution = savedInstitution;
        if (_isRealPublicProfileValue(savedLocation)) location = savedLocation;
        if (_isRealPublicProfileValue(savedAbout)) about = savedAbout;
        specialization = _isRealPublicProfileValue(savedExpertise) ? savedExpertise : '';
        education..clear()..addAll((row?['education'] as List? ?? const []).map((e)=>e.toString()));
        experience..clear()..addAll((row?['experience'] as List? ?? const []).map((e)=>e.toString()));
        skills..clear()..addAll((row?['skills'] as List? ?? const []).map((e)=>e.toString()));
        publications..clear()..addAll((row?['publications'] as List? ?? const []).map((e)=>e.toString()));
        languages=(row?['languages']??'').toString();
        certificates..clear()..addAll((row?['certificates'] as List? ?? const []).map((e)=>e.toString()));
        videoPortfolio..clear()..addAll((row?['video_portfolio'] as List? ?? const []).map((e)=>e.toString()));
        interests..clear()..addAll((row?['research_interests'] as List? ?? const []).map((e)=>e.toString()));
        achievements..clear()..addAll((row?['achievements'] as List? ?? const []).map((e)=>e.toString()));

        profileData.name = name;
        profileData.headline = headline;
        _designationBadge = '';
        profileData.institution = institution;
        profileData.location = location;
        profileData.about = about;
      });
      await _refreshProfileStats();
    } catch (e) {
      debugPrint('Profile load error: $e');
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<bool> _saveSupabaseProfile({
    required String newName,
    required String newHeadline,
    required String newInstitution,
    required String newLocation,
    required String newAbout,
    required String newExpertise,
    required String newLanguages,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile save करने के लिए Supabase connection आवश्यक है। कोई बदलाव save नहीं हुआ।')),
      );
      return false;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile save करने के लिए login आवश्यक है। कोई बदलाव save नहीं हुआ।')),
      );
      return false;
    }

    setState(() => _profileSaving = true);
    try {
      final updated = await Supabase.instance.client
          .from('profiles')
          .update({
            'full_name': newName,
            'headline': _isRealPublicProfileValue(newHeadline) ? newHeadline : '',
            'institution': _isRealPublicProfileValue(newInstitution) ? newInstitution : '',
            'location': _isRealPublicProfileValue(newLocation) ? newLocation : '',
            'expertise': _isRealPublicProfileValue(newExpertise) ? newExpertise : '',
            'about': _isRealPublicProfileValue(newAbout) ? newAbout : '',
            'languages': newLanguages,
            'skills': skills, 'education': education, 'experience': experience,
            'publications': publications, 'certificates': certificates,
            'video_portfolio': videoPortfolio, 'research_interests': interests,
            'achievements': achievements,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', user.id)
          .select('user_id')
          .maybeSingle();

      if (updated == null) {
        throw Exception('Profile row nahi mili. Supabase profile trigger / RLS check karein.');
      }

      if (!mounted) return false;
      setState(() {
        name = newName;
        headline = _isRealPublicProfileValue(newHeadline) ? newHeadline : '';
        institution = _isRealPublicProfileValue(newInstitution) ? newInstitution : '';
        location = _isRealPublicProfileValue(newLocation) ? newLocation : '';
        about = _isRealPublicProfileValue(newAbout) ? newAbout : '';
        specialization = _isRealPublicProfileValue(newExpertise) ? newExpertise : '';
        profileData.name = name;
        profileData.headline = headline;
        _designationBadge = '';
        profileData.institution = institution;
        profileData.location = location;
        profileData.about = about;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LocalizedText('Profile Supabase mein save ho gayi.')),
      );
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile save nahi hui: $e')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _profileSaving = false);
    }
  }

  late final ProfessionalProfileData profileData = _repositoryList<ProfessionalProfileData>(
    AppRepositories.instance.profiles, [ProfessionalProfileData(
      id: 'current-user-profile',
      name: '',
      headline: '',
      institution: '',
      location: '',
      about: '',
      skills: const [],
      education: const [],
      experience: const [],
      publications: const [],
    )],
  ).first;
  late String name = profileData.name;
  late String headline = profileData.headline;
  late String institution = profileData.institution;
  late String about = profileData.about;
  String specialization = '';
  late String location = profileData.location;
  String languages = '';
  late final education = profileData.education;
  late final experience = profileData.experience;
  late final skills = profileData.skills;
  late final publications = profileData.publications;
  // V34.1.3: These optional portfolio collections are persisted in Supabase JSONB columns.
  final achievements = <String>[];
  final certificates = <String>[];
  final videoPortfolio = <String>[];
  final interests = <String>[];
  int get profileCompletion {
    final checks = [
      name.trim().isNotEmpty,
      headline.trim().isNotEmpty,
      institution.trim().isNotEmpty,
      about.trim().isNotEmpty,
      specialization.trim().isNotEmpty,
      location.trim().isNotEmpty,
      education.isNotEmpty,
      experience.isNotEmpty,
      skills.isNotEmpty,
      publications.isNotEmpty,
      certificates.isNotEmpty,
      videoPortfolio.isNotEmpty,
    ];
    return ((checks.where((v) => v).length / checks.length) * 100).round();
  }
  void _showEdit() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _ProfessionalProfileEditor(
      name: name, headline: headline, institution: institution, about: about,
      specialization: specialization, location: location, languages: languages,
      education: education, experience: experience, skills: skills,
      publications: publications, certificates: certificates,
      videoPortfolio: videoPortfolio, interests: interests, achievements: achievements,
      saving: _profileSaving,
      onSave: (values) async {
        final saved = await _saveSupabaseProfile(
          newName: values['name']!, newHeadline: values['headline']!,
          newInstitution: values['institution']!, newLocation: values['location']!,
          newAbout: values['about']!, newExpertise: values['specialization']!,
          newLanguages: values['languages']!,
        );
        if (saved && mounted) setState(() {
          specialization = _isRealPublicProfileValue(values['specialization']) ? values['specialization']! : '';
          languages = values['languages']!;
        });
        return saved;
      },
      onPortfolioChanged: _persistPortfolio,
    )));
  }
  Future<void> _persistPortfolio() async {
    final user=SupabaseConfig.isConfigured?Supabase.instance.client.auth.currentUser:null;
    if(user==null)return;
    try { await Supabase.instance.client.from('profiles').update({
      'education':education,'experience':experience,'skills':skills,'publications':publications,
      'certificates':certificates,'video_portfolio':videoPortfolio,'research_interests':interests,
      'achievements':achievements,'languages':languages,'updated_at':DateTime.now().toUtc().toIso8601String(),
    }).eq('user_id',user.id); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Portfolio save nahi hua: $e'))); }
  }
  void _showVideoPreview(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || !['http', 'https'].contains(uri.scheme)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('वीडियो लिंक सही नहीं है।')),
      );
      return;
    }
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => FullscreenVideoScreen(url: uri.toString()),
    ));
  }
  void _showAvatarPreview(String displayName) {
    showDialog(context: context, builder: (ctx) => Dialog(backgroundColor: Colors.black, insetPadding: const EdgeInsets.all(18), child: Stack(children: [
      InteractiveViewer(child: _avatarUrl != null && _avatarUrl!.isNotEmpty ? Image.network(_avatarUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.person, color: gold, size: 100)) : Center(child: Text(displayName.isEmpty ? '?' : displayName.substring(0, 1), style: const TextStyle(fontSize: 90, color: gold)))),
      Positioned(right: 0, top: 0, child: IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white))),
    ])));
  }

  void _showCoverPreview() {
    if (_coverUrl == null || _coverUrl!.isEmpty) return;
    showDialog(context: context, builder: (ctx) => Dialog(backgroundColor: Colors.black, insetPadding: const EdgeInsets.all(12), child: Stack(children: [
      InteractiveViewer(child: Image.network(_coverUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Center(child: Text('Cover photo load nahi hui', style: TextStyle(color: Colors.white))))),
      Positioned(right: 0, top: 0, child: IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white))),
    ])));
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: IconButton(tooltip: tr('Menu'), onPressed: () => mainNavigationScaffoldKey.currentState?.openDrawer(), icon: const Icon(Icons.menu)),
      title: LocalizedText('My Profile', style: TextStyle(fontWeight: FontWeight.bold)),
      actions: [IconButton(tooltip: tr('Share Profile'), onPressed: _shareMyProfile, icon: const Icon(Icons.share_outlined))]),
    body: ListView(children: [
      if (_mediaUploading) const LinearProgressIndicator(color: gold, minHeight: 3),
      SizedBox(
        height: 187,
        child: Stack(clipBehavior: Clip.none, children: [
        GestureDetector(
          onTap: _showCoverPreview,
          child: Container(
            height: 145,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [navy, blue]),
              image: _coverUrl == null ? null : DecorationImage(image: NetworkImage(_coverUrl!), fit: BoxFit.cover),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            alignment: Alignment.topRight,
            padding: const EdgeInsets.all(12),
            child: IconButton(onPressed: _mediaUploading ? null : () => _pickProfileImage(cover: true), icon: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 22)),
          ),
        ),
        Positioned(
          left: 20, bottom: 0,
          child: GestureDetector(
            onTap: () => _showAvatarPreview(name),
            onLongPress: _mediaUploading ? null : () => _pickProfileImage(cover: false),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: gold,
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: Colors.white,
                    backgroundImage: _avatarUrl == null || _avatarUrl!.isEmpty
                        ? null
                        : NetworkImage(_avatarUrl!),
                    child: _avatarUrl == null || _avatarUrl!.isEmpty
                        ? const Icon(Icons.add_a_photo_outlined, size: 34, color: navy)
                        : null,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Material(
                    color: gold,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _mediaUploading ? null : () => _pickProfileImage(cover: false),
                      child: const Padding(
                        padding: EdgeInsets.all(7),
                        child: Icon(Icons.camera_alt, size: 16, color: navy),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ])),
      SizedBox(height: 10),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Flexible(child: Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy))), if (_designationBadge.isNotEmpty) ...[const SizedBox(width: 8), VerifiedBadge(type: _designationBadge)]]),
        if (headline.trim().isNotEmpty) ...[
          SizedBox(height: 4),
          Text(headline.trim(), style: const TextStyle(fontSize: 14, color: Colors.black87)),
        ],
        if (interests.isNotEmpty) ...[
          const SizedBox(height: 5),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.interests_outlined, size: 15, color: Colors.black54),
            const SizedBox(width: 4),
            Expanded(child: Text(interests.join(' • '), style: const TextStyle(color: Colors.black54, fontSize: 13))),
          ]),
        ],
        if (location.trim().isNotEmpty) ...[
          SizedBox(height: 5),
          Row(children: [
            const Icon(Icons.location_on_outlined, size: 15, color: Colors.black54),
            SizedBox(width: 3),
            Text(location.trim(), style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
        ],
        if (_profileEmail != null && _profileEmail!.isNotEmpty) ...[
          SizedBox(height: 5),
          Row(children: [
            const Icon(Icons.email_outlined, size: 14, color: Colors.black54),
            SizedBox(width: 5),
            Expanded(child: Text(_profileEmail!, style: const TextStyle(color: Colors.black54, fontSize: 12))),
          ]),
        ],
        if (_profileLoading) ...[
          SizedBox(height: 8),
          LinearProgressIndicator(minHeight: 2, color: gold, backgroundColor: gold.withOpacity(.15)),
        ],
        SizedBox(height: 13),
        SizedBox(height: 15),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: _showEdit, icon: const Icon(Icons.edit, size: 17), label: LocalizedText('Edit Profile'))),
          SizedBox(width: 10), OutlinedButton(onPressed: _shareMyProfile, child: LocalizedText('Share')),
        ]),
        SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: LocalizedText('Profile Strength', style: TextStyle(fontWeight: FontWeight.bold, color: navy))), LocalizedText('$profileCompletion%', style: const TextStyle(fontWeight: FontWeight.bold, color: blue))]),
          SizedBox(height: 9), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: profileCompletion / 100, minHeight: 8, backgroundColor: gold.withOpacity(.18), color: blue)),
          SizedBox(height: 7), LocalizedText('अपनी शिक्षा, कौशल, प्रमाणपत्र और portfolio जोड़कर profile पूरी करें।', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ])),
        SizedBox(height: 15),
        Row(children: [
          _stat('$_connectionsCount', 'Connections', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionsScreen(initialTab: 1)))),
          const SizedBox(width: 28),
          _stat('$_followersCount', 'Followers', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionsScreen(initialTab: 2)))),
          const SizedBox(width: 28),
          _stat('$_postsCount', 'Posts', onTap: () {
            final uid = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser?.id : null;
            if (uid == null) return;
            Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfessionalProfileScreen(person: NetworkPerson(
              name, headline, institution, about, location, userId: uid, avatarUrl: _avatarUrl, coverUrl: _coverUrl,
            ))));
          }),
          const Spacer(),
          IconButton(tooltip: 'Count privacy', onPressed: _showProfilePrivacy, icon: const Icon(Icons.lock_outline, color: navy)),
        ]),
        const SizedBox(height: 14),
        const LocalizedText('My Posts & Updates', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
        if (_ownPostsLoading) const LinearProgressIndicator(minHeight: 2),
        if (!_ownPostsLoading && _ownPosts.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LocalizedText('आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।', style: TextStyle(color: Colors.black54))),
        ..._ownPosts.map((post) => _OwnProfilePostCard(
          post: post,
          authorName: name,
          avatarUrl: _avatarUrl,
        )),
        if (videoPortfolio.isNotEmpty) ...[
          _section(
            tr('Video Portfolio'),
            Icons.video_library_outlined,
            Column(
              children: videoPortfolio.where((url) => url.trim().isNotEmpty).map((url) =>
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: InkWell(
                    onTap: () => _showVideoPreview(url),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: gold.withOpacity(.55)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.play_circle_fill, color: navy, size: 32),
                        const SizedBox(width: 10),
                        Expanded(child: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis)),
                        const Icon(Icons.open_in_full, color: navy, size: 18),
                      ]),
                    ),
                  ),
                ),
              ).toList(),
            ),
          ),
        ],
        if (about.trim().isNotEmpty && !about.trim().startsWith('अपने बारे में, संस्कृत के क्षेत्र में रुचि')) ...[
          const SizedBox(height: 12),
          _section(tr('परिचय | About'), Icons.info_outline, Text(about, style: const TextStyle(height: 1.45))),
        ],
        if (specialization.trim().isNotEmpty) ...[
          _section(tr('विशेषज्ञता | Specialization'), Icons.workspace_premium_outlined, Text(specialization, style: const TextStyle(height: 1.4))),
        ],
        const SizedBox(height: 12),
        SizedBox(height: 24),
      ])),
    ]),
  );
  Widget _stat(String value, String label, {VoidCallback? onTap}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
        Text(tr(label), style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ])),
  );
  Widget _itemList(List<String> items) => Column(crossAxisAlignment: CrossAxisAlignment.start,
    children: items.map((e) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.check_circle_outline, size: 17, color: blue), SizedBox(width: 7), Expanded(child: Text(e)),
    ]))).toList());
  Widget _section(String title, IconData icon, Widget content, {VoidCallback? onAdd}) => Container(
    width: double.infinity, margin: const EdgeInsets.only(top: 13), padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: blue), SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy))),
        if (onAdd != null) IconButton(onPressed: onAdd, icon: const Icon(Icons.add_circle_outline, color: blue), visualDensity: VisualDensity.compact)]),
      SizedBox(height: 5), content,
    ]),
  );
}
// V34.1.3: Full-screen editor. Core identity/media stay on My Profile;
// optional academic and portfolio sections are managed here and persisted.
class _ProfessionalProfileEditor extends StatefulWidget {
  final String name, headline, institution, about, specialization, location, languages;
  final List<String> education, experience, skills, publications, certificates, videoPortfolio, interests, achievements;
  final bool saving;
  final Future<bool> Function(Map<String,String>) onSave;
  final Future<void> Function() onPortfolioChanged;
  const _ProfessionalProfileEditor({required this.name, required this.headline,
    required this.institution, required this.about, required this.specialization,
    required this.location, required this.languages, required this.education,
    required this.experience, required this.skills, required this.publications,
    required this.certificates, required this.videoPortfolio, required this.interests,
    required this.achievements, required this.saving, required this.onSave,
    required this.onPortfolioChanged});
  @override State<_ProfessionalProfileEditor> createState() => _ProfessionalProfileEditorState();
}
class _ProfessionalProfileEditorState extends State<_ProfessionalProfileEditor> {
  late final n=TextEditingController(text:widget.name), h=TextEditingController(text:widget.headline),
    i=TextEditingController(text:widget.institution), a=TextEditingController(text:widget.about),
    sp=TextEditingController(text:widget.specialization), loc=TextEditingController(text:widget.location),
    lang=TextEditingController(text:widget.languages);
  late final Map<String,List<String>> lists={
    'Education | शिक्षा': List<String>.from(widget.education),
    'Experience | अनुभव': List<String>.from(widget.experience),
    'Skills | कौशल': List<String>.from(widget.skills),
    'Publications | प्रकाशन': List<String>.from(widget.publications),
    'Certificates | प्रमाणपत्र': List<String>.from(widget.certificates),
    'Video Portfolio | वीडियो पोर्टफोलियो': List<String>.from(widget.videoPortfolio),
    'Research Interests | शोध रुचियाँ': List<String>.from(widget.interests),
    'Achievements | उपलब्धियाँ': List<String>.from(widget.achievements),
  };
  bool saving=false;
  @override void dispose(){ n.dispose();h.dispose();i.dispose();a.dispose();sp.dispose();loc.dispose();lang.dispose();super.dispose(); }
  Future<void> _add(String title) async {
    final c=TextEditingController();
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:LocalizedText(title),content:TextField(controller:c,autofocus:true,maxLines:3,decoration:const InputDecoration(hintText:'विवरण लिखें...')),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:const LocalizedText('Cancel')),
      FilledButton(onPressed:(){final v=c.text.trim();if(v.isNotEmpty)setState(()=>lists[title]!.add(v));Navigator.pop(ctx);},child:const LocalizedText('Add')),
    ])); c.dispose();
  }
  Widget _listEditor(String title, IconData icon)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(13),border:Border.all(color:Colors.black12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Icon(icon,color:blue),const SizedBox(width:8),Expanded(child:LocalizedText(title,style:const TextStyle(fontWeight:FontWeight.bold,color:navy))),IconButton(tooltip:'Add',onPressed:()=>_add(title),icon:const Icon(Icons.add_circle_outline,color:blue))]),
    if(lists[title]!.isEmpty) const Padding(padding:EdgeInsets.only(left:32,bottom:5),child:Text('अभी कोई विवरण नहीं जोड़ा गया।',style:TextStyle(color:Colors.black45,fontSize:12))),
    ...List.generate(lists[title]!.length,(index)=>ListTile(dense:true,contentPadding:const EdgeInsets.only(left:28),title:Text(lists[title]![index]),trailing:IconButton(icon:const Icon(Icons.close,size:18,color:Colors.black45),onPressed:()=>setState(()=>lists[title]!.removeAt(index))))),
  ]));
  Future<void> _save() async {
    setState(()=>saving=true);
    // Keep editor collections synchronized with the profile's existing list references.
    widget.education..clear()..addAll(lists['Education | शिक्षा']!);
    widget.experience..clear()..addAll(lists['Experience | अनुभव']!);
    widget.skills..clear()..addAll(lists['Skills | कौशल']!);
    widget.publications..clear()..addAll(lists['Publications | प्रकाशन']!);
    widget.certificates..clear()..addAll(lists['Certificates | प्रमाणपत्र']!);
    widget.videoPortfolio..clear()..addAll(lists['Video Portfolio | वीडियो पोर्टफोलियो']!);
    widget.interests..clear()..addAll(lists['Research Interests | शोध रुचियाँ']!);
    widget.achievements..clear()..addAll(lists['Achievements | उपलब्धियाँ']!);
    final saved = await widget.onSave({'name':n.text.trim(),'headline':h.text.trim(),'institution':i.text.trim(),'about':a.text.trim(),'specialization':sp.text.trim(),'location':loc.text.trim(),'languages':lang.text.trim()});
    if (saved) {
      await widget.onPortfolioChanged();
      if (mounted) Navigator.pop(context);
    }
    if (mounted) setState(()=>saving=false);
  }
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:cream,appBar:AppBar(backgroundColor:cream,foregroundColor:navy,title:LocalizedText('Edit Professional Profile',style:TextStyle(fontWeight:FontWeight.bold)),),body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(16,8,16,24),children:[
    LocalizedText('Basic Profile Information',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:navy)),
    const SizedBox(height:8),
    TextField(controller:n,decoration:InputDecoration(labelText:tr('पूरा नाम'))),
    TextField(controller:h,decoration:InputDecoration(labelText:tr('Professional Headline'))),
    TextField(controller:i,decoration:InputDecoration(labelText:tr('University / Institution'))),
    TextField(controller:loc,decoration:InputDecoration(labelText:tr('City / Location'))),
    TextField(controller:a,maxLines:4,decoration:InputDecoration(labelText:tr('About / परिचय'),alignLabelWithHint:true,hintText:tr('अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।'))),
    TextField(controller:sp,decoration:InputDecoration(labelText:tr('Sanskrit Specialization / विशेषज्ञता'))),
    TextField(controller:lang,decoration:InputDecoration(labelText:tr('Languages'))),
    const SizedBox(height:20),LocalizedText('Professional & Academic Details',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:navy)),
    const SizedBox(height:4),LocalizedText('सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक रिकॉर्ड जोड़ सकते हैं।',style:TextStyle(color:Colors.black54,fontSize:12)),
    const SizedBox(height:10),
    _listEditor('Education | शिक्षा',Icons.school_outlined),_listEditor('Experience | अनुभव',Icons.work_outline),
    _listEditor('Skills | कौशल',Icons.auto_awesome_outlined),_listEditor('Publications | प्रकाशन',Icons.menu_book_outlined),
    _listEditor('Certificates | प्रमाणपत्र',Icons.workspace_premium_outlined),_listEditor('Video Portfolio | वीडियो पोर्टफोलियो',Icons.video_library_outlined),
    _listEditor('Research Interests | शोध रुचियाँ',Icons.lightbulb_outline),_listEditor('Achievements | उपलब्धियाँ',Icons.emoji_events_outlined),
    const SizedBox(height:8),SizedBox(width:double.infinity,height:48,child:FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:navy),onPressed:saving?null:_save,icon:saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.save_outlined),label:LocalizedText(saving?'Saving...':'Save Profile & Details'))),
  ])));
}

// -----------------------------------------------------------------------------
// V26: Privacy & Security + Help Center
// Support messages and preferences are in-memory until Supabase repositories,
// authentication, storage, realtime and RLS policies are connected.
// -----------------------------------------------------------------------------
class SupportMessage {
  final String id;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? attachmentPath;
  final String? attachmentName;
  SupportMessage({required this.id, required this.senderId, required this.body,
    required this.createdAt, this.attachmentPath, this.attachmentName});
  bool isMine(String uid) => senderId == uid;
}


// V33.1: Official communication is deliberately separate from personal chat and support tickets.
class OfficialMessagesScreen extends StatefulWidget {
  const OfficialMessagesScreen({super.key});
  @override State<OfficialMessagesScreen> createState() => _OfficialMessagesScreenState();
}
class _OfficialMessagesScreenState extends State<OfficialMessagesScreen> {
  bool loading = true;
  String? error;
  List<Map<String,dynamic>> items = []; bool promoOptIn = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      setState(() { loading = false; error = 'कृपया लॉगिन करें और Supabase कनेक्शन जाँचें।'; }); return;
    }
    try {
      final client = Supabase.instance.client;
      final rows = await client.rpc('get_my_official_messages');
      final optIn = await client.rpc('get_my_promotional_opt_in');
      if (!mounted) return;
      setState(() { items = List<Map<String,dynamic>>.from(rows as List); promoOptIn = optIn == true; loading = false; error = null; });
    } catch (e) { if (mounted) setState(() { loading = false; error = 'Official messages लोड नहीं हुए: $e'; }); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Official Messages'), backgroundColor: navy, foregroundColor: gold, actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
    backgroundColor: cream,
    body: loading ? const Center(child: CircularProgressIndicator()) : error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!, textAlign: TextAlign.center))) : RefreshIndicator(onRefresh: _load, child: ListView(children: [
      SwitchListTile(value: promoOptIn, title: const Text('Promotional messages'), subtitle: const Text('Sponsored offers पाने या बंद करने का विकल्प'), activeColor: navy, onChanged: (v) async { try { await Supabase.instance.client.rpc('set_my_promotional_opt_in', params: {'p_opt_in': v}); if (mounted) setState(() => promoOptIn = v); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Preference update failed: $e'))); } }),
      if (items.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: LocalizedText('अभी कोई Official Message नहीं है।'))),
      ...List.generate(items.length, (i) {
      final m = items[i]; final category = (m['category'] ?? 'official').toString();
      final sponsored = category == 'promotion';
      final read = m['read_at'] != null;
      final stamp = DateTime.tryParse('${m['created_at'] ?? ''}')?.toLocal();
      return Card(color: Colors.white, margin: const EdgeInsets.fromLTRB(14, 5, 14, 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: sponsored ? Colors.orange.shade100 : gold.withOpacity(.22), borderRadius: BorderRadius.circular(20)), child: Text(sponsored ? 'SPONSORED' : 'OFFICIAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: sponsored ? Colors.deepOrange : navy))), const Spacer(), if (!read) const Icon(Icons.circle, size: 9, color: Colors.green), const SizedBox(width: 5), Text(read ? 'पढ़ा गया' : 'नया', style: const TextStyle(fontSize: 11, color: Colors.black54))]),
        const SizedBox(height: 10), Text('${m['title'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)), const SizedBox(height: 7), Text('${m['body'] ?? ''}', style: const TextStyle(height: 1.45)),
        if ((m['cta_label'] ?? '').toString().isNotEmpty && (m['cta_url'] ?? '').toString().isNotEmpty) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () async { final u = Uri.tryParse(m['cta_url'].toString()); if (u != null) await launchUrl(u, mode: LaunchMode.externalApplication); }, icon: const Icon(Icons.open_in_new), label: Text(m['cta_label'].toString()))),
        const SizedBox(height: 5), Text(stamp == null ? '' : stamp.toString(), style: const TextStyle(fontSize: 11, color: Colors.black45)),
      ])));
      }),
    ])),
  );
}

class OfficialCommunicationAdminScreen extends StatefulWidget {
  const OfficialCommunicationAdminScreen({super.key});
  @override State<OfficialCommunicationAdminScreen> createState() => _OfficialCommunicationAdminScreenState();
}
class _OfficialCommunicationAdminScreenState extends State<OfficialCommunicationAdminScreen> {
  final title = TextEditingController(); final body = TextEditingController(); final ctaLabel = TextEditingController(); final ctaUrl = TextEditingController();
  String category = 'official', audience = 'all'; bool busy = false, loading = true;
  List<Map<String,dynamic>> people = []; List<Map<String,dynamic>> history = []; final Set<String> selected = {}; String? error;
  @override void initState() { super.initState(); _loadPeople(); _loadHistory(); }
  Future<void> _loadHistory() async { try { final rows = await Supabase.instance.client.rpc('admin_get_official_message_history'); if (mounted) setState(() => history = List<Map<String,dynamic>>.from(rows as List)); } catch (_) {} }
  @override void dispose() { title.dispose(); body.dispose(); ctaLabel.dispose(); ctaUrl.dispose(); super.dispose(); }
  Future<void> _loadPeople() async {
    try { final rows = await Supabase.instance.client.from('profiles').select('user_id,full_name,headline').order('full_name').limit(1000); if (mounted) setState(() { people = List<Map<String,dynamic>>.from(rows); loading = false; }); }
    catch (e) { if (mounted) setState(() { loading = false; error = '$e'; }); }
  }
  Future<void> _send() async {
    if (title.text.trim().isEmpty || body.text.trim().isEmpty) { setState(() => error = 'Title और message दोनों भरें।'); return; }
    if ((audience == 'selected' || audience == 'individual') && selected.isEmpty) { setState(() => error = 'कम-से-कम एक recipient चुनें।'); return; }
    if (audience == 'individual' && selected.length != 1) { setState(() => error = 'Individual message के लिए केवल एक user चुनें।'); return; }
    setState(() { busy = true; error = null; });
    try {
      final id = await Supabase.instance.client.rpc('admin_send_official_message', params: {
        'p_title': title.text.trim(), 'p_body': body.text.trim(), 'p_category': category,
        'p_audience': audience == 'all' ? 'all' : 'selected', 'p_user_ids': audience == 'all' ? <String>[] : selected.toList(),
        'p_cta_label': ctaLabel.text.trim().isEmpty ? null : ctaLabel.text.trim(),
        'p_cta_url': ctaUrl.text.trim().isEmpty ? null : ctaUrl.text.trim(),
      });
      if (!mounted) return;
      title.clear(); body.clear(); ctaLabel.clear(); ctaUrl.clear(); selected.clear(); await _loadHistory();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message सफलतापूर्वक भेजा गया। ID: $id')));
    } catch (e) { if (mounted) setState(() => error = 'भेजा नहीं जा सका: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Official Communication Admin'), backgroundColor: navy, foregroundColor: gold), backgroundColor: cream,
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('यह सुविधा केवल अधिकृत Admin के लिए है। Server पर is_app_admin() से अनुमति जाँची जाती है।', style: TextStyle(color: navy, fontSize: 12)), const SizedBox(height: 12),
      TextField(controller: title, decoration: const InputDecoration(labelText: 'Message title', border: OutlineInputBorder())), const SizedBox(height: 12),
      TextField(controller: body, minLines: 4, maxLines: 8, decoration: const InputDecoration(labelText: 'Message details', border: OutlineInputBorder())), const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()), items: const [DropdownMenuItem(value:'official',child:Text('Official Notice')),DropdownMenuItem(value:'guidance',child:Text('App Usage Guidance')),DropdownMenuItem(value:'engagement',child:Text('Engagement Campaign')),DropdownMenuItem(value:'promotion',child:Text('Sponsored / Promotion'))], onChanged: (v) => setState(() => category = v ?? 'official')),
      const SizedBox(height: 12), DropdownButtonFormField<String>(value: audience, decoration: const InputDecoration(labelText: 'Audience', border: OutlineInputBorder()), items: const [DropdownMenuItem(value:'all',child:Text('All users')),DropdownMenuItem(value:'selected',child:Text('Selected users')),DropdownMenuItem(value:'individual',child:Text('One individual user'))], onChanged: (v) => setState(() => audience = v ?? 'all')),
      if (audience == 'selected' || audience == 'individual') ...[
        const SizedBox(height: 10), Text('Users चुनें (${selected.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
        if (loading) const Center(child: CircularProgressIndicator()) else SizedBox(height: 240, child: ListView.builder(itemCount: people.length, itemBuilder: (context, i) { final p = people[i]; final id = p['user_id'].toString(); return CheckboxListTile(dense: true, value: selected.contains(id), title: Text((p['full_name'] ?? 'Unnamed').toString()), subtitle: Text((p['headline'] ?? '').toString()), onChanged: (v) => setState(() { if (v == true) selected.add(id); else selected.remove(id); })); })),
      ],
      const SizedBox(height: 12), TextField(controller: ctaLabel, decoration: const InputDecoration(labelText: 'Optional button label', border: OutlineInputBorder())), const SizedBox(height: 10), TextField(controller: ctaUrl, decoration: const InputDecoration(labelText: 'Optional HTTPS link', border: OutlineInputBorder())),
      if (category == 'promotion') const Padding(padding: EdgeInsets.only(top: 10), child: Text('Sponsored messages पर SPONSORED label दिखेगा। केवल opt-in recipients को भेजा जाएगा।', style: TextStyle(color: Colors.deepOrange, fontSize: 12))),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))), const SizedBox(height: 16),
      FilledButton.icon(onPressed: busy ? null : _send, icon: busy ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.send), label: const Text('Send Official Message'), style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: gold, padding: const EdgeInsets.all(15))),
      const SizedBox(height: 24), const Text('Recent message history', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      ...history.map((h) => Card(child: ListTile(title: Text((h['title'] ?? '').toString()), subtitle: Text('${h['category']} • ${h['read_count']}/${h['recipient_count']} read'), trailing: Text((h['created_at'] ?? '').toString().split('T').first)))),
    ]),
  );
}

class HelpCenterScreen extends StatefulWidget {
  final String? initialCategory;
  const HelpCenterScreen({super.key, this.initialCategory});
  @override State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  static const categories = ['Account / Login', 'Profile', 'Jobs & Career', 'Messages / Chat', 'Report / Safety', 'Technical Issue'];
  List<Map<String, dynamic>> tickets = [];
  bool loading = true;
  String? loadError;

  @override void initState() { super.initState(); _loadTickets(); }

  Future<void> _loadTickets() async {
    final user = SupabaseConfig.isConfigured ? Supabase.instance.client.auth.currentUser : null;
    if (user == null) { if (mounted) setState(() => loading = false); return; }
    try {
      final rows = await Supabase.instance.client.from('support_tickets')
          .select('id,subject,status,created_at,updated_at')
          .eq('user_id', user.id).order('updated_at', ascending: false).limit(30);
      if (mounted) setState(() { tickets = List<Map<String, dynamic>>.from(rows); loading = false; loadError = null; });
    } catch (e) {
      if (mounted) setState(() { loading = false; loadError = '$e'; });
    }
  }

  void _openTicket({String? id, String? category}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(ticketId: id, initialCategory: category)))
      .then((_) => _loadTickets());
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Help Center | सहायता केंद्र'), actions: [IconButton(onPressed: _loadTickets, icon: const Icon(Icons.refresh))]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.support_agent, color: gold, size: 38), const SizedBox(height: 10),
        const LocalizedText('How can we help you?', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
        const LocalizedText('हमारी सहायता टीम से सीधे संपर्क करें।', style: TextStyle(color: Colors.white70)),
      ])),
      const SizedBox(height: 16),
      Card(child: ListTile(leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.admin_panel_settings, color: gold)),
        title: const LocalizedText('Chat with Admin', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const LocalizedText('नई सहायता रिक्वेस्ट या शिकायत भेजें'), trailing: const Icon(Icons.arrow_forward_ios, size: 17),
        onTap: () => _openTicket(category: widget.initialCategory ?? 'General Help'))),
      const SizedBox(height: 18),
      const LocalizedText('My Support Tickets', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: navy)),
      if (loading) const LinearProgressIndicator(minHeight: 2),
      if (loadError != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Tickets load nahi hue: $loadError', style: const TextStyle(color: Colors.red, fontSize: 12))),
      if (!loading && tickets.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LocalizedText('अभी कोई सहायता टिकट नहीं है। Chat with Admin से नया टिकट बनाएँ।', style: TextStyle(color: Colors.black54))),
      ...tickets.map((ticket) => Card(child: ListTile(
        leading: const Icon(Icons.confirmation_number_outlined, color: navy),
        title: Text(ticket['subject']?.toString() ?? 'Support request'),
        subtitle: Text('Ticket ${ticket['id']}\nStatus: ${ticket['status']}', maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _openTicket(id: ticket['id'].toString()),
      ))),
      const SizedBox(height: 16),
      const LocalizedText('Choose a support category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 8),
      ...categories.map((c) => Card(margin: const EdgeInsets.only(bottom: 7), child: ListTile(
        dense: true, leading: const Icon(Icons.help_outline, color: blue), title: LocalizedText(c), trailing: const Icon(Icons.chevron_right),
        onTap: () => _openTicket(category: c),
      ))),
      const SizedBox(height: 16),
      const LocalizedText('Frequently Asked Questions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy)),
      const ExpansionTile(title: LocalizedText('How can I update my profile?'), children: [Padding(padding: EdgeInsets.all(14), child: LocalizedText('Profile section खोलें, Edit Profile चुनें और बदलाव Save करें।'))]),
      const ExpansionTile(title: LocalizedText('How do I apply for a job?'), children: [Padding(padding: EdgeInsets.all(14), child: LocalizedText('Jobs section में नौकरी खोलें और Apply विकल्प चुनें।'))]),
      const ExpansionTile(title: LocalizedText('How do I report a member or post?'), children: [Padding(padding: EdgeInsets.all(14), child: LocalizedText('संबंधित पोस्ट या प्रोफ़ाइल से Report विकल्प चुनें अथवा Help Center में Report / Safety टिकट बनाएँ।'))]),
    ]),
  );
}

class SupportChatScreen extends StatefulWidget {
  final String? initialCategory;
  final String? ticketId;
  const SupportChatScreen({super.key, this.initialCategory, this.ticketId});
  @override State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <SupportMessage>[];
  RealtimeChannel? _channel;
  String? _ticketId;
  String _category = 'General Help';
  String _status = 'open';
  bool _loading = true;
  bool _sending = false;
  String? _error;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override void initState() { super.initState(); _category = widget.initialCategory ?? 'General Help'; _initializeTicket(); }
  @override void dispose() { if (_channel != null) _client.removeChannel(_channel!); _controller.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _initializeTicket() async {
    if (!SupabaseConfig.isConfigured) { if (mounted) setState(() { _loading = false; _error = 'Support chat के लिए backend connection आवश्यक है।'; }); return; }
    final uid = _uid;
    if (uid == null) { if (mounted) setState(() { _loading = false; _error = 'कृपया पहले Login करें।'; }); return; }
    try {
      Map<String, dynamic>? ticket;
      if (widget.ticketId != null) {
        ticket = await _client.from('support_tickets').select('id,subject,status,user_id')
            .eq('id', widget.ticketId!).eq('user_id', uid).maybeSingle();
      } else {
        final rows = await _client.from('support_tickets').select('id,subject,status,user_id')
            .eq('user_id', uid).eq('subject', _category).inFilter('status', ['open', 'in_progress']).order('updated_at', ascending: false).limit(1);
        if (rows.isNotEmpty) ticket = Map<String, dynamic>.from(rows.first);
      }
      if (ticket == null) {
        final created = await _client.from('support_tickets').insert({
          'user_id': uid, 'subject': _category, 'message': 'Support request created from Sanskrit Professional Network.',
        }).select('id,subject,status,user_id').single();
        ticket = Map<String, dynamic>.from(created);
      }
      _ticketId = ticket['id'].toString();
      _category = ticket['subject']?.toString() ?? _category;
      _status = ticket['status']?.toString() ?? 'open';
      await _loadMessages();
      _channel = _client.channel('support-ticket-$_ticketId')
        ..onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'support_messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'ticket_id', value: _ticketId),
          callback: (payload) => _addMessage(Map<String, dynamic>.from(payload.newRecord)))
        ..onPostgresChanges(event: PostgresChangeEvent.update, schema: 'public', table: 'support_tickets',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: _ticketId),
          callback: (payload) { if (mounted) setState(() => _status = payload.newRecord['status']?.toString() ?? _status); })
        ..subscribe();
      if (mounted) setState(() { _loading = false; _error = null; });
    } catch (e) { if (mounted) setState(() { _loading = false; _error = '$e'; }); }
  }

  Future<void> _loadMessages() async {
    if (_ticketId == null) return;
    final rows = await _client.from('support_messages')
        .select('id,sender_id,body,created_at,attachment_path,attachment_name')
        .eq('ticket_id', _ticketId!).order('created_at');
    _messages.clear();
    for (final row in rows) { _appendMessage(Map<String, dynamic>.from(row)); }
  }

  void _appendMessage(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null || _messages.any((m) => m.id == id)) return;
    _messages.add(SupportMessage(id: id, senderId: row['sender_id'].toString(), body: row['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      attachmentPath: row['attachment_path']?.toString(), attachmentName: row['attachment_name']?.toString()));
  }

  void _addMessage(Map<String, dynamic> row) {
    if (!mounted) return;
    setState(() => _appendMessage(row));
    WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut); });
  }

  Future<void> _send({String? attachmentPath, String? attachmentName}) async {
    final body = _controller.text.trim();
    final uid = _uid;
    if (_ticketId == null || uid == null || (body.isEmpty && attachmentPath == null) || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('support_messages').insert({
        'ticket_id': _ticketId, 'sender_id': uid, 'body': body,
        'attachment_path': attachmentPath, 'attachment_name': attachmentName,
      });
      await _client.from('support_tickets').update({'status': 'open', 'updated_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', _ticketId!).eq('user_id', uid);
      _controller.clear();
      if (mounted) setState(() => _status = 'open');
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message send nahi hua: $e'))); }
    finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _pickAttachment() async {
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.any, allowMultiple: false, withData: false);
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      if (file.path == null) throw Exception('File path nahi mila.');
      if (file.size > 20 * 1024 * 1024) throw Exception('Attachment 20 MB se chhota hona chahiye.');
      final uid = _uid; if (uid == null || _ticketId == null) return;
      setState(() => _sending = true);
      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path = '$uid/$_ticketId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await _client.storage.from('support-media').upload(path, io.File(file.path!), fileOptions: FileOptions(upsert: false));
      await _client.from('support_messages').insert({
        'ticket_id': _ticketId, 'sender_id': uid, 'body': _controller.text.trim(),
        'attachment_path': path, 'attachment_name': file.name,
      });
      await _client.from('support_tickets').update({'status': 'open', 'updated_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', _ticketId!).eq('user_id', uid);
      _controller.clear();
      if (mounted) setState(() => _status = 'open');
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Attachment upload nahi hua: $e'))); }
    finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _openAttachment(SupportMessage message) async {
    if (message.attachmentPath == null) return;
    try {
      final url = await _client.storage.from('support-media').createSignedUrl(message.attachmentPath!, 900);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Attachment open nahi hua: $e'))); }
  }

  Future<void> _changeStatus(String status) async {
    if (_ticketId == null || _uid == null) return;
    try {
      await _client.from('support_tickets').update({'status': status, 'updated_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', _ticketId!).eq('user_id', _uid!);
      if (mounted) setState(() => _status = status);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ticket status update nahi hua: $e'))); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Help Center Support'), actions: [
      PopupMenuButton<String>(onSelected: _changeStatus, itemBuilder: (_) => const [
        PopupMenuItem(value: 'closed', child: Text('Close ticket')),
        PopupMenuItem(value: 'open', child: LocalizedText('Reopen ticket')),
      ]),
    ]),
    body: Column(children: [
      Container(width: double.infinity, color: cream, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), child: Row(children: [
        const Icon(Icons.confirmation_number_outlined, color: navy), const SizedBox(width: 7),
        Expanded(child: Text('Ticket: ${_ticketId ?? 'Creating...'} • $_category', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
        Chip(label: Text(tr(_status == 'in_progress' ? 'In Progress' : _status[0].toUpperCase() + _status.substring(1))), visualDensity: VisualDensity.compact),
      ])),
      if (_loading) const Expanded(child: Center(child: CircularProgressIndicator()))
      else if (_error != null) Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center))))
      else Expanded(child: ListView.builder(controller: _scroll, padding: const EdgeInsets.all(13), itemCount: _messages.length,
        itemBuilder: (context, i) {
          final m = _messages[i]; final mine = m.isMine(_uid ?? '');
          return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
            constraints: const BoxConstraints(maxWidth: 310), margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: mine ? navy : Colors.white, borderRadius: BorderRadius.circular(14), border: mine ? null : Border.all(color: Colors.black12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!mine) const LocalizedText('Admin Support', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 11)),
              if (m.body.isNotEmpty) Text(m.body, style: TextStyle(color: mine ? Colors.white : navy)),
              if (m.attachmentName != null) InkWell(onTap: () => _openAttachment(m), child: Text('📎 ${m.attachmentName} • Open', style: TextStyle(color: mine ? Colors.white70 : blue, fontSize: 12))),
              const SizedBox(height: 4), Text('${m.createdAt.hour.toString().padLeft(2, '0')}:${m.createdAt.minute.toString().padLeft(2, '0')}', style: TextStyle(color: mine ? Colors.white60 : Colors.black45, fontSize: 10)),
            ]),
          ));
        })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(8, 6, 8, 8), child: Row(children: [
        IconButton(onPressed: _sending || _loading ? null : _pickAttachment, icon: const Icon(Icons.attach_file, color: blue)),
        Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4, decoration: InputDecoration(hintText: tr('Admin ko message likhein...'), filled: true, fillColor: Colors.grey.shade100, border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10)), onSubmitted: (_) => _send())),
        const SizedBox(width: 6), CircleAvatar(backgroundColor: navy, child: IconButton(onPressed: _sending ? null : _send, icon: _sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: gold)) : const Icon(Icons.send, color: gold, size: 19))),
      ]))),
    ]),
  );
}

class AdminSupportDashboardScreen extends StatefulWidget {
  const AdminSupportDashboardScreen({super.key});
  @override State<AdminSupportDashboardScreen> createState() => _AdminSupportDashboardScreenState();
}

class _AdminSupportDashboardScreenState extends State<AdminSupportDashboardScreen> {
  final _reply = TextEditingController();
  RealtimeChannel? _adminChannel;
  List<Map<String, dynamic>> _tickets = [];
  List<SupportMessage> _messages = [];
  Map<String, dynamic>? _selected;
  bool _loading = true;
  bool _isAdmin = false;
  bool _sending = false;
  String? _error;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override void initState() { super.initState(); _loadTickets(); }
  @override void dispose() { if (_adminChannel != null) _client.removeChannel(_adminChannel!); _reply.dispose(); super.dispose(); }

  Future<void> _loadTickets() async {
    try {
      if (!SupabaseConfig.isConfigured) throw Exception('Supabase backend configured nahi hai.');
      if (_uid == null) throw Exception('Login required.');
      final result = await _client.rpc('is_app_admin');
      if (result != true) { if (mounted) setState(() { _loading = false; _isAdmin = false; _error = 'यह स्क्रीन केवल अधिकृत Admin के लिए है।'; }); return; }
      final rows = await _client.from('support_tickets').select('id,user_id,subject,message,status,created_at,updated_at').order('updated_at', ascending: false).limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((r) => r['user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : List<Map<String, dynamic>>.from(await _client.from('profiles').select('user_id,full_name,avatar_url').inFilter('user_id', ids));
      final byId = {for (final p in profiles) p['user_id'].toString(): p};
      for (final ticket in list) { ticket['display_name'] = byId[ticket['user_id'].toString()]?['full_name'] ?? 'Member'; ticket['avatar_url'] = byId[ticket['user_id'].toString()]?['avatar_url']; }
      if (mounted) setState(() { _tickets = list; _loading = false; _isAdmin = true; _error = null; });
      if (_selected != null) {
        final fresh = list.where((t) => t['id'] == _selected!['id']).toList();
        if (fresh.isNotEmpty) await _selectTicket(fresh.first);
      }
    } catch (e) { if (mounted) setState(() { _loading = false; _error = '$e'; }); }
  }

  Future<void> _selectTicket(Map<String, dynamic> ticket) async {
    setState(() { _selected = ticket; _messages = []; });
    try {
      final rows = await _client.from('support_messages').select('id,sender_id,body,created_at,attachment_path,attachment_name').eq('ticket_id', ticket['id']).order('created_at');
      if (!mounted) return;
      setState(() { _messages = rows.map((r) => SupportMessage(id: r['id'].toString(), senderId: r['sender_id'].toString(), body: r['body']?.toString() ?? '', createdAt: DateTime.tryParse(r['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(), attachmentPath: r['attachment_path']?.toString(), attachmentName: r['attachment_name']?.toString())).toList(); });
      if (_adminChannel != null) await _client.removeChannel(_adminChannel!);
      _adminChannel = _client.channel('admin-support-${ticket['id']}')
        ..onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'support_messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'ticket_id', value: ticket['id'].toString()),
          callback: (payload) {
            final row = Map<String, dynamic>.from(payload.newRecord);
            final id = row['id']?.toString();
            if (id == null || _messages.any((m) => m.id == id) || !mounted) return;
            setState(() => _messages.add(SupportMessage(id: id, senderId: row['sender_id'].toString(), body: row['body']?.toString() ?? '', createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ?? DateTime.now(), attachmentPath: row['attachment_path']?.toString(), attachmentName: row['attachment_name']?.toString())));
          })
        ..subscribe();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ticket messages load nahi hue: $e'))); }
  }

  Future<void> _openAdminAttachment(SupportMessage message) async {
    if (message.attachmentPath == null) return;
    try {
      final url = await _client.storage.from('support-media').createSignedUrl(message.attachmentPath!, 900);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Attachment open nahi hua: $e'))); }
  }

  Future<void> _sendReply() async {
    final ticket = _selected; final body = _reply.text.trim();
    if (ticket == null || body.isEmpty || _uid == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('support_messages').insert({'ticket_id': ticket['id'], 'sender_id': _uid, 'body': body});
      await _client.from('support_tickets').update({'status': 'in_progress', 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', ticket['id']);
      _reply.clear();
      await _selectTicket(ticket);
      await _loadTickets();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reply send nahi hua: $e'))); }
    finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _setTicketStatus(String status) async {
    final ticket = _selected; if (ticket == null) return;
    try {
      await _client.from('support_tickets').update({'status': status, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', ticket['id']);
      await _loadTickets();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status update nahi hua: $e'))); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Admin Support Dashboard'), actions: [IconButton(onPressed: _loadTickets, icon: const Icon(Icons.refresh))]),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center))) :
      LayoutBuilder(builder: (context, constraints) {
        final ticketList = ListView.separated(padding: const EdgeInsets.all(8), itemCount: _tickets.length,
          separatorBuilder: (_, __) => const Divider(height: 1), itemBuilder: (_, i) {
            final t = _tickets[i]; final selected = _selected?['id'] == t['id'];
            return ListTile(selected: selected, leading: CircleAvatar(backgroundColor: navy, backgroundImage: t['avatar_url'] != null ? NetworkImage(t['avatar_url']) : null, child: t['avatar_url'] == null ? const Icon(Icons.person, color: gold) : null), title: Text('${t['display_name']}'), subtitle: Text('${t['subject']} • ${t['status']}'), onTap: () => _selectTicket(t));
          });
        final detail = _selected == null ? const Center(child: Text('बातचीत देखने के लिए कोई टिकट चुनें।')) : Column(children: [
          ListTile(leading: constraints.maxWidth < 650 ? IconButton(onPressed: () => setState(() => _selected = null), icon: const Icon(Icons.arrow_back)) : null,
            title: Text('${_selected!['subject']}'), subtitle: Text('Ticket ${_selected!['id']} • ${_selected!['display_name']}'),
            trailing: PopupMenuButton<String>(onSelected: _setTicketStatus, itemBuilder: (_) => const [PopupMenuItem(value: 'open', child: LocalizedText('Open')), PopupMenuItem(value: 'in_progress', child: LocalizedText('In Progress')), PopupMenuItem(value: 'resolved', child: LocalizedText('Resolved')), PopupMenuItem(value: 'closed', child: LocalizedText('Closed'))])),
          const Divider(height: 1),
          Expanded(child: ListView(padding: const EdgeInsets.all(12), children: _messages.map((m) => Align(alignment: m.isMine(_uid ?? '') ? Alignment.centerRight : Alignment.centerLeft, child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(11), constraints: const BoxConstraints(maxWidth: 330), decoration: BoxDecoration(color: m.isMine(_uid ?? '') ? navy : Colors.white, border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.body.isNotEmpty) Text(m.body, style: TextStyle(color: m.isMine(_uid ?? '') ? Colors.white : navy)),
            if (m.attachmentName != null) InkWell(onTap: () => _openAdminAttachment(m), child: Text('📎 ${m.attachmentName} • Open', style: TextStyle(color: m.isMine(_uid ?? '') ? Colors.white70 : blue, fontSize: 12))),
          ])))).toList())),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [Expanded(child: TextField(controller: _reply, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Admin reply...'))), IconButton(onPressed: _sending ? null : _sendReply, icon: const Icon(Icons.send, color: navy))]))),
        ]);
        if (constraints.maxWidth < 650) return _selected == null ? ticketList : detail;
        return Row(children: [SizedBox(width: 300, child: ticketList), const VerticalDivider(width: 1), Expanded(child: detail)]);
      }),
  );
}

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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scholar verification अभी live backend से जुड़ा नहीं है। कोई आवेदन जमा नहीं हुआ।')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: LocalizedText('Scholar Verification')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LocalizedText('Verified Scholar & Teacher', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            LocalizedText('अपनी academic identity verify कराने के लिए आवेदन करें। Badge केवल admin द्वारा documents review के बाद जारी होगा।', style: TextStyle(color: Colors.white70, height: 1.4)),
          ]),
        ),
        SizedBox(height: 14),
        LocalizedText('Verification Categories', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: [
          Chip(label: LocalizedText('Distinguished Authority')), Chip(label: LocalizedText('Verified Academic')),
          Chip(label: LocalizedText('Verified PhD Scholar')), Chip(label: LocalizedText('Student Scholar')),
        ]),
        SizedBox(height: 8),
        LocalizedText('Free application eligibility: Vice Chancellor, Pro Vice Chancellor, Director, Registrar और HOD. Professor/Teacher, PhD Scholar तथा Student Scholar के लिए subscription eligibility आवश्यक होगी. Subscription से badge automatic नहीं मिलेगा.', style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.4)),
        Divider(height: 28),
        LocalizedText('Apply for Verification', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 17)),
        SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: role, isExpanded: true, decoration: InputDecoration(labelText: tr('Current Designation / Category')),
          items: roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) => setState(() => role = v ?? roles.first),
        ),
        SizedBox(height: 10),
        _field(name, 'Full Name'), _field(institution, 'University / College / Institution'),
        _field(department, 'Department'), _field(qualification, 'Highest Qualification'),
        _field(experience, 'Teaching / Research Experience'),
        _field(email, 'Official Email', keyboard: TextInputType.emailAddress),
        if (!authorityRole)
          SwitchListTile(
            contentPadding: EdgeInsets.zero, value: subscriptionEligible,
            onChanged: null,
            title: LocalizedText('Subscription eligibility'),
            subtitle: LocalizedText('Subscription verification backend उपलब्ध होने पर जाँची जाएगी।'),
          ),
        OutlinedButton.icon(
          onPressed: () async {
            final c = TextEditingController(text: documentName);
            final v = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
              title: LocalizedText('Document Details'),
              content: TextField(controller: c, decoration: InputDecoration(labelText: tr('Document filename / type'), hintText: tr('ID Card / Appointment Letter / Certificate'))),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: LocalizedText('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: LocalizedText('Save'))],
            ));
            if (v != null && v.isNotEmpty) setState(() => documentName = v);
          },
          icon: const Icon(Icons.attach_file), label: Text(documentName.isEmpty ? 'Add ID Card / Appointment Letter / Certificate' : documentName),
        ),
        SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: navy),
          onPressed: submit, icon: const Icon(Icons.verified_user_outlined),
          label: LocalizedText('Submit Verification Application'),
        )),
        SizedBox(height: 22),
        LocalizedText('My Applications', style: TextStyle(color: navy, fontSize: 16, fontWeight: FontWeight.bold)),
        if (apps.isEmpty) Padding(padding: EdgeInsets.only(top: 8), child: LocalizedText('अभी कोई आवेदन नहीं है।')),
        ...apps.map((a) => Card(child: ListTile(
          leading: Icon(Icons.verified_user, color: VerifiedBadgeStyle.color(a.badgeType)),
          title: LocalizedText('${a.designation} • ${a.name}'),
          subtitle: LocalizedText('${a.id}\n${a.status}${a.adminNote.isEmpty ? '' : '\n${a.adminNote}'}'),
          isThreeLine: true,
        ))),
        SizedBox(height: 10),
        LocalizedText('Status flow: Not Applied → Application Submitted → Under Review → More Information Required → Approved / Rejected.', style: TextStyle(fontSize: 11, color: Colors.black54)),
        LocalizedText('Verification applications are temporarily unavailable until secure document upload, subscription validation and admin review are connected.', style: TextStyle(fontSize: 11, color: Colors.black54)),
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verification admin backend is not connected; no status was changed.')),
    );
  }
  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: LocalizedText('Verification Admin Dashboard')),
      body: apps.isEmpty
          ? Center(child: LocalizedText('अभी कोई verification application नहीं है।'))
          : ListView.builder(
              padding: const EdgeInsets.all(12), itemCount: apps.length,
              itemBuilder: (context, index) {
                final a = apps[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Expanded(child: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16))), Chip(label: Text(a.status))]),
                      LocalizedText('${a.designation} • ${a.institution}'),
                      LocalizedText('Department: ${a.department}'),
                      LocalizedText('Qualification: ${a.qualification} • Experience: ${a.experience}'),
                      LocalizedText('Official Email: ${a.email}'),
                      LocalizedText('Document: ${a.documentName}'),
                      LocalizedText('Application ID: ${a.id}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      SizedBox(height: 8),
                      Wrap(spacing: 7, runSpacing: 6, children: [
                        OutlinedButton(onPressed: () => update(a, 'Under Review'), child: LocalizedText('Under Review')),
                        OutlinedButton(onPressed: () => update(a, 'More Information Required'), child: LocalizedText('Request Info')),
                        FilledButton(onPressed: () => update(a, 'Approved'), child: LocalizedText('Approve & Issue Badge')),
                        TextButton(onPressed: () => update(a, 'Rejected'), child: LocalizedText('Reject')),
                      ]),
                      LocalizedText('Approval is a demo state only. Real identity/document verification is not performed.', style: TextStyle(fontSize: 10, color: Colors.black54)),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}

// V30.0.1: Settings destinations referenced by SettingsScreen.
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}
class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  bool profileVisible = true;
  bool activityVisible = true;
  bool allowMessages = true;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Privacy & Security')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const LocalizedText('Manage how other members can see and contact you.'),
      SwitchListTile(title: const LocalizedText('Public Profile'), subtitle: const LocalizedText('Allow members to view your profile'), value: profileVisible, onChanged: null),
      SwitchListTile(title: const LocalizedText('Show Activity'), subtitle: const LocalizedText('Show your recent activity'), value: activityVisible, onChanged: null),
      SwitchListTile(title: const LocalizedText('Allow Messages'), subtitle: const LocalizedText('Allow other members to message you'), value: allowMessages, onChanged: null),
      const Padding(padding: EdgeInsets.only(top: 12), child: LocalizedText('Privacy settings will be enabled after their Supabase profile fields and server-side policies are connected.')),
    ]),
  );
}

class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({super.key});
  @override State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}
class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  final emailController = TextEditingController();
  bool sending = false;
  @override void initState() { super.initState(); emailController.text = SupabaseConfig.isConfigured ? (Supabase.instance.client.auth.currentUser?.email ?? '') : ''; }
  @override void dispose() { emailController.dispose(); super.dispose(); }
  Future<void> _sendReset() async {
    final email = emailController.text.trim();
    if (email.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter your account email.'))); return; }
    if (!SupabaseConfig.isConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset requires a Supabase connection.'))); return; }
    setState(() => sending = true);
    try { await SupabaseAuthService.instance.sendPasswordReset(email); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent. Check your inbox.'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not send reset email: $e'))); }
    finally { if (mounted) setState(() => sending = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Password & Security')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const LocalizedText('Reset your account password using a secure email link.'),
      const SizedBox(height: 16),
      TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Account email', border: OutlineInputBorder())),
      const SizedBox(height: 16),
      FilledButton(onPressed: sending ? null : _sendReset, child: sending ? const CircularProgressIndicator() : const LocalizedText('Send password reset email')),
    ]),
  );
}

class CoAdminManagementScreen extends StatefulWidget {
  const CoAdminManagementScreen({super.key});
  @override State<CoAdminManagementScreen> createState() => _CoAdminManagementScreenState();
}
class _CoAdminManagementScreenState extends State<CoAdminManagementScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  String _message = '';
  @override void dispose() { _email.dispose(); super.dispose(); }
  Future<void> _change(bool grant) async {
    final email = _email.text.trim().toLowerCase();
    if (!email.contains('@')) { setState(() => _message = 'सही email address लिखें।'); return; }
    setState(() { _busy = true; _message = ''; });
    try {
      final result = await Supabase.instance.client.rpc(grant ? 'grant_app_admin_by_email' : 'revoke_app_admin_by_email', params: {'p_email': email});
      setState(() => _message = result?.toString() ?? 'Request complete.');
    } catch (e) { setState(() => _message = 'कार्य पूरा नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Co-Admin Management')),
    body: FutureBuilder<bool>(future: AdminAccessService.isAdmin(), builder: (context, snap) {
      if (snap.data != true) return const Center(child: Text('यह सुविधा केवल अधिकृत Admin के लिए है।'));
      return ListView(padding: const EdgeInsets.all(18), children: [
        const Text('जिस व्यक्ति का account इस email से बना है, उसे co-admin access दिया जा सकता है। पहले उसे app में account बनाना होगा।', style: TextStyle(color: navy)),
        const SizedBox(height: 16), TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Co-Admin Gmail / Email', border: OutlineInputBorder())),
        const SizedBox(height: 12), Row(children: [Expanded(child: FilledButton(onPressed: _busy ? null : () => _change(true), child: const Text('Make Co-Admin'))), const SizedBox(width: 10), Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _change(false), child: const Text('Remove Admin')))]),
        if (_busy) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
        if (_message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message)),
      ]);
    }),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  String get language => appLanguage.value;
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LocalizedText(text)));
  Future<void> _logout() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      _message('आप पहले से लॉगआउट हैं।'); return;
    }
    try { await SupabaseAuthService.instance.signOut(); if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LanguageScreen()), (route) => false); }
    catch (e) { _message('Logout error: $e'); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Settings | सेटिंग्स', style: TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(15), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)), child: const Row(children: [CircleAvatar(backgroundColor: gold, child: Icon(Icons.settings, color: navy, size: 28)), SizedBox(width: 12), Expanded(child: Text('Account & App Settings', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)))])),
      const SizedBox(height: 16),
      const LocalizedText('App Preferences', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.language, color: navy), title: const LocalizedText('App Language'), subtitle: Text(language), trailing: const Icon(Icons.chevron_right), onTap: () async {
        final choice = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const LocalizedText('Choose Language'), children: ['हिन्दी', 'English', 'संस्कृतम्'].map((v) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, v), child: Text(v))).toList()));
        if (choice != null) { appLanguage.value = choice; final prefs = await SharedPreferences.getInstance(); await prefs.setString('app_language', choice); if (mounted) setState(() {}); }
      }),
      const Divider(),
      const LocalizedText('Account & Security', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_outline, color: navy), title: const LocalizedText('Password & Security'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSecurityScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.help_outline, color: navy), title: const LocalizedText('Help Center'), subtitle: const LocalizedText('सहायता अनुरोध और टिकट'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen()))),
      FutureBuilder<bool>(future: AdminAccessService.isAdmin(), builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Column(children: [
          const Divider(), const Align(alignment: Alignment.centerLeft, child: Text('Administration', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.admin_panel_settings_outlined, color: navy), title: const LocalizedText('Admin Support Dashboard'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSupportDashboardScreen()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.campaign, color: navy), title: const LocalizedText('Official Communication Admin'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficialCommunicationAdminScreen()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.manage_accounts_outlined, color: navy), title: const Text('Co-Admin Management'), subtitle: const Text('Email से admin access दें या हटाएँ'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CoAdminManagementScreen()))),
        ]);
      }),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _logout, icon: const Icon(Icons.logout), label: const LocalizedText('Logout'))),
      const SizedBox(height: 18),
      const Center(child: Text('Sanskrit Professional Network • Version 1.0', style: TextStyle(fontSize: 11, color: Colors.black45))),
    ]),
  );
}
class _MediaLoadError extends StatelessWidget {
  final String message;
  const _MediaLoadError(this.message);
  @override Widget build(BuildContext context) => Container(height: 160, alignment: Alignment.center,
    decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(12)),
    child: Text(message, style: const TextStyle(color: navy)));
}

class FullscreenPhotoScreen extends StatelessWidget {
  final String url;
  const FullscreenPhotoScreen({super.key, required this.url});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
    body: Center(child: InteractiveViewer(
      minScale: .8, maxScale: 5,
      child: Image.network(url, fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) => progress == null ? child : const CircularProgressIndicator(color: gold),
        errorBuilder: (_, __, ___) => const Text('Photo load nahi hui', style: TextStyle(color: Colors.white)),
      ),
    )),
  );
}

class FullscreenVideoScreen extends StatefulWidget {
  final String url;
  const FullscreenVideoScreen({super.key, required this.url});
  @override State<FullscreenVideoScreen> createState() => _FullscreenVideoScreenState();
}
class _FullscreenVideoScreenState extends State<FullscreenVideoScreen> {
  late final VideoPlayerController _controller;
  bool _failed = false;
  bool _controlsVisible = true;
  Timer? _controlsTimer;

  @override void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) setState(() {});
        _controller.play();
        _scheduleHideControls();
      }).catchError((_) { if (mounted) setState(() => _failed = true); });
    _controller.addListener(_videoStateChanged);
  }

  void _videoStateChanged() {
    if (!mounted) return;
    if (!_controller.value.isPlaying && !_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
  }

  void _scheduleHideControls() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && _controller.value.isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _togglePlayback() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      _controlsTimer?.cancel();
      setState(() => _controlsVisible = true);
    } else {
      _controller.play();
      setState(() => _controlsVisible = true);
      _scheduleHideControls();
    }
  }

  void _revealControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    if (_controller.value.isPlaying) _scheduleHideControls();
  }

  @override void dispose() {
    _controlsTimer?.cancel();
    _controller.removeListener(_videoStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
    body: Center(child: _failed
      ? const Text('Video load nahi hua', style: TextStyle(color: Colors.white))
      : !_controller.value.isInitialized
        ? const CircularProgressIndicator(color: gold)
        : AspectRatio(aspectRatio: _controller.value.aspectRatio, child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _revealControls,
            child: Stack(alignment: Alignment.center, children: [
              VideoPlayer(_controller),
              if (_controlsVisible)
                Center(child: IconButton.filledTonal(
                  onPressed: _togglePlayback,
                  iconSize: 54,
                  icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow))),
              if (_controlsVisible)
                Positioned(bottom: 8, left: 12, right: 12,
                  child: VideoProgressIndicator(_controller, allowScrubbing: true,
                    colors: const VideoProgressColors(playedColor: gold, bufferedColor: Colors.white54, backgroundColor: Colors.white24))),
            ]),
          ))),
  );
}

class NetworkVideoPreview extends StatefulWidget {
  final String url;
  const NetworkVideoPreview({super.key, required this.url});
  @override State<NetworkVideoPreview> createState() => _NetworkVideoPreviewState();
}
class _NetworkVideoPreviewState extends State<NetworkVideoPreview> {
  late final VideoPlayerController _controller;
  bool _failed = false;
  bool _controlsVisible = true;
  Timer? _controlsTimer;

  @override void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) { if (mounted) setState(() {}); })
      .catchError((_) { if (mounted) setState(() => _failed = true); });
    _controller.addListener(_videoStateChanged);
  }

  void _videoStateChanged() {
    if (!mounted) return;
    if (!_controller.value.isPlaying) {
      _controlsTimer?.cancel();
      if (!_controlsVisible) setState(() => _controlsVisible = true);
    }
  }

  void _showControlsTemporarily() {
    _controlsTimer?.cancel();
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    if (_controller.value.isPlaying) {
      _controlsTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && _controller.value.isPlaying) {
          setState(() => _controlsVisible = false);
        }
      });
    }
  }

  void _togglePlayback() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      _controlsTimer?.cancel();
      setState(() => _controlsVisible = true);
    } else {
      _controller.play();
      setState(() => _controlsVisible = true);
      _showControlsTemporarily();
    }
  }

  @override void dispose() {
    _controlsTimer?.cancel();
    _controller.removeListener(_videoStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) {
    if (_failed) return const _MediaLoadError('Video load nahi hua');
    if (!_controller.value.isInitialized) return const SizedBox(height: 190, child: Center(child: CircularProgressIndicator()));
    return ClipRRect(borderRadius: BorderRadius.circular(12), child: AspectRatio(
      aspectRatio: _controller.value.aspectRatio,
      child: Stack(alignment: Alignment.center, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => FullscreenVideoScreen(url: widget.url)));
          },
          child: SizedBox.expand(child: VideoPlayer(_controller)),
        ),
        if (_controlsVisible)
          Center(child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 160),
            child: IconButton.filledTonal(
              onPressed: _togglePlayback,
              iconSize: 38,
              icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
          )),
      ]),
    ));
  }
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
    Row(children: [CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)), SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(widget.role, style: const TextStyle(fontSize: 12, color: Colors.black54))])), const Icon(Icons.more_horiz)]),
    SizedBox(height: 13), Text(widget.text, style: const TextStyle(height: 1.4)), SizedBox(height: 9),
    Text(widget.tags, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
    Divider(height: 22),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      TextButton.icon(onPressed: () => setState(() => liked = !liked), icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined, color: liked ? blue : Colors.black54), label: Text(liked ? 'Liked' : 'Like')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.mode_comment_outlined), label: LocalizedText('Comment')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.share_outlined), label: LocalizedText('Share')),
    ]),
  ])));
}

class _ProfilePostBody extends StatefulWidget {
  final String text;
  const _ProfilePostBody({required this.text});
  @override State<_ProfilePostBody> createState() => _ProfilePostBodyState();
}
class _ProfilePostBodyState extends State<_ProfilePostBody> {
  bool _expanded = false;
  @override Widget build(BuildContext context) {
    final text = widget.text.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(height: 1.4)),
        textDirection: Directionality.of(context), maxLines: 4,
      )..layout(maxWidth: constraints.maxWidth);
      final overflow = painter.didExceedMaxLines;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SelectableText(text, maxLines: _expanded ? null : 4,
          style: const TextStyle(height: 1.4),
          // Text overflow is controlled by the collapsed maxLines.
        ),
        if (overflow) Align(alignment: Alignment.centerLeft, child: TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text(_expanded ? 'Show less' : 'See more'),
        )),
      ]);
    });
  }
}

class _OwnProfilePostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final String authorName;
  final String? avatarUrl;
  const _OwnProfilePostCard({required this.post, required this.authorName, this.avatarUrl});
  @override State<_OwnProfilePostCard> createState() => _OwnProfilePostCardState();
}
class _OwnProfilePostCardState extends State<_OwnProfilePostCard> {
  bool _expanded = false, _liked = false, _busy = false, _translating = false;
  int _likeCount = 0;
  String? _translated;
  String get _body => (widget.post['body'] ?? '').toString();
  String get _id => (widget.post['id'] ?? '').toString();
  SupabaseClient? get _client => SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  @override void initState() { super.initState(); _loadLikes(); }

  Future<void> _loadLikes() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) return;
    try {
      final rows = await client.from('post_likes').select('user_id').eq('post_id', _id);
      final list = List<Map<String, dynamic>>.from(rows);
      if (!mounted) return;
      setState(() { _likeCount = list.length; _liked = list.any((r) => r['user_id'].toString() == user.id); });
    } catch (e) { debugPrint('Profile post likes load failed: $e'); }
  }

  Future<void> _toggleLike() async {
    final client = _client; final user = client?.auth.currentUser;
    if (_busy) return;
    if (client == null || user == null || _id.isEmpty) { _message('Like करने के लिए login करें।'); return; }
    setState(() => _busy = true);
    try {
      if (_liked) {
        await client.from('post_likes').delete().eq('post_id', _id).eq('user_id', user.id);
        if (mounted) setState(() { _liked = false; if (_likeCount > 0) _likeCount--; });
      } else {
        await client.from('post_likes').upsert({'post_id': _id, 'user_id': user.id}, onConflict: 'post_id,user_id');
        if (mounted) setState(() { _liked = true; _likeCount++; });
      }
    } catch (e) { _message('Like update नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  Future<void> _showComments() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) { _message('Comment करने के लिए login करें।'); return; }
    final controller = TextEditingController();
    bool commentsLoaded = false, commentsLoading = false;
    List<Map<String, dynamic>> comments = [];
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) {
        Future<void> load() async {
          try {
            final rows = await client.from('post_comments').select('id,body,author_id,created_at')
              .eq('post_id', _id).order('created_at');
            comments = List<Map<String, dynamic>>.from(rows);
            if (sheetContext.mounted) setSheetState(() {});
          } catch (e) { _message('Comments load नहीं हुए: $e'); }
        }
        Future<void> submit() async {
          final body = controller.text.trim(); if (body.isEmpty || commentsLoading) return;
          setSheetState(() => commentsLoading = true);
          try {
            await client.from('post_comments').insert({'post_id': _id, 'author_id': user.id, 'body': body});
            controller.clear(); await load();
          } catch (e) { _message('Comment भेजा नहीं गया: $e'); }
          finally { if (sheetContext.mounted) setSheetState(() => commentsLoading = false); }
        }
        if (!commentsLoaded && !commentsLoading) { commentsLoaded = true; WidgetsBinding.instance.addPostFrameCallback((_) { if (sheetContext.mounted) load(); }); }
        return Padding(padding: EdgeInsets.only(left: 16, right: 16, top: 8, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
          child: SizedBox(height: MediaQuery.of(context).size.height * .62, child: Column(children: [
            const Text('Comments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: navy)),
            const SizedBox(height: 10), Expanded(child: comments.isEmpty ? const Center(child: Text('अभी कोई टिप्पणी नहीं है।')) : ListView.builder(itemCount: comments.length, itemBuilder: (_, i) => ListTile(dense: true, leading: const CircleAvatar(child: Icon(Icons.person)), title: Text((comments[i]['body'] ?? '').toString())))),
            Row(children: [Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 3, decoration: const InputDecoration(hintText: 'अपनी टिप्पणी लिखें...'))), IconButton(onPressed: commentsLoading ? null : submit, icon: commentsLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send, color: navy))]),
          ])));
      }));
    controller.dispose();
  }

  Future<void> _translate() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null) { _message('अनुवाद के लिए login करें।'); return; }
    if (_body.trim().isEmpty) return;
    const langs = {'हिन्दी':'hi-IN','English':'en-IN','संस्कृतम्':'sa-IN','বাংলা':'bn-IN','ગુજરાતી':'gu-IN','मराठी':'mr-IN','தமிழ்':'ta-IN','తెలుగు':'te-IN'};
    String target = 'hi-IN';
    final chosen = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const Text('पोस्ट का अनुवाद'), children: langs.entries.map((e) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, e.value), child: Text(e.key))).toList()));
    if (chosen == null || !mounted) return; target = chosen;
    setState(() => _translating = true);
    try {
      final source = RegExp(r'[A-Za-z]').hasMatch(_body) ? 'en-IN' : 'hi-IN';
      final response = await client.functions.invoke('translate-post', body: {'input': _body, 'source_language_code': source, 'target_language_code': target});
      final value = response.data is Map ? response.data['translated_text']?.toString() : null;
      if (response.status < 200 || response.status >= 300 || value == null || value.isEmpty) throw Exception('अनुवाद सेवा से सही उत्तर नहीं मिला।');
      if (mounted) setState(() => _translated = value);
    } catch (e) { _message('अनुवाद नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _translating = false); }
  }

  @override Widget build(BuildContext context) {
    final media = (widget.post['media_urls'] as List?)?.whereType<String>().toList() ?? <String>[];
    final isVideo = (widget.post['post_type'] ?? '').toString().toLowerCase() == 'video';
    final longText = _body.length > 260;
    final hashtags = RegExp(r'#[A-Za-z0-9_\u0900-\u097F]+').allMatches(_body).map((m) => m.group(0)!).toList();
    return Card(color: Colors.white, margin: const EdgeInsets.only(top: 8), clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [CircleAvatar(backgroundColor: gold, backgroundImage: (widget.avatarUrl ?? '').isNotEmpty ? NetworkImage(widget.avatarUrl!) : null, child: (widget.avatarUrl ?? '').isEmpty ? const Icon(Icons.person, color: navy) : null), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.authorName, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(postTimeLabel(DateTime.tryParse(widget.post['created_at']?.toString() ?? '')?.toLocal()), style: const TextStyle(fontSize: 11, color: Colors.black54))])), const Icon(Icons.public, size: 17, color: Colors.black45)]),
        if (_body.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_translated ?? _body, maxLines: longText && !_expanded ? 7 : null, overflow: longText && !_expanded ? TextOverflow.ellipsis : TextOverflow.visible, style: const TextStyle(height: 1.45)),
          if (longText) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => _expanded = !_expanded), child: Text(_expanded ? 'Show less' : 'See more'))),
          if (hashtags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Wrap(spacing: 6, children: hashtags.map((tag) => Text(tag, style: const TextStyle(color: blue, fontWeight: FontWeight.w600))).toList())),
          if (_translated != null) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => _translated = null), child: const Text('मूल पोस्ट दिखाएँ'))),
        ],
        if (media.isNotEmpty) ...media.map((url) => Padding(padding: const EdgeInsets.only(top: 8), child: isVideo ? NetworkVideoPreview(url: url) : ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(url, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 80, child: Center(child: Icon(Icons.broken_image_outlined))))))),
        const Divider(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          TextButton.icon(onPressed: _busy ? null : _toggleLike, icon: Icon(_liked ? Icons.thumb_up : Icons.thumb_up_outlined, color: _liked ? blue : Colors.black54), label: Text(_likeCount == 0 ? 'Like' : 'Like $_likeCount')),
          TextButton.icon(onPressed: _showComments, icon: const Icon(Icons.mode_comment_outlined), label: const Text('Comment')),
          TextButton.icon(onPressed: _translating ? null : _translate, icon: _translating ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.translate), label: const Text('Translate')),
          TextButton.icon(onPressed: () => SharePlus.instance.share(ShareParams(text: 'Sanskrit Professional Network\n${widget.authorName}\n$_body\nPost ID: $_id')), icon: const Icon(Icons.share_outlined), label: const Text('Share')),
        ]),
      ])));
  }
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
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 68, color: blue), SizedBox(height: 15), Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)), SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center), SizedBox(height: 15), Chip(label: LocalizedText('शीघ्रमेव • Coming soon'))]))));
}
