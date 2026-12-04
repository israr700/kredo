import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/store.dart';
import 'i18n.dart';
import 'screens/splash.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const KredoApp());
}

class KredoApp extends StatelessWidget {
  const KredoApp({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Store.I,
        builder: (_, __) => MaterialApp(
          title: 'Kredo',
          debugShowCheckedModeBanner: false,
          theme: K.theme(),
          builder: (context, child) => Directionality(
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: (K.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: K.bg,
              ),
              child: child ?? const SizedBox(),
            ),
          ),
          home: const SplashScreen(),
        ),
      );
}
