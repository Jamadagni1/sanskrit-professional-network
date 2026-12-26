import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const SanskritNetworkApp());

const navy = Color(0xFF071B3B);
const deepBlue = Color(0xFF0B2D60);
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
      colorScheme: ColorScheme.fromSeed(seedColor: deepBlue, primary: deepBlue),
      appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: navy, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: gold, width: 1.5)),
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
  late final AnimationController controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..forward();
  late final Animation<double> scale = CurvedAnimation(parent: controller, curve: Curves.easeOutBack);
  @override void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () { if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LanguageScreen())); });
  }
  @override void dispose() { controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    body: Container(width: double.infinity, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [navy, deepBlue, Color(0xFF061329)])),
      child: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        ScaleTransition(scale: scale, child: Container(margin: const EdgeInsets.symmetric(horizontal: 34), decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: gold.withOpacity(.22), blurRadius: 35, spreadRadius: 4)]), clipBehavior: Clip.antiAlias, child: Image.asset('assets/sanskrit_network_logo.png', fit: BoxFit.contain))),
        const SizedBox(height: 26),
        const Text('संस्कृत व्यावसायिक मंच', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('ज्ञानम् • संवादः • सहयोगः', style: TextStyle(color: gold, fontSize: 16, letterSpacing: 1)),
        const SizedBox(height: 34),
        const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: gold)),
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
  final options = const ['संस्कृतम्', 'हिन्दी', 'English'];
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      Center(child: Image.asset('assets/sanskrit_network_logo.png', height: 190)),
      const SizedBox(height: 26),
      const Text('भाषां चिनुत', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 6),
      const Text('Choose your preferred language', style: TextStyle(color: Colors.black54, fontSize: 15)),
      const SizedBox(height: 22),
      ...options.map((lang) => Padding(padding: const EdgeInsets.only(bottom: 12), child: InkWell(
        borderRadius: BorderRadius.circular(16), onTap: () => setState(() => selected = lang),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17), decoration: BoxDecoration(color: selected == lang ? navy : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: selected == lang ? gold : Colors.black12, width: selected == lang ? 2 : 1)),
          child: Row(children: [Icon(selected == lang ? Icons.radio_button_checked : Icons.radio_button_off, color: selected == lang ? gold : Colors.black38), const SizedBox(width: 14), Text(lang, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: selected == lang ? Colors.white : navy)), const Spacer(), if (selected == lang) const Icon(Icons.check_circle, color: gold)])),
      ))),
      const Spacer(),
      SizedBox(width: double.infinity, height: 54, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LoginScreen(language: selected))),
        child: const Text('आगे बढ़ें  →', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)))),
      const SizedBox(height: 12),
    ]))),
  );
}

class LoginScreen extends StatefulWidget {
  final String language;
  const LoginScreen({super.key, required this.language});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  String role = 'विद्यार्थी';
  bool isRegister = false;
  final nameController = TextEditingController(), emailController = TextEditingController(), passwordController = TextEditingController();
  @override void dispose() { nameController.dispose(); emailController.dispose(); passwordController.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sanskrit Network', style: TextStyle(fontWeight: FontWeight.bold))),
    body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 14, 22, 28), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('स्वागतम्!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: navy)),
      const SizedBox(height: 5), const Text('संस्कृत-जगतः व्यावसायिकैः सह जुड्यताम्।', style: TextStyle(fontSize: 15, color: Colors.black54)),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Row(children: [_tab('Login', !isRegister, () => setState(() => isRegister = false)), _tab('Register', isRegister, () => setState(() => isRegister = true))])),
      const SizedBox(height: 22), const Text('आपकी भूमिका चुनें', style: TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: ['विद्यार्थी', 'शिक्षक', 'शोधकर्ता', 'आचार्य', 'लेखक', 'अन्य'].map((r) => ChoiceChip(label: Text(r), selected: role == r, selectedColor: gold.withOpacity(.35), onSelected: (_) => setState(() => role = r)).toList()),
      const SizedBox(height: 18),
      if (isRegister) ...[TextField(controller: nameController, decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline))), const SizedBox(height: 13)],
      TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email या मोबाइल नंबर', prefixIcon: Icon(Icons.alternate_email))),
      const SizedBox(height: 13), TextField(controller: passwordController, obscureText: true, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
      const SizedBox(height: 22),
      SizedBox(width: double.infinity, height: 54, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
        onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigation())),
        child: Text(isRegister ? 'Create Account (Demo)' : 'Login (Demo)', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)))),
      const SizedBox(height: 16), const Center(child: Text('Demo preview • Real account system will be connected later', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45))),
    ]))),
  );
  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(11), child: Container(padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: active ? navy : Colors.transparent, borderRadius: BorderRadius.circular(11)), child: Center(child: Text(label, style: TextStyle(color: active ? Colors.white : navy, fontWeight: FontWeight.bold))))));
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override State<MainNavigation> createState() => _MainNavigationState();
}
class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  final pages = const [HomeFeedScreen(), PlaceholderScreen(title: 'सम्बन्धाः', subtitle: 'आपके Sanskrit professional connections यहाँ दिखेंगे।', icon: Icons.people_alt_outlined), PlaceholderScreen(title: 'अन्वेषणम्', subtitle: 'विद्यार्थी, शिक्षक, शोधकर्ता और संस्थाएँ खोजें।', icon: Icons.search), PlaceholderScreen(title: 'सन्देशाः', subtitle: 'आपकी बातचीत यहाँ दिखाई देगी।', icon: Icons.chat_bubble_outline), PlaceholderScreen(title: 'मम परिचयः', subtitle: 'अपनी शिक्षा, अनुभव और शोध जानकारी जोड़ें।', icon: Icons.person_outline)];
  @override Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: index, children: pages),
    bottomNavigationBar: NavigationBar(backgroundColor: Colors.white, indicatorColor: gold.withOpacity(.28), selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Connections'),
      NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
      NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'Messages'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
    ]),
  );
}

class HomeFeedScreen extends StatelessWidget {
  const HomeFeedScreen({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(titleSpacing: 18, title: Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.menu_book_rounded, color: gold)), const SizedBox(width: 10), const Expanded(child: Text('संस्कृत नेटवर्क', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19)))]),
      actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded)), const SizedBox(width: 6)]),
    body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      TextField(readOnly: true, decoration: InputDecoration(hintText: 'संस्कृत जगत में खोजें...', prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(onPressed: () {}, icon: const Icon(Icons.tune)), contentPadding: const EdgeInsets.symmetric(vertical: 12))),
      const SizedBox(height: 14),
      _createPostCard(context),
      const SizedBox(height: 18),
      const Row(children: [Text('आपके लिए', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy)), Spacer(), Text('नवीनतम पोस्ट', style: TextStyle(color: deepBlue, fontWeight: FontWeight.w600))]),
      const SizedBox(height: 12),
      const PostCard(name: 'डॉ. आर्या शर्मा', role: 'संस्कृत विभाग • सहायक प्राध्यापक', time: '2 घंटे पहले', initials: 'आ', text: 'संस्कृत भाषा केवल अतीत की धरोहर नहीं, अपितु भविष्य के ज्ञान-विज्ञान की भी सशक्त आधारशिला है। आइए, संस्कृत के अध्ययन और अनुसंधान को नई पीढ़ी तक पहुँचाएँ।', tags: '#संस्कृतम्  #अनुसन्धानम्  #शिक्षा'),
      const SizedBox(height: 14),
      const PostCard(name: 'आदित्य मिश्रा', role: 'शोधार्थी • व्याकरण', time: '5 घंटे पहले', initials: 'अ', text: 'पाणिनीय व्याकरण पर अपने नए शोध-कार्य की शुरुआत की है। इस विषय में रुचि रखने वाले विद्वानों से संवाद और सहयोग की अपेक्षा है।', tags: '#पाणिनिः  #व्याकरणम्  #Research'),
      const SizedBox(height: 14),
      const PostCard(name: 'संस्कृत अध्ययन केंद्र', role: 'शैक्षणिक संस्था', time: '1 दिन पहले', initials: 'स', text: 'आगामी सप्ताह ऑनलाइन संस्कृत संभाषण कार्यशाला आयोजित की जा रही है। इच्छुक विद्यार्थी एवं शिक्षक आमंत्रित हैं।', tags: '#कार्यशाला  #संभाषणम्'),
    ]),
  );

  Widget _createPostCard(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.black12)), child: Column(children: [
    Row(children: [const CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)), const SizedBox(width: 10), const Expanded(child: Text('आज आप क्या साझा करना चाहेंगे?', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500))), IconButton(onPressed: () {}, icon: const Icon(Icons.edit_outlined, color: deepBlue))]),
    const Divider(height: 18),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _postAction(Icons.image_outlined, 'Photo', Colors.green), _postAction(Icons.article_outlined, 'Article', deepBlue), _postAction(Icons.event_outlined, 'Event', Colors.deepOrange),
    ]),
  ]));
  Widget _postAction(IconData icon, String label, Color color) => InkWell(onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post creation feature अगली update में जोड़ा जाएगा।'))), child: Row(children: [Icon(icon, color: color, size: 19), const SizedBox(width: 5), Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))]));
}

class PostCard extends StatefulWidget {
  final String name, role, time, initials, text, tags;
  const PostCard({super.key, required this.name, required this.role, required this.time, required this.initials, required this.text, required this.tags});
  @override State<PostCard> createState() => _PostCardState();
}
class _PostCardState extends State<PostCard> {
  bool liked = false;
  int likes = 24;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.black12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [CircleAvatar(backgroundColor: navy, child: Text(widget.initials, style: const TextStyle(color: gold, fontWeight: FontWeight.bold))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(widget.role, style: const TextStyle(fontSize: 12, color: Colors.black54))])), Text(widget.time, style: const TextStyle(fontSize: 11, color: Colors.black45)), const Icon(Icons.more_horiz, color: Colors.black45)]),
    const SizedBox(height: 14), Text(widget.text, style: const TextStyle(fontSize: 14.5, height: 1.45, color: Color(0xFF263238))),
    const SizedBox(height: 10), Text(widget.tags, style: const TextStyle(color: deepBlue, fontWeight: FontWeight.w600, fontSize: 13)),
    const Divider(height: 24),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _action(Icons.thumb_up_alt_outlined, liked ? 'Liked' : 'Like', liked ? deepBlue : Colors.black54, () => setState(() { liked = !liked; likes += liked ? 1 : -1; }), count: '$likes'),
      _action(Icons.mode_comment_outlined, 'Comment', Colors.black54, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Comments feature अगली update में आएगा।')))),
      _action(Icons.share_outlined, 'Share', Colors.black54, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share feature अगली update में आएगा।')))),
    ]),
  ]));
  Widget _action(IconData icon, String label, Color color, VoidCallback onTap, {String? count}) => InkWell(onTap: onTap, child: Row(children: [Icon(icon, size: 18, color: color), const SizedBox(width: 5), Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)), if (count != null) ...[const SizedBox(width: 4), Text(count, style: TextStyle(fontSize: 11, color: color))]]));
}

class PlaceholderScreen extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const PlaceholderScreen({super.key, required this.title, required this.subtitle, required this.icon});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))), body: Center(child: Padding(padding: const EdgeInsets.all(30), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 86, height: 86, decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(24)), child: Icon(icon, size: 42, color: gold)), const SizedBox(height: 20), Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: navy)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, height: 1.4)), const SizedBox(height: 18), const Chip(label: Text('शीघ्रमेव • Coming soon'))]))));
}
