import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';
import 'firebase_options.dart';
import 'screens.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final p = await SharedPreferences.getInstance();
  runApp(VisitorApp(
    registered: p.getBool('registered') ?? false,
    name: p.getString('name') ?? '',
    photo: p.getString('photo'),
  ));
}

class VisitorApp extends StatefulWidget {
  final bool registered;
  final String name;
  final String? photo;
  const VisitorApp(
      {super.key, required this.registered, required this.name, this.photo});
  @override
  State<VisitorApp> createState() => _VisitorAppState();
}

class _VisitorAppState extends State<VisitorApp> {
  late bool _registered = widget.registered;
  late String _name = widget.name;
  late String? _photo = widget.photo;
  String? _shownMac;
  bool _dialogOpen = false;
  int _dialogId = 0;

  @override
  void initState() {
    super.initState();
    engine.init();
    engine.addListener(_onEngine);
  }

  @override
  void dispose() {
    engine.removeListener(_onEngine);
    super.dispose();
  }

  void _onEngine() {
    final cur = engine.current;
    if (cur?.mac == _shownMac) return;
    _shownMac = cur?.mac;

    if (_dialogOpen) navKey.currentState?.pop();
    if (cur == null) return;

    final ctx = navKey.currentState?.overlay?.context;
    if (ctx == null) return;
    final id = ++_dialogId;
    _dialogOpen = true;
    showDialog(context: ctx, builder: (_) => BoothPopup(booth: cur)).whenComplete(() {
      if (_dialogId == id) _dialogOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expo Visitor',
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: _registered
          ? HomeScreen(name: _name, photo: _photo)
          : RegisterScreen(onDone: (n, ph) => setState(() {
        _name = n;
        _photo = ph;
        _registered = true;
      })),
    );
  }
}