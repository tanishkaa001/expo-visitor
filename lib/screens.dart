import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'booth_model.dart';
import 'engine.dart';
import 'profile.dart';
import 'theme.dart';

// ───────────── SHARED UI HELPERS ─────────────

BoxDecoration _card({Color color = Colors.white, double r = 20}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: AppColors.line),
      boxShadow: const [
        BoxShadow(color: Color(0x140B1F3A), blurRadius: 18, offset: Offset(0, 8))
      ],
    );

LinearGradient _gradFor(Color c) => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color.lerp(c, Colors.white, 0.14)!, darken(c, 0.12)],
);

Widget _chip(IconData icon, String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.16),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: Colors.white),
    const SizedBox(width: 5),
    Text(text, style: ts(12, FontWeight.w700, Colors.white)),
  ]),
);

/// Pulsing dot (live indicator).
class _Pulse extends StatefulWidget {
  final Color color;
  final double size;
  const _Pulse({required this.color, this.size = 8});
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value;
        return SizedBox(
          width: s * 2.4,
          height: s * 2.4,
          child: Stack(alignment: Alignment.center, children: [
            Container(
              width: s * (1 + 1.4 * t),
              height: s * (1 + 1.4 * t),
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.35 * (1 - t))),
            ),
            Container(
              width: s,
              height: s,
              decoration:
              BoxDecoration(shape: BoxShape.circle, color: widget.color),
            ),
          ]),
        );
      },
    );
  }
}

/// Signal strength bars from an RSSI value.
class _SignalBars extends StatelessWidget {
  final int rssi;
  const _SignalBars({required this.rssi});
  @override
  Widget build(BuildContext context) {
    final level = rssi >= -55 ? 4 : (rssi >= -65 ? 3 : (rssi >= -75 ? 2 : 1));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(
        4,
            (i) => Container(
          width: 5,
          height: 7.0 + i * 5,
          margin: const EdgeInsets.only(right: 2.5),
          decoration: BoxDecoration(
            color: i < level ? AppColors.green : AppColors.line,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

// ───────────── REGISTRATION (first launch only) ─────────────

class RegisterScreen extends StatefulWidget {
  final void Function(String name, String? photo) onDone;
  const RegisterScreen({super.key, required this.onDone});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _photo;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final path = await pickProfilePhoto(context);
    if (path != null && mounted) setState(() => _photo = path);
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty || phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      setState(() => _error = 'Enter your full name and a 10-digit number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseFirestore.instance.collection('visitors').add({
        'name': name,
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
      });
      final p = await SharedPreferences.getInstance();
      await p.setBool('registered', true);
      await p.setString('name', name);
      widget.onDone(name, _photo);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not register: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: brandGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(Icons.sensors, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 16),
                Text('Welcome to the Expo',
                    style: ts(27, FontWeight.w900, Colors.white)),
                const SizedBox(height: 6),
                Text('Register once to start exploring booths',
                    style: ts(14.5, FontWeight.w500, const Color(0xFFCBD5E1))),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.amber, width: 3),
                  ),
                  child: ProfileAvatar(path: _photo, radius: 50, onTap: _pickPhoto),
                ),
                const SizedBox(height: 8),
                Text('Add a profile photo (optional)',
                    style: ts(13, FontWeight.w600, const Color(0xFFCBD5E1))),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black26,
                          blurRadius: 24,
                          offset: Offset(0, 12))
                    ],
                  ),
                  child: Column(children: [
                    TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                        deco('Full name', icon: Icons.person_outline)),
                    const SizedBox(height: 14),
                    TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration:
                        deco('Contact number', icon: Icons.call_outlined)),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: ts(13.5, FontWeight.w700, AppColors.red)),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navy),
                        child: _busy
                            ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                            : Text('Complete Registration',
                            style: ts(16.5, FontWeight.w800, Colors.white)),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────── HOME ─────────────

class HomeScreen extends StatefulWidget {
  final String name;
  final String? photo;
  const HomeScreen({super.key, required this.name, this.photo});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _photo;

  @override
  void initState() {
    super.initState();
    _photo = widget.photo;
  }

  Future<void> _changePhoto() async {
    final path = await pickProfilePhoto(context);
    if (path != null && mounted) setState(() => _photo = path);
  }

  Widget _stat(IconData icon, String value, String label, Color color) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _card(r: 18),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: ts(17, FontWeight.w900, AppColors.ink)),
                    Text(label,
                        style: ts(12, FontWeight.w600, AppColors.muted)),
                  ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final name = widget.name;
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final near = engine.nearby;
        return Scaffold(
          backgroundColor: AppColors.bg,
          body: ListView(padding: EdgeInsets.zero, children: [
            // ── header ──
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: brandGradient,
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(30)),
              ),
              padding: EdgeInsets.fromLTRB(
                  20, MediaQuery.of(context).padding.top + 16, 20, 22),
              child: Column(children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.amber, width: 2)),
                    child: ProfileAvatar(
                        path: _photo, radius: 26, onTap: _changePhoto),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome back',
                              style: ts(12.5, FontWeight.w600,
                                  const Color(0xFFCBD5E1))),
                          Text(name.isEmpty ? 'Visitor' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(21, FontWeight.w900, Colors.white)),
                        ]),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor:
                        engine.scanning ? AppColors.red : AppColors.amber,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12)),
                    onPressed: engine.scanning ? engine.stop : engine.start,
                    icon: Icon(engine.scanning
                        ? Icons.stop_rounded
                        : Icons.bluetooth_searching),
                    label: Text(engine.scanning ? 'Stop' : 'Scan',
                        style: ts(14.5, FontWeight.w800, Colors.white)),
                  ),
                ]),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    engine.scanning
                        ? const _Pulse(color: Color(0xFF34D399), size: 8)
                        : const Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(Icons.circle,
                            size: 9, color: Colors.white38)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(engine.status,
                          style: ts(13.5, FontWeight.w600, Colors.white)),
                    ),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── map card ──
                    InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const MapScreen())),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF0369A1), Color(0xFF0B1F3A)]),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x330369A1),
                                blurRadius: 18,
                                offset: Offset(0, 10))
                          ],
                        ),
                        child: Row(children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Icons.map_rounded,
                                color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Floor Map',
                                      style: ts(19, FontWeight.w900, Colors.white)),
                                  const SizedBox(height: 2),
                                  Text('Interactive 2D and 3D floor plan',
                                      style: ts(13, FontWeight.w500,
                                          const Color(0xFFCBD5E1))),
                                ]),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded,
                              color: Colors.white70, size: 18),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ── stats ──
                    Row(children: [
                      _stat(Icons.storefront_rounded, '${engine.booths.length}',
                          'Booths', AppColors.blue),
                      const SizedBox(width: 12),
                      _stat(
                          Icons.network_cell_rounded,
                          near.isEmpty ? '--' : '${near.first.value} dBm',
                          'Signal',
                          AppColors.green),
                    ]),
                    const SizedBox(height: 22),
                    Text('Nearest booth',
                        style: ts(17, FontWeight.w900, AppColors.ink)),
                    const SizedBox(height: 10),
                    if (near.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: _card(),
                        child: Column(children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                                color: AppColors.tile,
                                borderRadius: BorderRadius.circular(18)),
                            child: Icon(
                                engine.scanning
                                    ? Icons.radar
                                    : Icons.bluetooth_disabled,
                                color: AppColors.muted,
                                size: 30),
                          ),
                          const SizedBox(height: 12),
                          Text(
                              engine.scanning
                                  ? 'No booth close to you'
                                  : 'Scanning is off',
                              style: ts(15.5, FontWeight.w800, AppColors.ink)),
                          const SizedBox(height: 4),
                          Text(
                              engine.scanning
                                  ? 'Walk closer to a booth to see it here.'
                                  : 'Tap Scan to look for booths around you.',
                              textAlign: TextAlign.center,
                              style: ts(13.5, FontWeight.w500, AppColors.muted)),
                        ]),
                      )
                    else
                      for (final e in near)
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      BoothDetailScreen(booth: e.key))),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: _card(),
                            child: Row(children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                    gradient: _gradFor(e.key.color),
                                    borderRadius: BorderRadius.circular(16)),
                                child: Icon(e.key.icon,
                                    color: Colors.white, size: 28),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(e.key.companyName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ts(16.5, FontWeight.w900,
                                              AppColors.ink)),
                                      const SizedBox(height: 3),
                                      Text(
                                          'Booth ${e.key.boothNumber} · Hall ${e.key.hall} · ${e.key.wing} Wing',
                                          style: ts(12.5, FontWeight.w600,
                                              AppColors.muted)),
                                    ]),
                              ),
                              Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _SignalBars(rssi: e.value),
                                    const SizedBox(height: 4),
                                    Text('${e.value} dBm',
                                        style: ts(12.5, FontWeight.w800,
                                            AppColors.navy)),
                                  ]),
                            ]),
                          ),
                        ),
                  ]),
            ),
          ]),
        );
      },
    );
  }
}

// ───────────── POPUP ─────────────

class BoothPopup extends StatelessWidget {
  final Booth booth;
  const BoothPopup({super.key, required this.booth});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
          decoration: BoxDecoration(gradient: _gradFor(booth.color)),
          child: Column(children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white38, width: 2)),
              child: Icon(booth.icon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),
            Text('WELCOME TO',
                style: ts(12, FontWeight.w800, Colors.white70, letterSpacing: 2)),
            const SizedBox(height: 4),
            Text(booth.companyName,
                textAlign: TextAlign.center,
                style: ts(24, FontWeight.w900, Colors.white)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _infoPill(Icons.storefront_rounded, 'Booth ${booth.boothNumber}'),
              const SizedBox(width: 8),
              _infoPill(Icons.apartment_rounded, 'Hall ${booth.hall}'),
              const SizedBox(width: 8),
              _infoPill(Icons.signpost_rounded, booth.wing),
            ]),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                onPressed: () {
                  Navigator.pop(context);
                  navKey.currentState!.push(MaterialPageRoute(
                      builder: (_) => BoothDetailScreen(booth: booth)));
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text('View Booth Details',
                    style: ts(15.5, FontWeight.w800, Colors.white)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Dismiss',
                  style: ts(14, FontWeight.w700, AppColors.muted)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _infoPill(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
        color: AppColors.tile, borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: AppColors.navy),
      const SizedBox(width: 4),
      Text(text, style: ts(12, FontWeight.w800, AppColors.navy)),
    ]),
  );
}

// ───────────── BOOTH DETAILS ─────────────

class BoothDetailScreen extends StatelessWidget {
  final Booth booth;
  const BoothDetailScreen({super.key, required this.booth});

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open that link.')));
    }
  }

  Widget _section(String title, IconData icon, Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: _card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 18, color: AppColors.navy),
        ),
        const SizedBox(width: 10),
        Text(title, style: ts(15.5, FontWeight.w900, AppColors.navy)),
      ]),
      const SizedBox(height: 12),
      child,
    ]),
  );

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) =>
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: _card(r: 18),
          child: Column(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(label, style: ts(13.5, FontWeight.w800, AppColors.ink)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b = booth;
    var site = b.website.trim();
    if (site.isNotEmpty && !site.startsWith('http')) site = 'https://$site';

    final actions = <Widget>[
      if (site.isNotEmpty)
        _action(Icons.language, 'Website', AppColors.blue,
                () => _open(context, Uri.parse(site))),
      if (b.email.isNotEmpty)
        _action(Icons.mail_outline_rounded, 'Email', AppColors.green,
                () => _open(context, Uri(scheme: 'mailto', path: b.email))),
      if (b.phone.isNotEmpty)
        _action(Icons.call_rounded, 'Call', AppColors.amber,
                () => _open(context, Uri(scheme: 'tel', path: b.phone))),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: _gradFor(b.color),
            borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          padding: EdgeInsets.fromLTRB(
              12, MediaQuery.of(context).padding.top + 4, 12, 26),
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              ),
            ),
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white38, width: 2)),
              child: Icon(b.icon, color: Colors.white, size: 42),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(b.companyName,
                  textAlign: TextAlign.center,
                  style: ts(26, FontWeight.w900, Colors.white)),
            ),
            const SizedBox(height: 12),
            Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _chip(Icons.storefront_rounded, 'Booth ${b.boothNumber}'),
                  _chip(Icons.apartment_rounded, 'Hall ${b.hall}'),
                  _chip(Icons.signpost_rounded, '${b.wing} Wing'),
                ]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            if (actions.isNotEmpty) ...[
              Row(children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: actions[i]),
                ],
              ]),
              const SizedBox(height: 16),
            ],
            _section(
                'About the company',
                Icons.info_outline_rounded,
                Text(
                    b.description.isEmpty
                        ? 'No description yet.'
                        : b.description,
                    style: ts(15, FontWeight.w500, AppColors.ink, height: 1.55))),
            if (b.products.isNotEmpty)
              _section(
                  'Products and services',
                  Icons.auto_awesome,
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final p in b.products)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 9),
                        decoration: BoxDecoration(
                            color: b.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: b.color.withValues(alpha: 0.25))),
                        child: Text(p, style: ts(13.5, FontWeight.w800, b.color)),
                      ),
                  ])),
          ]),
        ),
      ]),
    );
  }
}

// ───────────── MAP (2D / 3D, movable booths, route, arrival banner) ─────────────

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Booth? _dest;
  bool _reachedShown = false;
  OverlayEntry? _toast;
  final _stackKey = GlobalKey();
  final Map<String, GlobalKey> _keys = {};
  List<Offset>? _path;

  // 2D / 3D
  bool _is3d = false;
  double _pitch = 0.8;
  double _yaw = 0.25;

  // Move booths
  bool _edit = false;
  bool _shift = true; // true = Shift (others slide along), false = Swap
  String? _selected;
  List<String> _savedLeft = [];
  List<String> _savedRight = [];
  List<Booth> _left = [];
  List<Booth> _right = [];

  @override
  void initState() {
    super.initState();
    _loadLayout();
  }

  @override
  void dispose() {
    _toast?.remove();
    _toast = null;
    super.dispose();
  }

  // Green banner at the top of the screen: "You have reached ...".
  void _showReached(Booth b) {
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      final overlay = Overlay.of(context, rootOverlay: true);
      _toast?.remove();
      late OverlayEntry entry;
      entry = OverlayEntry(
        builder: (ctx) => Positioned(
          top: MediaQuery.of(ctx).padding.top + 8,
          left: 14,
          right: 14,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF047857)]),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black38,
                      blurRadius: 14,
                      offset: Offset(0, 6))
                ],
              ),
              child: Row(children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('You have reached',
                          style: ts(13, FontWeight.w600, Colors.white70)),
                      Text('${b.companyName} · Booth ${b.boothNumber}',
                          style: ts(16.5, FontWeight.w900, Colors.white)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
      _toast = entry;
      overlay.insert(entry);
      Future.delayed(const Duration(seconds: 4), () {
        if (_toast == entry) {
          entry.remove();
          _toast = null;
        }
      });
    });
  }

  Future<void> _loadLayout() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savedLeft = p.getStringList('layoutLeft') ?? [];
      _savedRight = p.getStringList('layoutRight') ?? [];
    });
  }

  Future<void> _saveLayout(List<String> l, List<String> r) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('layoutLeft', l);
    await p.setStringList('layoutRight', r);
  }

  Future<void> _resetLayout() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('layoutLeft');
    await p.remove('layoutRight');
    if (!mounted) return;
    setState(() {
      _savedLeft = [];
      _savedRight = [];
      _selected = null;
    });
  }

  // Builds the left/right lists from the saved order (new booths go at the end).
  void _arrange(List<Booth> all) {
    final byMac = {for (final b in all) b.mac.toUpperCase(): b};
    final used = <String>{};
    final left = <Booth>[];
    final right = <Booth>[];
    for (final m in _savedLeft) {
      final b = byMac[m];
      if (b != null && used.add(m)) left.add(b);
    }
    for (final m in _savedRight) {
      final b = byMac[m];
      if (b != null && used.add(m)) right.add(b);
    }
    for (final b in all) {
      if (used.add(b.mac.toUpperCase())) {
        (b.isRight ? right : left).add(b);
      }
    }
    _left = left;
    _right = right;
  }

  bool _onRight(Booth b) =>
      _right.any((x) => x.mac.toUpperCase() == b.mac.toUpperCase());

  void _commit(List<String> l, List<String> r) {
    setState(() {
      _savedLeft = l;
      _savedRight = r;
      _selected = null;
    });
    _saveLayout(l, r);
  }

  // SWAP: the two booths exchange places.
  void _swap(String a, String b) {
    final l = _left.map((x) => x.mac.toUpperCase()).toList();
    final r = _right.map((x) => x.mac.toUpperCase()).toList();
    final aInL = l.contains(a);
    final bInL = l.contains(b);
    final ia = aInL ? l.indexOf(a) : r.indexOf(a);
    final ib = bInL ? l.indexOf(b) : r.indexOf(b);
    if (ia < 0 || ib < 0) return;
    final la = aInL ? l : r;
    final lb = bInL ? l : r;
    final t = la[ia];
    la[ia] = lb[ib];
    lb[ib] = t;
    _commit(l, r);
  }

  // SHIFT: booth [a] takes the position of booth [b]; the others slide along.
  void _shiftTo(String a, String b) {
    final l = _left.map((x) => x.mac.toUpperCase()).toList();
    final r = _right.map((x) => x.mac.toUpperCase()).toList();
    final bInL = l.contains(b);
    final target = bInL ? l : r;
    final idx = target.indexOf(b);
    if (idx < 0) return;
    l.remove(a);
    r.remove(a);
    target.insert(idx.clamp(0, target.length), a);
    _commit(l, r);
  }

  // Puts booth [a] at the end of the Left or Right wing.
  void _moveToEnd(String a, bool right) {
    final l = _left.map((x) => x.mac.toUpperCase()).toList();
    final r = _right.map((x) => x.mac.toUpperCase()).toList();
    l.remove(a);
    r.remove(a);
    (right ? r : l).add(a);
    _commit(l, r);
  }

  void _onTileTap(Booth b) {
    if (!_edit) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => BoothDetailScreen(booth: b)));
      return;
    }
    final m = b.mac.toUpperCase();
    if (_selected == null) {
      setState(() => _selected = m);
    } else if (_selected == m) {
      setState(() => _selected = null);
    } else if (_shift) {
      _shiftTo(_selected!, m);
    } else {
      _swap(_selected!, m);
    }
  }

  GlobalKey _keyFor(Booth b) =>
      _keys.putIfAbsent(b.mac.toUpperCase(), () => GlobalKey());

  // Where the visitor is: the open booth, else the single nearest booth.
  Booth? get _start {
    if (engine.current != null) return engine.current;
    final n = engine.nearby;
    return n.isNotEmpty ? n.first.key : null;
  }

  // Works out where the line goes once the tiles are laid out.
  void _measure(Booth? start, Booth? dest) {
    if (!mounted) return;
    List<Offset>? result;
    if (start != null && dest != null && start.mac != dest.mac) {
      final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final a = _keyFor(start).currentContext?.findRenderObject() as RenderBox?;
      final b = _keyFor(dest).currentContext?.findRenderObject() as RenderBox?;
      if (stackBox != null && a != null && b != null && stackBox.hasSize) {
        final ra = a.localToGlobal(Offset.zero, ancestor: stackBox) & a.size;
        final rb = b.localToGlobal(Offset.zero, ancestor: stackBox) & b.size;
        final aisleX = stackBox.size.width / 2;
        final sx = _onRight(start) ? ra.left : ra.right;
        final dx = _onRight(dest) ? rb.left : rb.right;
        result = [
          Offset(sx, ra.center.dy),
          Offset(aisleX, ra.center.dy),
          Offset(aisleX, rb.center.dy),
          Offset(dx, rb.center.dy),
        ];
      } else {
        return; // not laid out yet, try again next frame
      }
    }
    if (!listEquals(_path, result)) setState(() => _path = result);
  }

  Widget _bar(String text, IconData icon, Color color) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [color, darken(color, 0.12)]),
      borderRadius: BorderRadius.circular(14),
      boxShadow: [
        BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4))
      ],
    ),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: Colors.white, size: 18),
      const SizedBox(width: 8),
      Text(text, style: ts(14, FontWeight.w800, Colors.white, letterSpacing: 2)),
    ]),
  );

  // Shown while a booth is picked: moves it to the end of the wing.
  Widget _dropSlot(bool right) => GestureDetector(
    onTap: () => _moveToEnd(_selected!, right),
    child: Container(
      height: 56,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.cyan.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cyan, width: 2),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.add_circle_outline, color: AppColors.cyan),
        const SizedBox(width: 6),
        Text('Move here', style: ts(13, FontWeight.w800, AppColors.cyan)),
      ]),
    ),
  );

  Widget _wing(String title, List<Booth> list, bool right) {
    final picking = _edit && _selected != null;
    final titleColor = _is3d ? Colors.white : AppColors.navy;
    return Expanded(
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _is3d
                ? Colors.white.withValues(alpha: 0.12)
                : AppColors.navy.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(title,
              style: ts(12, FontWeight.w900, titleColor, letterSpacing: 1.5)),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty && !picking)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text('No booths',
                style: ts(12.5, FontWeight.w500,
                    _is3d ? Colors.white60 : AppColors.muted)),
          ),
        for (final b in list)
          GestureDetector(
            onTap: () => _onTileTap(b),
            child: _tile(b),
          ),
        if (picking) _dropSlot(right),
      ]),
    );
  }

  // Extruded "block" look for 3D mode.
  List<BoxShadow> _depth(Color c) => [
    for (var i = 1; i <= 8; i++)
      BoxShadow(
          color: darken(c, 0.12 + i * 0.02),
          offset: Offset(i * 0.7, i * 1.1),
          blurRadius: 0),
    const BoxShadow(
        color: Colors.black54, offset: Offset(10, 20), blurRadius: 14),
  ];

  Widget _statusPill(String text, Color bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(9),
      boxShadow: const [
        BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 1))
      ],
    ),
    child: Text(text,
        style: ts(9.5, FontWeight.w900, Colors.black, letterSpacing: 0.5)),
  );

  // Exhibition-stand style booth tile.
  Widget _tile(Booth b) {
    final here = engine.current?.mac.toUpperCase() == b.mac.toUpperCase();
    final isDest = _dest?.mac == b.mac;
    final picked = _selected == b.mac.toUpperCase();
    final Color? accent = picked
        ? Colors.white
        : here
        ? AppColors.amber
        : isDest
        ? AppColors.cyan
        : null;
    final bw = picked ? 4.0 : (accent != null ? 3.0 : 1.2);
    final border = accent ?? Colors.white.withValues(alpha: 0.22);

    final glow = (accent == null || picked)
        ? null
        : BoxShadow(color: accent.withValues(alpha: 0.6), blurRadius: 20);
    final List<BoxShadow> shadows = (_is3d || picked)
        ? [?glow, ..._depth(b.color)]
        : [
      BoxShadow(
          color: b.color.withValues(alpha: 0.35),
          blurRadius: 12,
          offset: const Offset(0, 6)),
      ?glow,
    ];

    return Container(
      key: _keyFor(b),
      height: 160,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(painter: _BoothPainter(b.color, _is3d)),
          ),
          Column(children: [
            // awning row: booth number + status
            SizedBox(
              height: 30,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(children: [
                  Container(
                    width: 22,
                    height: 22,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: darken(b.color, 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: FittedBox(
                      child: Text(b.boothNumber,
                          style: ts(10.5, FontWeight.w900, Colors.white)),
                    ),
                  ),
                  const Spacer(),
                  if (picked)
                    _statusPill('SELECTED', Colors.white)
                  else if (here)
                    _statusPill('HERE', AppColors.amber)
                  else if (isDest)
                      _statusPill('DEST', AppColors.cyan),
                ]),
              ),
            ),
            // glass icon
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (here)
                          const _RingPulse(color: AppColors.amber)
                        else if (isDest)
                          const _RingPulse(color: AppColors.cyan),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withValues(alpha: 0.38),
                                Colors.white.withValues(alpha: 0.10),
                              ],
                            ),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.55),
                                width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  blurRadius: 14)
                            ],
                          ),
                          child: Icon(b.icon, color: Colors.white, size: 24),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('BOOTH ${b.boothNumber}',
                      style: ts(10, FontWeight.w800,
                          Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 1.2)),
                ]),
              ),
            ),
            // name plate
            Container(
              height: 46,
              width: double.infinity,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              color: Colors.black.withValues(alpha: 0.28),
              child: Text(b.companyName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(12, FontWeight.w800, Colors.white, height: 1.15)),
            ),
          ]),
          // border / highlight ring on top
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border, width: bw),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // Matches company name, "booth 3", "3", "03", "booth", or "b3".
  bool _matches(Booth b, String raw) {
    final q = raw.trim().toLowerCase();
    if (q.isEmpty) return true;
    final name = b.companyName.toLowerCase();
    final num = b.boothNumber.toLowerCase();
    if (name.contains(q) || num.contains(q) || 'booth $num'.contains(q)) {
      return true;
    }
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    final words = q
        .replaceAll(RegExp(r'[0-9]'), '')
        .replaceAll('booth', '')
        .replaceAll('no', '')
        .replaceAll(RegExp(r'[^a-z]'), '');
    if (digits.isNotEmpty && (words.isEmpty || words == 'b')) {
      final a = int.tryParse(digits);
      final n = int.tryParse(num.replaceAll(RegExp(r'[^0-9]'), ''));
      if (a != null && a == n) return true;
    }
    return false;
  }

  Widget _search() {
    return Autocomplete<Booth>(
      displayStringForOption: (b) => '${b.companyName} (Booth ${b.boothNumber})',
      optionsBuilder: (v) {
        final all = engine.booths.values.toList()
          ..sort((a, b) => a.boothNumber.compareTo(b.boothNumber));
        return all.where((b) => _matches(b, v.text));
      },
      onSelected: (b) {
        setState(() {
          _dest = b;
          _reachedShown = false;
        });
        FocusScope.of(context).unfocus();
      },
      fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
        controller: controller,
        focusNode: focus,
        onChanged: (t) {
          if (t.isEmpty && _dest != null) setState(() => _dest = null);
        },
        decoration: deco('Search a booth to get a route', icon: Icons.search)
            .copyWith(
          suffixIcon: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              controller.clear();
              setState(() => _dest = null);
            },
          ),
        ),
      ),
    );
  }

  // 2D / 3D switch and the Move button, above the booths.
  Widget _modeBar() => Row(children: [
    Expanded(
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(
              value: false,
              label: Text('2D'),
              icon: Icon(Icons.grid_view_rounded)),
          ButtonSegment(
              value: true,
              label: Text('3D'),
              icon: Icon(Icons.view_in_ar_rounded)),
        ],
        selected: {_is3d},
        onSelectionChanged: (s) => setState(() {
          _is3d = s.first;
          if (_is3d) {
            _pitch = 0.8;
            _yaw = 0.25;
          }
        }),
      ),
    ),
    const SizedBox(width: 8),
    FilledButton.icon(
      style: FilledButton.styleFrom(
          backgroundColor: _edit ? AppColors.green : AppColors.navy,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
      onPressed: () => setState(() {
        _edit = !_edit;
        _selected = null;
      }),
      icon: Icon(_edit ? Icons.check_rounded : Icons.open_with_rounded),
      label: Text(_edit ? 'Done' : 'Move'),
    ),
  ]);

  // Shift / Swap choice, shown only while moving booths.
  Widget _moveTypeBar() => SizedBox(
    width: double.infinity,
    child: SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
            value: true, label: Text('Shift'), icon: Icon(Icons.swap_vert)),
        ButtonSegment(
            value: false, label: Text('Swap'), icon: Icon(Icons.swap_horiz)),
      ],
      selected: {_shift},
      onSelectionChanged: (s) => setState(() {
        _shift = s.first;
        _selected = null;
      }),
    ),
  );

  Widget _legendDot(Color c, String t) => Row(children: [
    Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(t, style: ts(11.5, FontWeight.w700, AppColors.muted)),
  ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Floor Map', style: ts(19, FontWeight.w900, Colors.white)),
      ),
      body: ListenableBuilder(
        listenable: engine,
        builder: (context, _) {
          final all = engine.booths.values.toList()
            ..sort((a, b) => a.boothNumber.compareTo(b.boothNumber));
          _arrange(all);
          final start = _start;

          // Reached the destination booth?
          final cur = engine.current;
          if (_dest != null &&
              cur != null &&
              !_reachedShown &&
              cur.mac.toUpperCase() == _dest!.mac.toUpperCase()) {
            _reachedShown = true;
            final reached = _dest!;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() => _dest = null); // clears the route line
              _showReached(reached);
            });
          }

          WidgetsBinding.instance
              .addPostFrameCallback((_) => _measure(start, _dest));

          String info;
          if (_edit) {
            if (_selected == null) {
              info = _shift
                  ? 'Tap the booth you want to move.'
                  : 'Tap a booth, then tap another booth to swap them.';
            } else {
              info = _shift
                  ? 'Now tap the booth whose place it should take, or "Move here".'
                  : 'Now tap the booth you want to swap with.';
            }
          } else if (_dest == null) {
            info = start == null
                ? 'Walk near a booth so we can find where you are.'
                : 'You are at ${start.companyName}. Search a booth to see the route.';
          } else if (start == null) {
            info = 'Walk near a booth so we can find where you are.';
          } else if (start.mac == _dest!.mac) {
            info = 'You are already at ${_dest!.companyName}.';
          } else {
            info = 'Route: ${start.companyName} → ${_dest!.companyName}';
          }
          if (_is3d && !_edit) info = '$info  (Drag the map to rotate)';

          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Column(children: [
              _search(),
              const SizedBox(height: 10),
              _modeBar(),
              if (_edit) ...[
                const SizedBox(height: 8),
                _moveTypeBar(),
              ],
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 18, color: AppColors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(info,
                        style: ts(12.5, FontWeight.w700, AppColors.blue)),
                  ),
                  if (_edit)
                    GestureDetector(
                      onTap: _resetLayout,
                      child: Text('Reset',
                          style: ts(12.5, FontWeight.w900, AppColors.red)),
                    ),
                ]),
              ),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _legendDot(AppColors.amber, 'You are here'),
                const SizedBox(width: 16),
                _legendDot(AppColors.cyan, 'Destination'),
              ]),
              const SizedBox(height: 8),
              _bar('EXIT', Icons.logout_rounded, AppColors.red),
              const SizedBox(height: 12),
              Expanded(
                child: GestureDetector(
                  onPanUpdate: _is3d
                      ? (d) => setState(() {
                    _yaw = (_yaw + d.delta.dx * 0.01).clamp(-1.3, 1.3);
                    _pitch =
                        (_pitch - d.delta.dy * 0.01).clamp(0.1, 1.2);
                  })
                      : null,
                  child: SingleChildScrollView(
                    physics: _is3d ? const NeverScrollableScrollPhysics() : null,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: _is3d ? 1.0 : 0.0),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeInOut,
                      builder: (context, t, child) {
                        final s = 1.0 - 0.12 * t;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..scaleByDouble(s, s, 1.0, 1.0)
                            ..rotateX(-_pitch * t)
                            ..rotateY(_yaw * t),
                          child: child,
                        );
                      },
                      child: Stack(key: _stackKey, children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _FloorPainter(_is3d)),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
                          child: IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _wing('LEFT WING', _left, false),
                                  Container(
                                    width: 36,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    decoration: BoxDecoration(
                                        color: _is3d
                                            ? Colors.white.withValues(alpha: 0.08)
                                            : AppColors.tile,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: _is3d
                                                ? Colors.white24
                                                : AppColors.line)),
                                    child: Center(
                                        child: RotatedBox(
                                            quarterTurns: 3,
                                            child: Text('CENTRAL AISLE',
                                                style: TextStyle(
                                                    letterSpacing: 3,
                                                    fontWeight: FontWeight.w800,
                                                    color: _is3d
                                                        ? Colors.white54
                                                        : AppColors.muted)))),
                                  ),
                                  _wing('RIGHT WING', _right, true),
                                ]),
                          ),
                        ),
                        if (_path != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child:
                              CustomPaint(painter: _RoutePainter(_path!)),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _bar('ENTRANCE', Icons.login_rounded, AppColors.green),
            ]),
          );
        },
      ),
    );
  }
}

/// Floor plate: light blueprint in 2D, dark glowing grid in 3D.
class _FloorPainter extends CustomPainter {
  final bool dark;
  _FloorPainter(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(24));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF16345C), Color(0xFF081426)]
              : const [Colors.white, Color(0xFFE6ECF6)],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipRRect(r);
    final grid = Paint()
      ..color = dark
          ? AppColors.cyan.withValues(alpha: 0.10)
          : AppColors.navy.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas.restore();
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = dark
            ? AppColors.cyan.withValues(alpha: 0.35)
            : AppColors.line,
    );
  }

  @override
  bool shouldRepaint(covariant _FloorPainter old) => old.dark != dark;
}

class _RoutePainter extends CustomPainter {
  final List<Offset> pts;
  _RoutePainter(this.pts);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    // glow outline, then the line itself
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.blue
          ..strokeWidth = 5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);

    // start dot
    canvas.drawCircle(pts.first, 10, Paint()..color = Colors.white);
    canvas.drawCircle(pts.first, 6, Paint()..color = AppColors.blue);

    // arrow head at the destination
    final end = pts.last;
    final prev = pts[pts.length - 2];
    final dir = (end - prev);
    final len = dir.distance == 0 ? 1.0 : dir.distance;
    final u = Offset(dir.dx / len, dir.dy / len);
    final n = Offset(-u.dy, u.dx);
    final arrow = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(end.dx - u.dx * 16 + n.dx * 9, end.dy - u.dy * 16 + n.dy * 9)
      ..lineTo(end.dx - u.dx * 16 - n.dx * 9, end.dy - u.dy * 16 - n.dy * 9)
      ..close();
    canvas.drawPath(arrow, Paint()..color = Colors.white);
    final inner = Path()
      ..moveTo(end.dx - u.dx * 3, end.dy - u.dy * 3)
      ..lineTo(end.dx - u.dx * 14 + n.dx * 6, end.dy - u.dy * 14 + n.dy * 6)
      ..lineTo(end.dx - u.dx * 14 - n.dx * 6, end.dy - u.dy * 14 - n.dy * 6)
      ..close();
    canvas.drawPath(inner, Paint()..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter old) => !listEquals(old.pts, pts);
}

/// Booth body: gradient, carpet dots, striped scalloped awning, gloss.
class _BoothPainter extends CustomPainter {
  final Color base;
  final bool is3d;
  _BoothPainter(this.base, this.is3d);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // body
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(base, Colors.white, 0.16)!, darken(base, 0.14)],
        ).createShader(rect),
    );

    // carpet dots
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.07);
    var odd = false;
    for (var y = 44.0; y < size.height; y += 12) {
      for (var x = odd ? 6.0 : 0.0; x < size.width; x += 12) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
      odd = !odd;
    }

    const bandH = 28.0;
    const seg = 18.0;

    // soft shadow under the awning
    final sh = Rect.fromLTWH(0, bandH, size.width, 14);
    canvas.drawRect(
      sh,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.22),
            Colors.black.withValues(alpha: 0),
          ],
        ).createShader(sh),
    );

    // striped scalloped awning
    final n = (size.width / seg).ceil();
    final light = Color.lerp(base, Colors.white, 0.4)!;
    for (var i = 0; i < n; i++) {
      final x0 = i * seg;
      final w = (x0 + seg > size.width) ? size.width - x0 : seg;
      final path = Path()
        ..moveTo(x0, 0)
        ..lineTo(x0 + w, 0)
        ..lineTo(x0 + w, bandH)
        ..arcToPoint(Offset(x0, bandH), radius: Radius.circular(w / 2))
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = i.isEven ? Colors.white.withValues(alpha: 0.95) : light,
      );
    }

    // gloss
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.center,
          colors: [
            Colors.white.withValues(alpha: is3d ? 0.22 : 0.14),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BoothPainter old) =>
      old.base != base || old.is3d != is3d;
}

/// Expanding ring around the icon of the "here" / "destination" booth.
class _RingPulse extends StatefulWidget {
  final Color color;
  const _RingPulse({required this.color});
  @override
  State<_RingPulse> createState() => _RingPulseState();
}

class _RingPulseState extends State<_RingPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value;
        final s = 44 + 30 * t;
        return OverflowBox(
          maxWidth: 90,
          maxHeight: 90,
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: widget.color.withValues(alpha: 0.8 * (1 - t)),
                  width: 3),
            ),
          ),
        );
      },
    );
  }
}