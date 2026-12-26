import 'package:flutter/material.dart';

void main() {
  runApp(const SanskritNetworkApp());
}

class SanskritNetworkApp extends StatelessWidget {
  const SanskritNetworkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanskrit Professional Network',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B4513),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFBF5),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFFFFFBF5),
        ),
      ),
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'संस्कृत व्यावसायिक मंच',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance,
                size: 76,
                color: Color(0xFF8B4513),
              ),
              const SizedBox(height: 20),
              const Text(
                'संस्कृतस्य वैश्विकः संगमः',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5D3218),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'संस्कृत-विद्यार्थिनः, आचार्याः, विद्वांसः, शोधकर्तारः, '
                'संस्थाश्च एकस्मिन् व्यावसायिकमञ्चे।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.6),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('अस्य मञ्चस्य निर्माणकार्यं प्रचलति।'),
                    ),
                  );
                },
                icon: const Icon(Icons.rocket_launch),
                label: const Text('शीघ्रमेव'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Sanskrit first • हिन्दी • English',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
