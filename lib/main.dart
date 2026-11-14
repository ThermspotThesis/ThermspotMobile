import 'package:flutter/material.dart'; //flutter ui components
//import 'screens/login/login_screen.dart';
import 'widgets/main_navigation.dart';

//start app
void main() {
  runApp(const ThermspotApp());
}

class ThermspotApp extends StatelessWidget {
  const ThermspotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thermspot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF43C7D9),
        ),
      ),
      //home:const loginScreen(),
      //skip login cuz there is no authentification
      home: const MainNavigation(),
    );
  }
}