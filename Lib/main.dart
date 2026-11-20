
import 'package:flutter/material.dart';

void main() {
  runApp(const RyanTaxiApp());
}

class RyanTaxiApp extends StatelessWidget {
  const RyanTaxiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RYAN TAXI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101820),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFC928),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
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
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.local_taxi,
                  size: 85,
                  color: Color(0xFFFFC928),
                ),
                const SizedBox(height: 15),
                const Text(
                  'RYAN TAXI',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Taxi-gaaga, meel kasta oo magaalada ah',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 55),
                roleButton(
                  context,
                  'RAKAAB',
                  'Dalbo taxi',
                  Icons.person,
                ),
                const SizedBox(height: 15),
                roleButton(
                  context,
                  'DARAWAL',
                  'Shaqo bilow',
                  Icons.drive_eta,
                ),
                const SizedBox(height: 15),
                roleButton(
                  context,
                  'MAAMULE',
                  'Maamulka RYAN TAXI',
                  Icons.admin_panel_settings,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget roleButton(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 75,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFC928),
          foregroundColor: const Color(0xFF101820),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title - Weli waa la dhisayaa')),
          );
        },
        child: Row(
          children: [
            Icon(icon, size: 30),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  Text(subtitle),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios),
          ],
        ),
      ),
    );
  }
}
