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
const Map<String, String> _hindiLabels = {
  'Home Feed':'होम फ़ीड','Connections':'सम्बन्ध','My Profile & Portfolio':'मेरी प्रोफ़ाइल और पोर्टफोलियो','Messages':'संदेश','Jobs & Opportunities':'नौकरियाँ और अवसर','Saved Posts':'सहेजी गई पोस्ट','Settings':'सेटिंग्स','About the Platform':'मंच के बारे में','Notifications':'सूचनाएँ','App Language':'ऐप की भाषा','Choose Language':'भाषा चुनें','Choose your preferred language':'अपनी पसंदीदा भाषा चुनें','Continue':'आगे बढ़ें','Recent conversations':'हाल की बातचीत','unread':'अपठित','chats':'चैट','Edit message':'संदेश संपादित करें','Reply':'जवाब दें','Delete for me':'मेरे लिए हटाएँ','Delete for everyone':'सबके लिए हटाएँ','Cancel':'रद्द करें','Long press for options':'विकल्पों के लिए देर तक दबाएँ','Edit Post':'पोस्ट संपादित करें','Save':'सहेजें','Comments':'टिप्पणियाँ','Comment':'टिप्पणी','Share Post':'पोस्ट साझा करें','Logout (Demo)':'लॉगआउट (डेमो)','Privacy':'गोपनीयता','Preferences':'प्राथमिकताएँ','Like':'पसंद','Share':'साझा करें','Photo':'फ़ोटो','Video':'वीडियो','Article':'लेख','Event':'कार्यक्रम','Comment भेजें':'टिप्पणी भेजें','नई पोस्ट बनाएँ':'नई पोस्ट बनाएँ','आज आप क्या साझा करना चाहेंगे?':'आज आप क्या साझा करना चाहेंगे?','Job':'नौकरी','नौकरी':'नौकरी','कार्यक्रम':'कार्यक्रम','सभी':'सभी','लेख':'लेख','फोटो':'फ़ोटो'
};
const Map<String, String> _englishLabels = {
  'Home Feed':'Home Feed','Connections':'Connections','My Profile & Portfolio':'My Profile & Portfolio','Messages':'Messages','Jobs & Opportunities':'Jobs & Opportunities','Saved Posts':'Saved Posts','Settings':'Settings','About the Platform':'About the Platform','Notifications':'Notifications','App Language':'App Language','Choose Language':'Choose Language','Choose your preferred language':'Choose your preferred language','Continue':'Continue','Recent conversations':'Recent conversations','unread':'unread','chats':'chats','Edit message':'Edit message','Reply':'Reply','Delete for me':'Delete for me','Delete for everyone':'Delete for everyone','Cancel':'Cancel','Long press for options':'Long press for options','Edit Post':'Edit Post','Save':'Save','Comments':'Comments','Comment':'Comment','Share Post':'Share Post','Logout (Demo)':'Logout (Demo)','Privacy':'Privacy','Preferences':'Preferences','Like':'Like','Share':'Share','Photo':'Photo','Video':'Video','Article':'Article','Event':'Event','Comment भेजें':'Send Comment','नई पोस्ट बनाएँ':'Create a post','आज आप क्या साझा करना चाहेंगे?':'What would you like to share today?','Job':'Job','नौकरी':'Jobs','कार्यक्रम':'Events','सभी':'All','लेख':'Articles','फोटो':'Photos'
};
const Map<String, String> _sanskritLabels = {
  'Home Feed':'मुख्यप्रवाहः','Connections':'सम्बन्धाः','My Profile & Portfolio':'मम परिचयः','Messages':'सन्देशाः','Jobs & Opportunities':'कार्यावसराः','Saved Posts':'सञ्चितलेखाः','Settings':'व्यवस्थाः','About the Platform':'मञ्चविषये','Notifications':'सूचनाः','App Language':'अनुप्रयोगभाषा','Choose Language':'भाषां चिनुत','Choose your preferred language':'स्वप्रियभाषां चिनुत','Continue':'अग्रे गच्छतु','Recent conversations':'अद्यतनसंवादाः','unread':'अपठितम्','chats':'संवादाः','Edit message':'सन्देशं सम्पादयतु','Reply':'प्रत्युत्तरं ददातु','Delete for me':'मम कृते निष्कासयतु','Delete for everyone':'सर्वेषां कृते निष्कासयतु','Cancel':'निरस्यतु','Long press for options':'विकल्पार्थं दीर्घं स्पृशतु','Edit Post':'लेखं सम्पादयतु','Save':'रक्षतु','Comments':'टिप्पण्यः','Comment':'टिप्पणी','Share Post':'लेखं वितरतु','Logout (Demo)':'निर्गमनम्','Privacy':'गोपनीयता','Preferences':'प्राथमिकताः','Like':'रोचते','Share':'वितरतु','Photo':'चित्रम्','Video':'चलच्चित्रम्','Article':'लेखः','Event':'कार्यक्रमः','Comment भेजें':'टिप्पणीं प्रेषयतु','नई पोस्ट बनाएँ':'नूतनं लेखं रचयतु','आज आप क्या साझा करना चाहेंगे?':'अद्य किं साझा कर्तुम् इच्छसि?','Job':'कार्यम्','नौकरी':'कार्यावसराः','कार्यक्रम':'कार्यक्रमाः','सभी':'सर्वे','लेख':'लेखाः','फोटो':'चित्राणि'
};
// V28 complete UI label dictionaries. Names, dates, sample posts and user-entered
// content intentionally remain unchanged; these maps translate interface copy.
const Map<String, String> _hindiUi = {'परिचय | About':'परिचय','विशेषज्ञता | Specialization':'विशेषज्ञता','आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।':'आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।','My Profile':'मेरी प्रोफ़ाइल',
'सम्बन्धाः एवं नेटवर्क':'सम्बन्ध एवं नेटवर्क',
'संस्कृत समुदाय':'संस्कृत समुदाय','आपके सम्बन्ध':'आपके सम्बन्ध','आपके अनुयायी':'आपके अनुयायी','जिन्हें आप Follow करते हैं':'जिन्हें आप फ़ॉलो करते हैं','आपके लिए सुझाव':'आपके लिए सुझाव',
'सम्बन्ध':'सम्बन्ध','सुझाव':'सुझाव','परिणाम':'परिणाम','My Profile & Portfolio':'मेरी प्रोफ़ाइल','University / Institution':'विश्वविद्यालय / संस्था','Professional Headline':'व्यावसायिक परिचय','City / Location':'शहर / स्थान','About / परिचय':'परिचय','अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।':'अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।','Sanskrit Specialization / विशेषज्ञता':'संस्कृत विशेषज्ञता','Languages':'भाषाएँ','Edit Professional Profile':'प्रोफ़ाइल संपादित करें','Basic Profile Information':'मूल प्रोफ़ाइल जानकारी','Professional & Academic Details':'व्यावसायिक एवं शैक्षणिक विवरण','सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक रिकॉर्ड जोड़ सकते हैं।':'सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक विवरण जोड़ सकते हैं।','Save Profile & Details':'प्रोफ़ाइल और विवरण सहेजें','Saving...':'सहेजा जा रहा है…','Add':'जोड़ें','अभी कोई विवरण नहीं जोड़ा गया।':'अभी कोई विवरण नहीं जोड़ा गया।',

'मम परिचयः':'मेरी प्रोफ़ाइल', 'My Posts & Updates':'मेरी पोस्ट और अपडेट', 'Professional Details | व्यावसायिक विवरण':'व्यावसायिक जानकारी','Request Sent':'अनुरोध भेजा गया','View Profile':'प्रोफ़ाइल देखें','View Full Profile Details':'पूरी प्रोफ़ाइल जानकारी देखें','Accept Request':'अनुरोध स्वीकार करें','Discussion & Comments':'चर्चा और टिप्पणियाँ','Interested Members':'रुचि रखने वाले सदस्य','Profile available nahi hai.':'प्रोफ़ाइल उपलब्ध नहीं है।','Profile Count Privacy':'प्रोफ़ाइल आँकड़ों की गोपनीयता','Everyone':'सभी','Only me':'केवल मैं','Help Center Support':'सहायता केंद्र चैट',
'Follow':'फ़ॉलो करें','Following':'फ़ॉलो कर रहे हैं','Connected':'जुड़े हुए','Connect':'जुड़ें','Accept':'स्वीकार करें','Decline':'अस्वीकार करें','Edit Comment':'टिप्पणी संपादित करें','Delete comment':'टिप्पणी हटाएँ','Edit Event':'कार्यक्रम संपादित करें','Delete Event':'कार्यक्रम हटाएँ','Delete Event?':'कार्यक्रम हटाएँ?','Submit':'जमा करें','Admin Support':'एडमिन सहायता','Close ticket':'टिकट बंद करें','post':'पोस्ट',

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

 'My Posts & Updates':'My Posts & Updates', 'Professional Details | व्यावसायिक विवरण':'Professional Details','Request Sent':'Request Sent','View Profile':'View Profile','View Full Profile Details':'View Full Profile Details','Accept Request':'Accept Request','Discussion & Comments':'Discussion & Comments','Interested Members':'Interested Members','Profile available nahi hai.':'Profile is not available.','Profile Count Privacy':'Profile Count Privacy','Everyone':'Everyone','Only me':'Only me',
'Follow':'Follow','Following':'Following','Connected':'Connected','Connect':'Connect','Accept':'Accept','Decline':'Decline','Edit Comment':'Edit Comment','Delete comment':'Delete comment','Edit Event':'Edit Event','Delete Event':'Delete Event','Delete Event?':'Delete Event?','Submit':'Submit','Admin Support':'Admin Support','post':'post',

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
const Map<String, String> _sanskritUi = {'Request Sent':'अनुरोधः प्रेषितः','View Profile':'परिचयं पश्यतु','View Full Profile Details':'पूर्णपरिचयविवरणं पश्यतु','Accept Request':'अनुरोधं स्वीकुरुत','Discussion & Comments':'चर्चा तथा टिप्पण्यः','Interested Members':'रुचिमन्तः सदस्याः','Profile available nahi hai.':'परिचयः उपलब्धः नास्ति।','Profile Count Privacy':'परिचय-सङ्ख्यानां गोपनीयता','Everyone':'सर्वे','Only me':'केवलम् अहम्',
'Follow':'अनुसरणं कुरुत','Following':'अनुसरणं कुर्वन्','Connected':'सम्बद्धः','Connect':'सम्बध्यताम्','Accept':'स्वीकुरुत','Decline':'अस्वीकुरुत','Edit Comment':'टिप्पणीं सम्पादयतु','Delete comment':'टिप्पणीं निष्कासयतु','Edit Event':'कार्यक्रमं सम्पादयतु','Delete Event':'कार्यक्रमं निष्कासयतु','Delete Event?':'कार्यक्रमं निष्कासयितुम्?','Submit':'समर्पयतु','Admin Support':'प्रशासकसहायता','post':'लेखः',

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
