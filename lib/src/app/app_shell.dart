part of '../../main.dart';

final GlobalKey<_MainNavigationState> mainNavigationStateKey =
    GlobalKey<_MainNavigationState>();

/// Universal back handler for non-Home tabs and pushed screens.
/// If a route was pushed, it pops; otherwise it returns to the previous tab.
void handleTabBackNavigation(BuildContext context) {
  if (Navigator.of(context).canPop()) {
    Navigator.of(context).pop();
    return;
  }
  mainNavigationStateKey.currentState?.goBackTab();
}

void switchMainTab(int tabIndex) {
  mainNavigationStateKey.currentState?.selectTab(tabIndex);
}

class SanskritNetworkApp extends StatelessWidget {
  const SanskritNetworkApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: appNavigatorKey,
    debugShowCheckedModeBanner: false,
    title: 'Sanskrit Professional Network',
    builder: (context, child) => ValueListenableBuilder<String>(
      valueListenable: appLanguage,
      builder: (context, language, _) => child ?? const SizedBox.shrink(),
    ),
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
      appBarTheme: const AppBarTheme(
        backgroundColor: cream,
        foregroundColor: navy,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.black12),
        ),
      ),
    ),
    home: const SplashScreen(),
  );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();
  late final Animation<double> scale =
      CurvedAnimation(parent: controller, curve: Curves.easeOutBack);

  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        final signedIn = SupabaseConfig.isConfigured &&
            Supabase.instance.client.auth.currentSession != null;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) =>
                signedIn ? const FirstLoginWelcomeGate() : const LanguageScreen(),
          ),
          (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [navy, blue, Color(0xFF061329)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: scale,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(color: gold.withOpacity(.2), blurRadius: 28),
                  ],
                ),
                child: Image.asset('assets/sanskrit_network_logo.png'),
              ),
            ),
            const SizedBox(height: 24),
            const LocalizedText(
              'संस्कृत व्यावसायिक मंच',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const LocalizedText(
              'ज्ञानम् • संवादः • सहयोगः',
              style: TextStyle(color: gold, fontSize: 16),
            ),
            const SizedBox(height: 30),
            const CircularProgressIndicator(color: gold),
          ],
        ),
      ),
    ),
  );
}

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String selected = appLanguage.value;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 22),
            Center(
              child: Image.asset('assets/sanskrit_network_logo.png', height: 185),
            ),
            const SizedBox(height: 24),
            LocalizedText(
              selected == 'English'
                  ? 'Choose your language'
                  : selected == 'हिन्दी'
                      ? 'अपनी भाषा चुनें'
                      : 'भाषां चिनुत',
              style: const TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 5),
            const LocalizedText(
              'Choose your preferred language',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 20),
            ...['संस्कृतम्', 'हिन्दी', 'English'].map((language) {
              final isSelected = selected == language;
              final isSanskrit = language == 'संस्कृतम्';
              return Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isSelected || isSanskrit ? gold : Colors.black12,
                      width: isSelected ? 2.2 : (isSanskrit ? 1.7 : 1),
                    ),
                  ),
                  tileColor: isSelected
                      ? navy
                      : (isSanskrit ? const Color(0xFFFFF4D6) : Colors.white),
                  leading: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: isSelected ? gold : navy,
                  ),
                  title: Text(
                    language,
                    style: TextStyle(
                      color: isSelected ? Colors.white : navy,
                      fontWeight:
                          isSanskrit ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  trailing: isSanskrit
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? gold.withOpacity(.18) : gold,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Recommended',
                            style: TextStyle(
                              color: isSelected ? gold : navy,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => setState(() => selected = language),
                ),
              );
            }),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: navy),
                onPressed: () async {
                  appLanguage.value = selected;
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('app_language', selected);
                  if (!context.mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const LocalizedText(
                  'Continue  →',
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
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

    // Clear LanguageScreen and LoginScreen from back stack so back never returns here.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const FirstLoginWelcomeGate()),
      (route) => false,
    );
  }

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
          _showMessage(
            'Google sign-in browser open nahi ho saka. Dobara try karein.',
          );
        }
        return;
      }

      _oauthTimeout?.cancel();
      _oauthTimeout = Timer(const Duration(minutes: 2), () {
        if (!mounted || !_oauthInProgress) return;
        _oauthInProgress = false;
        setState(() => busy = false);
        _showMessage(
          'Login complete nahi hua. Browser band karke dobara try karein.',
        );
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

        if (Supabase.instance.client.auth.currentSession != null && mounted) {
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
      await SupabaseAuthService.instance.sendPasswordReset(_email.text);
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
      appBar: AppBar(title: const Text('Sanskrit Network')),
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
          const Text('संस्कृत-जगत के professionals से जुड़ें।'),
          const SizedBox(height: 22),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Login')),
              ButtonSegment(value: true, label: Text('Register')),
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
              style: TextStyle(fontWeight: FontWeight.bold),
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
          TextField(
            controller: _password,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _showPassword ? Icons.visibility_off : Icons.visibility,
                ),
                tooltip: _showPassword ? 'Hide password' : 'Show password',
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
              style: FilledButton.styleFrom(backgroundColor: navy),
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
                  : Text(register ? 'Create Account' : 'Login'),
            ),
          ),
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
            const SizedBox(height: 28),
          ],
          const SizedBox(height: 18),
          Text(
            SupabaseConfig.isConfigured
                ? 'Secure account powered by Supabase Auth.'
                : 'Sign in ke liye Supabase connection zaroori hai.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class FirstLoginWelcomeGate extends StatefulWidget {
  const FirstLoginWelcomeGate({super.key});
  @override
  State<FirstLoginWelcomeGate> createState() => _FirstLoginWelcomeGateState();
}

class _FirstLoginWelcomeGateState extends State<FirstLoginWelcomeGate> {
  bool _checking = true;
  bool _showWelcome = false;

  @override
  void initState() {
    super.initState();
    _checkFirstLogin();
  }

  Future<void> _checkFirstLogin() async {
    final uid = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser?.id
        : null;
    if (uid == null) {
      if (mounted) setState(() => _checking = false);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final key = 'welcome_acknowledged_$uid';
    final seen = prefs.getBool(key) ?? false;
    if (!mounted) return;
    setState(() {
      _checking = false;
      _showWelcome = !seen;
    });
    if (!seen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWelcomeDialog(key));
    }
  }

  Future<void> _showWelcomeDialog(String key) async {
    if (!mounted || !_showWelcome) return;
    final lang = appLanguage.value;
    final isEnglish = lang == 'English';
    final isSanskrit = lang == 'संस्कृतम्';
    final title = isEnglish
        ? 'A heartfelt welcome to Sanskrit Professional Network!'
        : isSanskrit
            ? 'संस्कृत-व्यावसायिक-मञ्चे हार्दिकं स्वागतम्!'
            : '🙏 संस्कृत प्रोफेशनल नेटवर्क में आपका हार्दिक स्वागत है!';
    final paragraphs = isEnglish
        ? 'This platform is a shared space for everyone connected with Sanskrit language, literature, education, research and the Indian knowledge tradition.\n\nYou are welcome to share your thoughts in Sanskrit, Hindi, English or any other language of your choice.\n\nWe humbly request that your posts relate to Sanskrit language, Sanskrit literature, education, research or the wider Sanskrit community.\n\nLet us together carry forward the tradition of knowledge, dialogue and collaboration.'
        : isSanskrit
            ? 'अयं मञ्चः संस्कृतभाषया, साहित्येन, शिक्षया, अनुसन्धाननेन भारतीयज्ञानपरम्परया च सम्बद्धानां सर्वेषां कृते साझा-स्थानम् अस्ति।\n\nभवान् स्वेच्छया संस्कृते, हिन्दीभाषायां, आङ्ग्लभाषायां वा अन्यस्यां भाषायां विचारान् प्रकाशयितुं शक्नोति।\n\nभवतः लेखाः संस्कृतभाषया, संस्कृतसाहित्येन, शिक्षया, अनुसन्धाननेन अथवा संस्कृतजगता सम्बद्धाः भवेयुः इति विनम्रः अनुरोधः।\n\nआगच्छन्तु, ज्ञानस्य संवादस्य सहयोगस्य च परम्परां मिलित्वा अग्रे नयामः।'
            : 'यह मंच संस्कृत भाषा, साहित्य, शिक्षा, शोध और भारतीय ज्ञान परंपरा से जुड़े सभी प्रेमियों के लिए एक साझा मंच है।\n\nयहाँ कोई भी व्यक्ति अपनी पसंद की भाषा में विचार साझा कर सकता है। संस्कृत, हिन्दी, English या किसी भी अन्य भाषा में लिखने के लिए आपका स्वागत है।\n\nहमारा विनम्र अनुरोध है कि आपकी पोस्ट संस्कृत भाषा, संस्कृत साहित्य, शिक्षा, शोध अथवा संस्कृत जगत से संबंधित विषयों पर आधारित हों।\n\nआइए, मिलकर संस्कृत के ज्ञान, संवाद और सहयोग की परंपरा को आगे बढ़ाएँ।';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          title,
          style: const TextStyle(
            color: navy,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                paragraphs,
                style: const TextStyle(color: navy, height: 1.5, fontSize: 14),
              ),
              const SizedBox(height: 15),
              const Text(
                'ज्ञानम् • संवादः • सहयोगः',
                style: TextStyle(
                  color: blue,
                  fontWeight: FontWeight.bold,
                  letterSpacing: .4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () async {
                await (await SharedPreferences.getInstance()).setBool(key, true);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) setState(() => _showWelcome = false);
              },
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: gold,
              ),
              child: Text(
                isEnglish
                    ? 'I Understand'
                    : isSanskrit
                        ? 'अवगतम्'
                        : 'समझ गया',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _checking
      ? const Scaffold(body: Center(child: CircularProgressIndicator()))
      : MainNavigation(key: mainNavigationStateKey);
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  final List<int> _tabHistory = <int>[];
  Timer? _appPresenceTimer;
  int _profileRefreshKey = 0;

  @override
  void initState() {
    super.initState();
    _updateAppPresence();
    _appPresenceTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _updateAppPresence(),
    );
  }

  Future<void> _updateAppPresence() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      await Supabase.instance.client.from('profiles').update({
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
    } catch (e) {
      debugPrint('Presence heartbeat failed: $e');
    }
  }

  @override
  void dispose() {
    _appPresenceTimer?.cancel();
    super.dispose();
  }

  void selectTab(int newIndex) {
    if (newIndex == index) {
      if (newIndex == 2) setState(() => _profileRefreshKey++);
      return;
    }
    setState(() {
      _tabHistory.add(index);
      if (_tabHistory.length > 20) _tabHistory.removeAt(0);
      if (newIndex == 2) _profileRefreshKey++;
      index = newIndex;
    });
  }

  void goBackTab() {
    if (_tabHistory.isNotEmpty) {
      setState(() {
        final previous = _tabHistory.removeLast();
        if (previous == 2) _profileRefreshKey++;
        index = previous;
      });
    } else if (index != 0) {
      setState(() => index = 0);
    }
  }

  List<Widget> get pages => [
    const HomeFeedScreen(),
    const ConnectionsScreen(),
    ProfessionalProfileScreen(key: ValueKey(_profileRefreshKey)),
    const MessagesScreen(),
    const JobsScreen(),
  ];

  void _openSettings() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  Widget _drawerItem(IconData icon, String title, int destination, {String? subtitle}) =>
      ListTile(
        leading: Icon(icon, color: navy),
        title: Text(
          title,
          style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle == null ? null : LocalizedText(subtitle),
        selected: index == destination,
        selectedTileColor: gold.withOpacity(.18),
        onTap: () {
          Navigator.pop(context);
          selectTab(destination);
        },
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: index == 0 && _tabHistory.isEmpty,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (mainNavigationScaffoldKey.currentState?.isDrawerOpen == true) {
        Navigator.pop(context);
        return;
      }
      goBackTab();
    },
    child: Scaffold(
      key: mainNavigationScaffoldKey,
      drawer: Drawer(
        backgroundColor: cream,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [navy, blue]),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Image.asset(
                        'assets/sanskrit_network_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const LocalizedText(
                      'Sanskrit Professional Network',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const LocalizedText(
                      'ज्ञानम् • संवादः • सहयोगः',
                      style: TextStyle(color: gold, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _drawerItem(Icons.home_outlined, tr('Home Feed'), 0),
                    _drawerItem(
                      Icons.person_outline,
                      tr('My Profile & Portfolio'),
                      2,
                    ),
                    ListTile(
                      leading: const Icon(Icons.auto_awesome, color: navy),
                      title: const LocalizedText(
                        'Sanskrit AI Assistant',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LocalizedText(
                        'व्याकरण • अनुवाद • श्लोक • अध्ययन',
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SanskritAIAssistantScreen(),
                          ),
                        );
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.bookmark_outline, color: navy),
                      title: const LocalizedText(
                        'Saved Posts',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SavedPostsScreen(),
                          ),
                        );
                      },
                    ),
                    _drawerItem(
                      Icons.work_outline,
                      tr('Jobs & Opportunities'),
                      4,
                      subtitle: 'नौकरी • अवसर • आवेदन',
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.event_available_outlined,
                        color: navy,
                      ),
                      title: const LocalizedText(
                        'Events & Competitions',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LocalizedText('कार्यक्रम • प्रतियोगिताएँ'),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EventsCompetitionsScreen(),
                          ),
                        );
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.campaign_outlined, color: navy),
                      title: const LocalizedText(
                        'Official Messages',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const LocalizedText(
                        'सूचनाएँ • अभियान • ऐप अपडेट',
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const OfficialMessagesScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 22),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined, color: navy),
                      title: const LocalizedText(
                        'Settings',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _openSettings,
                    ),
                    ListTile(
                      leading: const Icon(Icons.info_outline, color: navy),
                      title: const LocalizedText(
                        'About the Platform',
                        style: TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AboutPlatformScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(14),
                child: LocalizedText(
                  'Version 1.0 • Sanskrit Professional Network',
                  style: TextStyle(color: Colors.black45, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: selectTab,
          backgroundColor: Colors.white,
          indicatorColor: gold.withOpacity(.25),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: tr('Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline),
              selectedIcon: const Icon(Icons.people),
              label: tr('Connections'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: tr('Profile'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.chat_bubble_outline),
              selectedIcon: const Icon(Icons.chat),
              label: tr('Messages'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.work_outline),
              selectedIcon: const Icon(Icons.work),
              label: tr('Jobs'),
            ),
          ],
        ),
      ),
    ),
  );
}
