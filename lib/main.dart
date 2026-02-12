import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/password_verification_screen.dart';
import 'screens/set_password_screen.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Love Memory App',
      theme: ThemeData(
        primaryColor: Colors.pink[300],
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: Colors.pink[300],
          secondary: Colors.pinkAccent,
          background: Colors.pink[50],
        ),
        scaffoldBackgroundColor: Colors.pink[50],
        textTheme: GoogleFonts.latoTextTheme(textTheme).copyWith(
          bodyLarge: GoogleFonts.lato(textStyle: textTheme.bodyLarge),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.pink[300],
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: GoogleFonts.greatVibes(fontSize: 32, color: Colors.white),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.pinkAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 24.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
            textStyle: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: GoogleFonts.lato(color: Colors.pink[800]),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(color: Colors.pinkAccent, width: 2),
          ),
        ),
      ),
      home: FutureBuilder(
        future: _checkPassword(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            if (snapshot.hasData && snapshot.data == true) {
              return PasswordVerificationScreen();
            } else {
              return SetPasswordScreen();
            }
          } else {
            // Écran de chargement stylisé
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.pinkAccent),
                    SizedBox(height: 20),
                    Text('Chargement de votre histoire...', style: GoogleFonts.lato(fontSize: 16, color: Colors.grey[600])),
                  ],
                ),
              ),
            );
          }
        },
      ),
    );
  }

  Future<bool> _checkPassword() async {
    final storage = FlutterSecureStorage();
    String? storedPassword = await storage.read(key: 'password');
    return storedPassword != null;
  }
}
