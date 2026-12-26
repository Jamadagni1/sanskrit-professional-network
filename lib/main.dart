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
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sanskrit Professional Network',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: deepBlue, primary: deepBlue),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.black12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: gold, width: 1.5)),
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

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..forward();
  late final Animation<double> scale = CurvedAnimation(parent: controller, curve: Curves.easeOutBack);

  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LanguageScreen()));
    });
  }

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [navy, deepBlue, Color(0xFF061329)])),
        child: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ScaleTransition(scale: scale, child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 34),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: gold.withOpacity(.22), blurRadius: 35, spreadRadius: 4)]),
            clipBehavior: Clip.antiAlias,
            child: Image.asset('assets/sanskrit_network_logo.png', fit: BoxFit.contain),
          )),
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
}

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String selected = 'संस्कृतम्';
  final options = const ['संस्कृतम्', 'हिन्दी', 'English'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 24),
          Center(child: Image.asset('assets/sanskrit_network_logo.png', height: 190)),
          const SizedBox(height: 26),
          const Text('भाषां चिनुत', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 6),
          const Text('Choose your preferred language', style: TextStyle(color: Colors.black54, fontSize: 15)),
          const SizedBox(height: 22),
          ...options.map((lang) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => selected = lang),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
                decoration: BoxDecoration(color: selected == lang ? navy : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: selected == lang ? gold : Colors.black12, width: selected == lang ? 2 : 1)),
                child: Row(children: [
                  Icon(selected == lang ? Icons.radio_button_checked : Icons.radio_button_off, color: selected == lang ? gold : Colors.black38),
                  const SizedBox(width: 14),
                  Text(lang, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: selected == lang ? Colors.white : navy)),
                  const Spacer(),
                  if (selected == lang) const Icon(Icons.check_circle, color: gold),
                ]),
              ),
            ),
          )),
          const Spacer(),
          SizedBox(width: double.infinity, height: 54, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LoginScreen(language: selected))),
            child: const Text('आगे बढ़ें  →', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          )),
          const SizedBox(height: 12),
        ]),
      )),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final String language;
  const LoginScreen({super.key, required this.language});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String role = 'विद्यार्थी';
  bool isRegister = false;
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() { nameController.dispose(); emailController.dispose(); passwordController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: cream, elevation: 0, title: const Text('Sanskrit Network', style: TextStyle(color: navy, fontWeight: FontWeight.bold))),
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 14, 22, 28), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('स्वागतम्!', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: navy)),
        const SizedBox(height: 5),
        const Text('संस्कृत-जगतः व्यावसायिकैः सह जुड्यताम्।', style: TextStyle(fontSize: 15, color: Colors.black54)),
        const SizedBox(height: 24),
        Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: Row(children: [
          _tab('Login', !isRegister, () => setState(() => isRegister = false)),
          _tab('Register', isRegister, () => setState(() => isRegister = true)),
        ])),
        const SizedBox(height: 22),
        const Text('आपकी भूमिका चुनें', style: TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: ['विद्यार्थी', 'शिक्षक', 'शोधकर्ता', 'आचार्य', 'लेखक', 'अन्य'].map((r) => ChoiceChip(
          label: Text(r), selected: role == r, selectedColor: gold.withOpacity(.35),
          onSelected: (_) => setState(() => role = r),
        )).toList()),
        const SizedBox(height: 18),
        if (isRegister) ...[
          TextField(controller: nameController, decoration: const InputDecoration(labelText: 'पूरा नाम', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 13),
        ],
        TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email या मोबाइल नंबर', prefixIcon: Icon(Icons.alternate_email))),
        const SizedBox(height: 13),
        TextField(controller: passwordController, obscureText: true, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
        const SizedBox(height: 22),
        SizedBox(width: double.infinity, height: 54, child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('यह अभी Demo UI है। वास्तविक Login/Registration बाद में जोड़ा जाएगा।'))),
          child: Text(isRegister ? 'Create Account' : 'Login', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        )),
        const SizedBox(height: 16),
        const Center(child: Text('Sanskrit first  •  हिन्दी  •  English', style: TextStyle(color: Colors.black45))),
      ]))),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(11),
    child: Container(padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: active ? navy : Colors.transparent, borderRadius: BorderRadius.circular(11)), child: Center(child: Text(label, style: TextStyle(color: active ? Colors.white : navy, fontWeight: FontWeight.bold)))),
  ));
}
