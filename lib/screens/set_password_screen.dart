import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:love_app/screens/home_screen.dart';
import 'package:pinput/pinput.dart';

class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key});

  @override
  _SetPasswordScreenState createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _pinController = TextEditingController();
  final _storage = const FlutterSecureStorage();
  String _message = '';

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _savePasswordAndNavigate(String password) async {
    await _storage.write(key: 'password', value: password);
    setState(() {
      _message = 'Date enregistrée ! Redirection...';
    });

    // Navigate to HomeScreen after a short delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 56,
      height: 60,
      textStyle: GoogleFonts.lato(fontSize: 22, color: Colors.pink.shade800),
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.transparent),
      ),
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.pink.shade100, Colors.red.shade200],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Beating heart animation
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Icon(Icons.favorite, color: Colors.white, size: 100),
                ),
                const SizedBox(height: 30),

                // Title
                Text(
                  "Une date inoubliable",
                  style: GoogleFonts.greatVibes(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),

                // Subtitle
                Text(
                  "Entrez les 6 chiffres d'un jour qui compte pour vous (JJMMYY).",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 40),

                // Pinput widget for date entry
                Pinput(
                  controller: _pinController,
                  length: 6,
                  onCompleted: (pin) => _savePasswordAndNavigate(pin),
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: defaultPinTheme.copyWith(
                    decoration: defaultPinTheme.decoration!.copyWith(
                      border: Border.all(color: Colors.pinkAccent),
                    ),
                  ),
                  submittedPinTheme: defaultPinTheme.copyWith(
                    decoration: defaultPinTheme.decoration!.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // Message area
                if (_message.isNotEmpty)
                  Text(
                    _message,
                    style: GoogleFonts.lato(color: Colors.white, fontSize: 16),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
