// ==================== V8 PART 1 START ====================

import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SanskritNetworkApp());
}

const Color navy = Color(0xFF142B4A);
const Color gold = Color(0xFFD4AF37);
const Color lightBackground = Color(0xFFF7F8FA);

class SanskritNetworkApp extends StatelessWidget {
  const SanskritNetworkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanskrit Professional Network',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: lightBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: navy,
          primary: navy,
          secondary: gold,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    _controller.forward();

    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LanguageSelectionScreen(),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      body: Center(
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 115,
                width: 115,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                padding: const EdgeInsets.all(15),
                child: Image.asset(
                  'assets/sanskrit_network_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.menu_book_rounded,
                    size: 65,
                    color: navy,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'संस्कृत नेटवर्क',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sanskrit Professional Network',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('भाषा चुनें')),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'अपनी पसंदीदा भाषा चुनें',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 25),
            _languageButton(context, 'संस्कृतम्', 'संस्कृत'),
            _languageButton(context, 'हिन्दी', 'Hindi'),
            _languageButton(context, 'English', 'English'),
          ],
        ),
      ),
    );
  }

  Widget _languageButton(
    BuildContext context,
    String title,
    String language,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 13),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        onPressed: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => LoginScreen(language: language),
            ),
          );
        },
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  final String language;

  const LoginScreen({
    super.key,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final nameController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('Welcome')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const Icon(
                Icons.account_circle_rounded,
                size: 85,
                color: navy,
              ),
              const SizedBox(height: 18),
              const Text(
                'Sanskrit Professional Network',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'अपना नाम लिखें',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MainNavigation(),
                      ),
                    );
                  },
                  child: const Text('Continue'),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Selected language: $language',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== MAIN NAVIGATION ====================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    const HomeFeedScreen(),
    const ConnectionsScreen(),
    const ProfessionalProfileScreen(),
    const MessagesScreen(),
    const JobsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Connections',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work),
            label: 'Jobs',
          ),
        ],
      ),
    );
  }
}

// ==================== V8 PART 1 END ====================
// ==================== V8 PART 2 START ====================

// ==================== CONNECTIONS SCREEN ====================

class ConnectionsScreen extends StatelessWidget {
  const ConnectionsScreen({super.key});

  final List<Map<String, String>> connections = const [
    {
      'name': 'आचार्य राहुल शर्मा',
      'role': 'संस्कृत अध्यापक',
      'initial': 'र',
    },
    {
      'name': 'डॉ. प्रिया मिश्रा',
      'role': 'संस्कृत शोधकर्ता',
      'initial': 'प',
    },
    {
      'name': 'पंडित अमित शास्त्री',
      'role': 'कर्मकाण्ड विशेषज्ञ',
      'initial': 'अ',
    },
    {
      'name': 'आचार्य विवेक त्रिपाठी',
      'role': 'संस्कृत साहित्य',
      'initial': 'वि',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Connections',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          const Text(
            'आपके संस्कृत नेटवर्क के सदस्य',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),
          ...connections.map((person) {
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: navy,
                  child: Text(
                    person['initial']!,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(
                  person['name']!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(person['role']!),
                trailing: OutlinedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Connection request भेजने की सुविधा जल्द आएगी।'),
                      ),
                    );
                  },
                  child: const Text('Connect'),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ==================== CHAT DATA ====================

class DemoChat {
  final String name;
  final String message;
  final String time;
  final String initial;

  const DemoChat({
    required this.name,
    required this.message,
    required this.time,
    required this.initial,
  });
}

class ChatMessage {
  final String text;
  final bool mine;
  final String time;

  ChatMessage({
    required this.text,
    required this.mine,
    required this.time,
  });
}

// ==================== MESSAGES SCREEN ====================

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final List<DemoChat> chats = const [
    DemoChat(
      name: 'आचार्य राहुल शर्मा',
      message: 'नमस्ते! कैसे हैं?',
      time: '10:30',
      initial: 'र',
    ),
    DemoChat(
      name: 'डॉ. प्रिया मिश्रा',
      message: 'आपका लेख अच्छा लगा।',
      time: '09:15',
      initial: 'प',
    ),
    DemoChat(
      name: 'पंडित अमित शास्त्री',
      message: 'धन्यवाद।',
      time: 'कल',
      initial: 'अ',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: chats.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final chat = chats[index];

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 6,
            ),
            leading: CircleAvatar(
              radius: 25,
              backgroundColor: navy,
              child: Text(
                chat.initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ),
            title: Text(
              chat.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              chat.message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              chat.time,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DemoChatScreen(chat: chat),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ==================== CHAT SCREEN ====================

class DemoChatScreen extends StatefulWidget {
  final DemoChat chat;

  const DemoChatScreen({
    super.key,
    required this.chat,
  });

  @override
  State<DemoChatScreen> createState() => _DemoChatScreenState();
}

class _DemoChatScreenState extends State<DemoChatScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final List<ChatMessage> _messages = [];

  void _sendMessage() {
    final text = _messageController.text.trim();

    if (text.isEmpty) return;

    setState(() {
      _messages.add(
        ChatMessage(
          text: text,
          mine: true,
          time: TimeOfDay.now().format(context),
        ),
      );
    });

    _messageController.clear();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: navy,
              child: Text(
                widget.chat.initial,
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.chat.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text(
                      'बातचीत शुरू करें।',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];

                      return Align(
                        alignment: message.mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.78,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: message.mine
                                ? navy
                                : Colors.white,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                message.text,
                                style: TextStyle(
                                  color: message.mine
                                      ? Colors.white
                                      : Colors.black87,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                message.time,
                                style: TextStyle(
                                  color: message.mine
                                      ? Colors.white70
                                      : Colors.grey,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'सन्देश लिखें...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 7),
                CircleAvatar(
                  backgroundColor: navy,
                  child: IconButton(
                    onPressed: _sendMessage,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== PROFESSIONAL SEARCH ====================

class ProfessionalSearchScreen extends StatefulWidget {
  const ProfessionalSearchScreen({super.key});

  @override
  State<ProfessionalSearchScreen> createState() =>
      _ProfessionalSearchScreenState();
}

class _ProfessionalSearchScreenState
    extends State<ProfessionalSearchScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final List<Map<String, String>> professionals = const [
    {
      'name': 'आचार्य राहुल शर्मा',
      'role': 'संस्कृत अध्यापक',
      'place': 'वाराणसी',
    },
    {
      'name': 'डॉ. प्रिया मिश्रा',
      'role': 'शोधकर्ता',
      'place': 'दिल्ली',
    },
    {
      'name': 'पंडित अमित शास्त्री',
      'role': 'कर्मकाण्ड विशेषज्ञ',
      'place': 'प्रयागराज',
    },
    {
      'name': 'आचार्य विवेक त्रिपाठी',
      'role': 'संस्कृत साहित्यकार',
      'place': 'लखनऊ',
    },
  ];

  String query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = professionals.where((person) {
      final search = query.toLowerCase();

      return person.values.any(
        (value) => value.toLowerCase().contains(search),
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Professional Search'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  query = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'नाम, विषय या शहर खोजें...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      query = '';
                    });
                  },
                  icon: const Icon(Icons.close),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('कोई सदस्य नहीं मिला।'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final person = filtered[index];

                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: navy,
                            child: Icon(
                              Icons.person,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            person['name']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            '${person['role']} • ${person['place']}',
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ==================== V8 PART 2 END ====================
// ==================== V8 PART 3 START ====================

// ==================== HOME FEED SCREEN ====================

class LocalFeedPost {
  final String text;
  final String type;
  final String time;

  LocalFeedPost({
    required this.text,
    required this.type,
    required this.time,
  });
}

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  final List<LocalFeedPost> _posts = [
    LocalFeedPost(
      text: 'संस्कृत भाषा हमारी संस्कृति और ज्ञान की अमूल्य धरोहर है।',
      type: 'Article',
      time: 'आज',
    ),
    LocalFeedPost(
      text: 'सभी संस्कृत प्रेमियों का संस्कृत नेटवर्क में स्वागत है!',
      type: 'Post',
      time: 'कल',
    ),
  ];

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfessionalSearchScreen(),
      ),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationsScreen(),
      ),
    );
  }

  void _openCreatePost(String type) {
    final controller = TextEditingController();

    String title;

    switch (type) {
      case 'Photo':
        title = 'Photo पोस्ट बनाएं';
        break;
      case 'Article':
        title = 'Article लिखें';
        break;
      case 'Event':
        title = 'Event साझा करें';
        break;
      default:
        title = 'नई पोस्ट बनाएं';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 22,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                minLines: 4,
                maxLines: 7,
                maxLength: 2000,
                decoration: InputDecoration(
                  hintText: type == 'Event'
                      ? 'अपने कार्यक्रम की जानकारी लिखें...'
                      : type == 'Article'
                          ? 'अपना लेख यहां लिखें...'
                          : 'आप क्या साझा करना चाहेंगे?',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
              if (type == 'Photo')
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'फोटो अपलोड की सुविधा अगले अपडेट में जोड़ी जाएगी। अभी आप पोस्ट का विवरण लिख सकते हैं।',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    final text = controller.text.trim();

                    if (text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('पहले कुछ लिखें।'),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      _posts.insert(
                        0,
                        LocalFeedPost(
                          text: text,
                          type: type,
                          time: 'अभी',
                        ),
                      );
                    });

                    Navigator.pop(sheetContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('आपकी पोस्ट साझा कर दी गई है।'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.send),
                  label: const Text('पोस्ट साझा करें'),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      controller.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 62,
        titleSpacing: 15,
        title: SizedBox(
          height: 42,
          child: TextField(
            readOnly: true,
            onTap: _openSearch,
            decoration: InputDecoration(
              hintText: 'संस्कृत जगत में खोजें...',
              hintStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(
                Icons.search,
                size: 21,
              ),
              contentPadding: EdgeInsets.zero,
              filled: true,
              fillColor: lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(25),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _openNotifications,
            icon: const Icon(
              Icons.notifications_none_rounded,
              size: 27,
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.white,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'आज आप क्या साझा करना चाहेंगे?',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      _createButton(
                        icon: Icons.photo_camera_outlined,
                        label: 'Photo',
                        color: Colors.green,
                        onTap: () => _openCreatePost('Photo'),
                      ),
                      _createButton(
                        icon: Icons.article_outlined,
                        label: 'Article',
                        color: Colors.blue,
                        onTap: () => _openCreatePost('Article'),
                      ),
                      _createButton(
                        icon: Icons.event_outlined,
                        label: 'Event',
                        color: Colors.orange,
                        onTap: () => _openCreatePost('Event'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Latest Updates',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          ..._posts.map(
            (post) => FeedPost(
              text: post.text,
              type: post.type,
              time: post.time,
            ),
          ),
        ],
      ),
    );
  }

  Widget _createButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== FEED POST ====================

class FeedPost extends StatefulWidget {
  final String text;
  final String type;
  final String time;

  const FeedPost({
    super.key,
    required this.text,
    this.type = 'Post',
    this.time = 'आज',
  });

  @override
  State<FeedPost> createState() => _FeedPostState();
}

class _FeedPostState extends State<FeedPost> {
  bool liked = false;
  int likes = 12;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: navy,
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'संस्कृत नेटवर्क सदस्य',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Sanskrit Professional',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  widget.time,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            if (widget.type != 'Post')
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  widget.type.toUpperCase(),
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            Text(
              widget.text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        liked = !liked;
                        likes += liked ? 1 : -1;
                      });
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          liked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: liked ? Colors.red : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Like $likes',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Comments सुविधा जल्द आएगी।'),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.comment_outlined,
                          color: Colors.grey,
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Comment',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Share सुविधा जल्द आएगी।'),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.share_outlined,
                          color: Colors.grey,
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Share',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== PROFILE SCREEN ====================

class ProfessionalProfileScreen extends StatelessWidget {
  const ProfessionalProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile settings जल्द आएंगी।'),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        children: [
          Container(
            color: navy,
            padding: const EdgeInsets.all(25),
            child: const Column(
              children: [
                CircleAvatar(
                  radius: 43,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person,
                    size: 48,
                    color: navy,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Your Name',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Sanskrit Professional',
                  style: TextStyle(
                    color: Colors.white70,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'संस्कृत भाषा एवं साहित्य के प्रति समर्पित',
                  style: TextStyle(
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _profileOption(
            icon: Icons.person_outline,
            title: 'Edit Profile',
            subtitle: 'अपनी व्यक्तिगत जानकारी अपडेट करें',
          ),
          _profileOption(
            icon: Icons.school_outlined,
            title: 'Education',
            subtitle: 'अपनी शिक्षा और योग्यता जोड़ें',
          ),
          _profileOption(
            icon: Icons.work_outline,
            title: 'Experience',
            subtitle: 'अपना कार्य अनुभव जोड़ें',
          ),
          _profileOption(
            icon: Icons.article_outlined,
            title: 'My Posts',
            subtitle: 'अपनी साझा की गई पोस्ट देखें',
          ),
          _profileOption(
            icon: Icons.people_outline,
            title: 'My Connections',
            subtitle: 'अपने नेटवर्क के सदस्यों को देखें',
          ),
        ],
      ),
    );
  }

  Widget _profileOption({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEAF0F7),
        child: Icon(icon, color: navy),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 15,
      ),
      onTap: () {},
    );
  }
}

// ==================== JOBS SCREEN ====================

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Jobs & Opportunities',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.work_outline,
                  color: gold,
                  size: 38,
                ),
                SizedBox(height: 12),
                Text(
                  'संस्कृत क्षेत्र में नए अवसर खोजें',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Teaching, Research, Writing और अन्य अवसर जल्द यहां उपलब्ध होंगे।',
                  style: TextStyle(
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Explore Opportunities',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 12),
          _jobCard(
            icon: Icons.school_outlined,
            title: 'Teaching Jobs',
            subtitle: 'संस्कृत अध्यापक एवं प्रोफेसर',
          ),
          _jobCard(
            icon: Icons.menu_book_outlined,
            title: 'Research Opportunities',
            subtitle: 'संस्कृत शोध एवं प्रोजेक्ट',
          ),
          _jobCard(
            icon: Icons.edit_note,
            title: 'Writing Opportunities',
            subtitle: 'लेखन, संपादन एवं अनुवाद',
          ),
          _jobCard(
            icon: Icons.account_balance_outlined,
            title: 'Institutional Jobs',
            subtitle: 'संस्कृत संस्थानों में अवसर',
          ),
        ],
      ),
    );
  }

  Widget _jobCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 11),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF0F7),
          child: Icon(icon, color: navy),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 15,
        ),
        onTap: () {},
      ),
    );
  }
}

// ==================== NOTIFICATIONS SCREEN ====================

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none,
              size: 65,
              color: Colors.grey,
            ),
            SizedBox(height: 12),
            Text(
              'अभी कोई नई Notification नहीं है।',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== V8 PART 3 END ====================
