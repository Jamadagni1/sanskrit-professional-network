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
    const ProfessionalProfileScreen(),
    const MessagesScreen(),
    const SimpleScreen(
      title: 'Jobs',
      subtitle: 'संस्कृत क्षेत्र की नौकरियाँ और अवसर यहाँ दिखाई देंगे।',
      icon: Icons.work_outline,
    ),
  ];
  @override Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: index, children: pages),
    bottomNavigationBar: NavigationBarTheme(
      data: NavigationBarThemeData(
        labelTextStyle: MaterialStateProperty.all(
          const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ),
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



class DemoChat {
  final String name, role, lastMessage, time;
  final int unread;
  final Color avatarColor;
  DemoChat(this.name, this.role, this.lastMessage, this.time, this.unread, this.avatarColor);
}

class ChatMessage {
  final String text, time;
  final bool mine;
  ChatMessage(this.text, this.time, this.mine);
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  String query = '';
  final chats = <DemoChat>[
    DemoChat('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक • BHU', 'शोधपत्र का संदर्भ भेज रही हूँ।', '10:42', 2, const Color(0xFF315A86)),
    DemoChat('आदित्य मिश्रा', 'शोधार्थी • दिल्ली विश्वविद्यालय', 'धन्यवाद! बहुत उपयोगी जानकारी है।', '09:18', 0, const Color(0xFF8A5A36)),
    DemoChat('प्रो. मीरा नायर', 'प्राध्यापक • केन्द्रीय संस्कृत विश्वविद्यालय', 'कल की संगोष्ठी के विषय में...', 'कल', 1, const Color(0xFF6B568D)),
    DemoChat('आचार्य विवेक शास्त्री', 'आचार्य • हरिद्वार', 'ॐ नमः। कक्षा का समय निश्चित है।', 'सोम', 0, const Color(0xFF47745B)),
    DemoChat('काव्या जोशी', 'अनुवादक एवं लेखिका', 'आपका अनुवाद बहुत अच्छा लगा।', 'रवि', 0, const Color(0xFF9A5872)),
  ];

  @override Widget build(BuildContext context) {
    final visible = chats.where((c) => '${c.name} ${c.role}'.toLowerCase().contains(query.toLowerCase())).toList();
    final unreadTotal = chats.fold<int>(0, (sum, c) => sum + c.unread);
    return Scaffold(
      appBar: AppBar(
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
                  leading: CircleAvatar(radius: 26, backgroundColor: chat.avatarColor, child: Text(chat.name.substring(0, 1), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold))),
                  title: Text(chat.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)),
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

  @override void initState() {
    super.initState();
    messages = [
      ChatMessage('नमस्ते! संस्कृत शोध मंच पर आपका स्वागत है।', '10:30', false),
      ChatMessage('नमस्ते। मैं आपके शोधकार्य के बारे में जानना चाहता/चाहती हूँ।', '10:33', true),
      ChatMessage(widget.chat.lastMessage, widget.chat.time, false),
    ];
  }

  @override void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.add(ChatMessage(text, TimeOfDay.now().format(context), true));
      controller.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: Row(children: [
        CircleAvatar(backgroundColor: widget.chat.avatarColor, child: Text(widget.chat.name.substring(0, 1), style: const TextStyle(color: Colors.white))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.chat.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
          Text(widget.chat.role, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Colors.black54)),
        ])),
      ]),
    ),
    body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), color: gold.withOpacity(.15), child: const Text('यह demo बातचीत है • संदेश केवल इसी डिवाइस सत्र में दिखेंगे', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: navy))),
      Expanded(child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(14),
        itemCount: messages.length,
        itemBuilder: (context, index) {
          final m = messages[index];
          return Align(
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
                Align(alignment: Alignment.centerLeft, child: Text(m.text, style: TextStyle(color: m.mine ? Colors.white : navy, fontSize: 14))),
                const SizedBox(height: 4),
                Text(m.time, style: TextStyle(color: m.mine ? Colors.white60 : Colors.black38, fontSize: 9)),
              ]),
            ),
          );
        },
      )),
      SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
        child: Row(children: [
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
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Emoji विकल्प जल्द आएगा।')),
                  );
                },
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
    NetworkPerson('डॉ. आर्या शर्मा', 'सहायक प्राध्यापक', 'काशी हिन्दू विश्वविद्यालय', 'संस्कृत साहित्य • काव्यशास्त्र', 'वाराणसी', connected: true),
    NetworkPerson('आदित्य मिश्रा', 'शोधार्थी', 'दिल्ली विश्वविद्यालय', 'पाणिनीय व्याकरण • भाषा-विज्ञान', 'दिल्ली'),
    NetworkPerson('प्रो. मीरा नायर', 'प्राध्यापक', 'केन्द्रीय संस्कृत विश्वविद्यालय', 'वेद • दर्शन • अनुसन्धान', 'नई दिल्ली'),
    NetworkPerson('आचार्य विवेक शास्त्री', 'आचार्य', 'गुरुकुल संस्कृत महाविद्यालय', 'वेदाध्ययन • संस्कृत संभाषण', 'हरिद्वार'),
    NetworkPerson('काव्या जोशी', 'अनुवादक एवं लेखिका', 'स्वतंत्र शोधकर्ता', 'अनुवाद • संस्कृत कम्प्यूटेशन', 'पुणे'),
    NetworkPerson('डॉ. नितिन कुलकर्णी', 'शोधकर्ता', 'राष्ट्रीय संस्कृत संस्थान', 'न्याय दर्शन • पाण्डुलिपि अध्ययन', 'जयपुर'),
    NetworkPerson('संस्कृत अध्ययन केंद्र', 'शैक्षणिक संस्था', 'स्वतंत्र संस्था', 'शिक्षा • ऑनलाइन पाठ्यक्रम', 'भारत'),
    NetworkPerson('राघव त्रिपाठी', 'विद्यार्थी', 'सम्पूर्णानन्द संस्कृत विश्वविद्यालय', 'ज्योतिष • धर्मशास्त्र', 'वाराणसी'),
    NetworkPerson('प्रो. शालिनी वर्मा', 'विभागाध्यक्ष', 'राजस्थान संस्कृत विश्वविद्यालय', 'मीमांसा • वेद अध्ययन', 'जयपुर'),
    NetworkPerson('माधव शुक्ल', 'कवि एवं लेखक', 'स्वतंत्र लेखक', 'संस्कृत काव्य • रचनात्मक लेखन', 'लखनऊ'),
    NetworkPerson('डॉ. स्नेहा रेड्डी', 'सहायक प्राध्यापक', 'उस्मानिया विश्वविद्यालय', 'संस्कृत नाटक • साहित्य', 'हैदराबाद'),
    NetworkPerson('भारतीय संस्कृत शोध परिषद्', 'शोध संस्था', 'राष्ट्रीय संस्था', 'शोध • पाण्डुलिपि • प्रकाशन', 'नई दिल्ली'),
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
          CircleAvatar(radius: 25, backgroundColor: navy, child: Text(p.name.substring(0, 1), style: const TextStyle(color: gold, fontSize: 19, fontWeight: FontWeight.bold))),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 15)),
            Text(p.role, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 3),
            Text(p.institution, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            Text(p.location, style: const TextStyle(fontSize: 11, color: Colors.black45)),
          ])),
          IconButton(
            tooltip: 'प्रोफ़ाइल विवरण',
            onPressed: () => _showDetails(p),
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
            onPressed: () => setState(() => p.following = !p.following),
            icon: Icon(p.following ? Icons.check : Icons.add, size: 17),
            label: Text(p.following ? 'Following' : 'Follow'),
            style: OutlinedButton.styleFrom(foregroundColor: navy),
          )),
          const SizedBox(width: 9),
          Expanded(child: FilledButton.icon(
            onPressed: () => setState(() => p.connected = !p.connected),
            icon: Icon(p.connected ? Icons.check : Icons.person_add_alt_1, size: 17),
            label: Text(p.connected ? 'Connected' : 'Connect'),
            style: FilledButton.styleFrom(backgroundColor: navy),
          )),
        ]),
      ]),
    ),
  );

  void _showDetails(NetworkPerson p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(radius: 29, backgroundColor: navy, child: Text(p.name.substring(0, 1), style: const TextStyle(color: gold, fontSize: 22))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: navy)),
                Text(p.role, style: const TextStyle(color: Colors.black54)),
              ])),
            ]),
            const Divider(height: 25),
            _detailLine(Icons.account_balance_outlined, p.institution),
            _detailLine(Icons.location_on_outlined, p.location),
            _detailLine(Icons.auto_awesome_outlined, p.expertise),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: navy),
              onPressed: () { setState(() => p.connected = !p.connected); Navigator.pop(context); },
              child: Text(p.connected ? 'Connected' : 'Connect'),
            )),
            const SizedBox(height: 8),
            const Text('यह demo directory है। वास्तविक प्रोफ़ाइल डेटा बाद में जोड़ा जाएगा।', style: TextStyle(fontSize: 11, color: Colors.black45)),
          ]),
        ),
      ),
    );
  }

  Widget _detailLine(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: Row(children: [Icon(icon, size: 19, color: blue), const SizedBox(width: 10), Expanded(child: Text(value))]),
  );
}

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});
  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final List<Widget> posts = [
    const FeedPost(
      name: 'डॉ. आर्या शर्मा',
      role: 'संस्कृत विभाग • सहायक प्राध्यापक',
      text: 'संस्कृत भाषा केवल अतीत की धरोहर नहीं, अपितु भविष्य के ज्ञान-विज्ञान की भी सशक्त आधारशिला है। आइए, संस्कृत के अध्ययन और अनुसंधान को नई पीढ़ी तक पहुँचाएँ।',
      tags: '#संस्कृतम्  #अनुसन्धानम्  #शिक्षा',
    ),
    const FeedPost(
      name: 'आदित्य मिश्रा',
      role: 'शोधार्थी • व्याकरण',
      text: 'पाणिनीय व्याकरण पर अपने नए शोध-कार्य की शुरुआत की है। इस विषय में रुचि रखने वाले विद्वानों से संवाद और सहयोग की अपेक्षा है।',
      tags: '#पाणिनिः  #व्याकरणम्',
    ),
    const FeedPost(
      name: 'संस्कृत अध्ययन केंद्र',
      role: 'शैक्षणिक संस्था',
      text: 'आगामी सप्ताह ऑनलाइन संस्कृत संभाषण कार्यशाला आयोजित की जा रही है। इच्छुक विद्यार्थी एवं शिक्षक आमंत्रित हैं।',
      tags: '#कार्यशाला  #संभाषणम्',
    ),
  ];

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfessionalSearchScreen()),
    );
  }

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Notifications'),
        content: const Text('अभी आपके लिए कोई नई सूचना नहीं है।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ठीक है'),
          ),
        ],
      ),
    );
  }

  void _showCreatePost(String type) {
    final controller = TextEditingController();
    final heading = type == 'Photo'
        ? 'Photo साझा करें'
        : type == 'Article'
            ? 'Article लिखें'
            : type == 'Event'
                ? 'Event साझा करें'
                : 'आज आप क्या साझा करना चाहेंगे?';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 22, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(heading, style: const TextStyle(
              fontSize: 19, fontWeight: FontWeight.bold, color: navy,
            )),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'अपनी बात यहाँ लिखें...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: navy),
                icon: const Icon(Icons.send),
                label: const Text('Share Post'),
                onPressed: () {
                  final text = controller.text.trim();
                  if (text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('पहले कुछ लिखें।')),
                    );
                    return;
                  }
                  setState(() {
                    posts.insert(0, FeedPost(
                      name: 'आप',
                      role: 'Sanskrit Professional Network सदस्य',
                      text: text,
                      tags: type == 'Post' ? '#संस्कृतम्' : '#$type  #संस्कृतम्',
                    ));
                  });
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('आपकी पोस्ट Feed में साझा हो गई।')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      controller.dispose();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    readOnly: true,
                    onTap: _openSearch,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      hintText: 'संस्कृत जगत में खोजें...',
                      prefixIcon: Icon(Icons.search, size: 21),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: IconButton(
                  tooltip: 'Notifications',
                  onPressed: _showNotifications,
                  icon: const Icon(Icons.notifications_none, color: navy),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _showCreatePost('Post'),
                    child: const Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: navy,
                          child: Icon(Icons.person, color: gold),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'आज आप क्या साझा करना चाहेंगे?',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ),
                        Icon(Icons.edit_outlined, color: blue),
                      ],
                    ),
                  ),
                  const Divider(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      TextButton.icon(
                        onPressed: () => _showCreatePost('Photo'),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('Photo'),
                      ),
                      TextButton.icon(
                        onPressed: () => _showCreatePost('Article'),
                        icon: const Icon(Icons.article_outlined),
                        label: const Text('Article'),
                      ),
                      TextButton.icon(
                        onPressed: () => _showCreatePost('Event'),
                        icon: const Icon(Icons.event_outlined),
                        label: const Text('Event'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'आपके लिए',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: navy),
          ),
          const SizedBox(height: 10),
          ...posts,
        ],
      ),
    ),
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
