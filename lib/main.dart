import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const SanskritNetworkApp());

const navy = Color(0xFF071B3B);
const blue = Color(0xFF0B2D60);
const gold = Color(0xFFE6B84A);
const cream = Color(0xFFFFF9EC);

class SanskritNetworkApp extends StatelessWidget {
  const SanskritNetworkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Sanskrit Professional Network',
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
    Timer(const Duration(seconds: 3), () { if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LanguageScreen())); });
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
  String selected = 'संस्कृतम्';
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 22), Center(child: Image.asset('assets/sanskrit_network_logo.png', height: 185)),
      const SizedBox(height: 24), const Text('भाषां चिनुत', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 5), const Text('Choose your preferred language', style: TextStyle(color: Colors.black54)),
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
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
        child: const Text('आगे बढ़ें  →', style: TextStyle(fontSize: 17)),
      )),
    ]))),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  bool register = false;
  String role = 'विद्यार्थी';
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sanskrit Network')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const Text('स्वागतम्!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 6), const Text('संस्कृत-जगत के professionals से जुड़ें।'),
      const SizedBox(height: 22),
      SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('Login')), ButtonSegment(value: true, label: Text('Register'))], selected: {register}, onSelectionChanged: (s) => setState(() => register = s.first)),
      const SizedBox(height: 20),
      const Text('अपनी भूमिका चुनें', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 9),
      Wrap(spacing: 7, children: ['विद्यार्थी','शिक्षक','शोधकर्ता','आचार्य','लेखक','अन्य'].map((r) => ChoiceChip(label: Text(r), selected: role == r, onSelected: (_) => setState(() => role = r))).toList()),
      const SizedBox(height: 16),
      if (register) ...[const TextField(decoration: InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline))), const SizedBox(height: 12)],
      const TextField(decoration: InputDecoration(labelText: 'Email या मोबाइल नंबर', prefixIcon: Icon(Icons.alternate_email))),
      const SizedBox(height: 12), const TextField(obscureText: true, decoration: InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
      const SizedBox(height: 22),
      SizedBox(height: 52, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation())), child: Text(register ? 'Create Account (Demo)' : 'Login (Demo)'))),
      const SizedBox(height: 12), const Text('Demo UI: अभी वास्तविक login/account backend connected नहीं है।', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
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
    const SimpleScreen(title: 'अन्वेषणम्', subtitle: 'विद्यार्थी, शिक्षक, शोधकर्ता और संस्थाएँ खोजें।', icon: Icons.search),
    const SimpleScreen(title: 'सन्देशाः', subtitle: 'आपकी बातचीत यहाँ दिखाई देगी।', icon: Icons.chat_bubble_outline),
    const ProfessionalProfileScreen(),
  ];
  @override Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: index, children: pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i),
      backgroundColor: Colors.white, indicatorColor: gold.withOpacity(.25),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Connections'),
        NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'Messages'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
      ],
    ),
  );
}


class NetworkPerson {
  final String name, role, institution, expertise, location;
  bool connected;
  bool following;
  bool followsMe;
  NetworkPerson(this.name, this.role, this.institution, this.expertise, this.location,
      {this.connected = false, this.following = false, this.followsMe = false});
}

class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key});
  @override State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  int tab = 0;
  String query = '';
  final people = <NetworkPerson>[
    NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', connected: true, following: true, followsMe: true),
    NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली', connected: true, followsMe: true),
    NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली', following: true, followsMe: true),
    NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
    NetworkPerson('काव्या जोशी', 'अनुवादक एवं लेखिका', 'स्वतंत्र शोधकर्ता', 'अनुवाद • संस्कृत कम्प्यूटेशन', 'पुणे'),
    NetworkPerson('डॉ. नितिन कुलकर्णी', 'शोधकर्ता', 'राष्ट्रीय संस्कृत संस्थान', 'न्याय दर्शन • पाण्डुलिपि अध्ययन', 'जयपुर'),
    NetworkPerson('संस्कृत अध्ययन केंद्र', 'शैक्षणिक संस्था', 'स्वतंत्र संस्था', 'शिक्षा • ऑनलाइन पाठ्यक्रम', 'भारत'),
  ];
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
      appBar: AppBar(title: const Text('सम्बन्धाः एवं नेटवर्क', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => setState(() { tab = 4; query = ''; }), icon: const Icon(Icons.person_add_alt_1_outlined))]),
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
  Widget _personCard(NetworkPerson p) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [CircleAvatar(radius: 25, backgroundColor: navy, child: Text(p.name.substring(0, 1), style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 20))), const SizedBox(width: 11), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 15)), Text(p.role, style: const TextStyle(color: Colors.black87, fontSize: 13)), const SizedBox(height: 3), Text(p.institution, style: const TextStyle(color: Colors.black54, fontSize: 12)), Text(p.location, style: const TextStyle(color: Colors.black45, fontSize: 11))])), const Icon(Icons.more_horiz, color: Colors.black45)]),
    const SizedBox(height: 9), Row(children: [const Icon(Icons.auto_awesome_outlined, size: 15, color: blue), const SizedBox(width: 6), Expanded(child: Text(p.expertise, style: const TextStyle(fontSize: 12, color: blue))) ]),
    const Divider(height: 20), Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => p.following = !p.following), icon: Icon(p.following ? Icons.check : Icons.add, size: 17), label: Text(p.following ? 'Following' : 'Follow'), style: OutlinedButton.styleFrom(foregroundColor: navy))), const SizedBox(width: 9), Expanded(child: FilledButton.icon(onPressed: () => setState(() => p.connected = !p.connected), icon: Icon(p.connected ? Icons.check : Icons.person_add_alt_1, size: 17), label: Text(p.connected ? 'Connected' : 'Connect'), style: FilledButton.styleFrom(backgroundColor: navy)))])
  ])));
}

class HomeFeedScreen extends StatelessWidget {
  const HomeFeedScreen({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('संस्कृत नेटवर्क', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))]),
    body: ListView(padding: const EdgeInsets.all(15), children: [
      const TextField(decoration: InputDecoration(hintText: 'संस्कृत जगत में खोजें...', prefixIcon: Icon(Icons.search))),
      const SizedBox(height: 13),
      Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
        const Row(children: [CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)), SizedBox(width: 10), Expanded(child: Text('आज आप क्या साझा करना चाहेंगे?', style: TextStyle(color: Colors.black54)))]),
        const Divider(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [TextButton.icon(onPressed: () {}, icon: const Icon(Icons.image_outlined), label: const Text('Photo')), TextButton.icon(onPressed: () {}, icon: const Icon(Icons.article_outlined), label: const Text('Article')), TextButton.icon(onPressed: () {}, icon: const Icon(Icons.event_outlined), label: const Text('Event'))]),
      ]))),
      const SizedBox(height: 12), const Text('आपके लिए', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 10),
      const FeedPost(name: 'डॉ. आर्या शर्मा', role: 'संस्कृत विभाग • सहायक प्राध्यापक', text: 'संस्कृत भाषा केवल अतीत की धरोहर नहीं, अपितु भविष्य के ज्ञान-विज्ञान की भी सशक्त आधारशिला है। आइए, संस्कृत के अध्ययन और अनुसंधान को नई पीढ़ी तक पहुँचाएँ।', tags: '#संस्कृतम्  #अनुसन्धानम्  #शिक्षा'),
      const FeedPost(name: 'आदित्य मिश्रा', role: 'शोधार्थी • व्याकरण', text: 'पाणिनीय व्याकरण पर अपने नए शोध-कार्य की शुरुआत की है। इस विषय में रुचि रखने वाले विद्वानों से संवाद और सहयोग की अपेक्षा है।', tags: '#पाणिनिः  #व्याकरणम्'),
      const FeedPost(name: 'संस्कृत अध्ययन केंद्र', role: 'शैक्षणिक संस्था', text: 'आगामी सप्ताह ऑनलाइन संस्कृत संभाषण कार्यशाला आयोजित की जा रही है। इच्छुक विद्यार्थी एवं शिक्षक आमंत्रित हैं।', tags: '#कार्यशाला  #संभाषणम्'),
    ]),
  );
}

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

class ProfessionalProfileScreen extends StatelessWidget {
  const ProfessionalProfileScreen({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('मम परिचयः', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => _showEdit(context), icon: const Icon(Icons.edit_outlined)), const SizedBox(width: 5)]),
    body: ListView(children: [
      Stack(clipBehavior: Clip.none, children: [
        Container(height: 145, decoration: const BoxDecoration(gradient: LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)))),
        const Positioned(left: 20, bottom: -42, child: CircleAvatar(radius: 48, backgroundColor: gold, child: CircleAvatar(radius: 44, backgroundColor: Colors.white, child: Icon(Icons.person, size: 54, color: navy)))),
        const Positioned(right: 18, bottom: 12, child: Icon(Icons.verified, color: gold, size: 25)),
      ]),
      const SizedBox(height: 52),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('आपका नाम', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 4), const Text('संस्कृत विद्यार्थी | शोध एवं अध्ययन में रुचि', style: TextStyle(fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 5), const Text('आपकी University / Institution • भारत', style: TextStyle(color: Colors.black54, fontSize: 13)),
        const SizedBox(height: 15),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: () => _showEdit(context), icon: const Icon(Icons.edit, size: 17), label: const Text('Edit Profile'))),
          const SizedBox(width: 10), OutlinedButton(onPressed: () {}, child: const Text('Share')),
        ]),
        const SizedBox(height: 16),
        Row(children: [ _stat('0', 'Connections'), const SizedBox(width: 28), _stat('0', 'Followers'), const SizedBox(width: 28), _stat('0', 'Posts') ]),
        const SizedBox(height: 20),
        _section('परिचय | About', Icons.info_outline, const Text('अपने बारे में, संस्कृत के क्षेत्र में रुचि, उद्देश्य और विशेषज्ञता यहाँ लिखें।', style: TextStyle(height: 1.45))),
        _section('शिक्षा | Education', Icons.school_outlined, const _EmptyInfo('अपनी Degree, University, विषय और अध्ययन की अवधि जोड़ें।')),
        _section('कार्य अनुभव | Experience', Icons.work_outline, const _EmptyInfo('अपना teaching, research या professional experience जोड़ें।')),
        _section('कौशल एवं विशेषज्ञता | Skills', Icons.auto_awesome_outlined, Wrap(spacing: 7, runSpacing: 7, children: ['संस्कृत व्याकरणम्', 'साहित्य', 'अनुवाद', 'शोध'].map((e) => Chip(label: Text(e), backgroundColor: gold.withOpacity(.18))).toList())),
        _section('शोध एवं प्रकाशन | Research', Icons.menu_book_outlined, const _EmptyInfo('अपने research papers, books और publications जोड़ें।')),
        _section('उपलब्धियाँ | Achievements', Icons.emoji_events_outlined, const _EmptyInfo('Certificates, awards और achievements यहाँ जोड़ें।')),
        const SizedBox(height: 24),
      ])),
    ]),
  );

  Widget _stat(String value, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)), Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54))]);
  Widget _section(String title, IconData icon, Widget content) => Container(width: double.infinity, margin: const EdgeInsets.only(top: 13), padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Icon(icon, color: blue), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: navy))), const Icon(Icons.add, color: Colors.black45)]),
    const SizedBox(height: 12), content,
  ]));
  void _showEdit(BuildContext context) {
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (context) => Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 22, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Edit Profile', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 15),
        const TextField(decoration: InputDecoration(labelText: 'पूरा नाम')),
        const SizedBox(height: 11), const TextField(decoration: InputDecoration(labelText: 'Professional Headline')),
        const SizedBox(height: 11), const TextField(maxLines: 3, decoration: InputDecoration(labelText: 'About / परिचय')),
        const SizedBox(height: 16), SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy), onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo: Profile details अभी save नहीं होतीं।'))); }, child: const Text('Save (Demo)'))),
      ]),
    ));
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
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 68, color: blue), const SizedBox(height: 15), Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center), const SizedBox(height: 15), const Chip(label: Text('शीघ्रमेव • Coming soon'))]))));
}
