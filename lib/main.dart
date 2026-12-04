import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: K.cream,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const KredoApp());
}

class KredoApp extends StatelessWidget {
  const KredoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Kredo',
        debugShowCheckedModeBanner: false,
        theme: K.theme(),
        home: const SplashScreen(),
      );
}
