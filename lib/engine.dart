import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import 'booth_model.dart';

final navKey = GlobalKey<NavigatorState>();

class _Seen {
  final List<int> h = [];
  DateTime t = DateTime.now();
  int get avg => (h.reduce((a, b) => a + b) / h.length).round();
}

class Engine extends ChangeNotifier {
  Map<String, Booth> booths = {};
  int enterRssi = -68;
  int exitRssi = -76;

  // The ONE nearest booth. Popup, home card and map all use this.
  Booth? current;

  bool scanning = false;
  String status = 'Tap Scan to start';

  final Map<String, _Seen> _seen = {};
  StreamSubscription? _boothSub, _setSub, _scanSub;
  Timer? _timer;

  void init() {
    final db = FirebaseFirestore.instance;
    _boothSub = db.collection('booths').snapshots().listen((s) {
      booths = {for (final d in s.docs) d.id.toUpperCase(): Booth.fromDoc(d)};
      notifyListeners();
    });
    _setSub = db.collection('settings').doc('proximity').snapshots().listen((d) {
      final m = d.data();
      if (m != null) {
        enterRssi = (m['enterRssi'] as num?)?.toInt() ?? enterRssi;
        exitRssi = (m['exitRssi'] as num?)?.toInt() ?? exitRssi;
        notifyListeners();
      }
    });
  }

  // Only the nearest booth (or nothing). Never more than one entry.
  List<MapEntry<Booth, int>> get nearby {
    final c = current;
    if (c == null) return [];
    final s = _seen[c.mac.toUpperCase()];
    if (s == null || s.h.isEmpty) return [];
    return [MapEntry(c, s.avg)];
  }

  int? rssiOf(String mac) => _seen[mac.toUpperCase()]?.avg;

  Future<void> start() async {
    try {
      final r = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
      if (r[Permission.locationWhenInUse]?.isGranted != true) {
        status = 'Allow Location permission in app settings';
        notifyListeners();
        return;
      }
      if (!(await Permission.locationWhenInUse.serviceStatus).isEnabled) {
        status = 'Turn Location (GPS) ON in phone settings';
        notifyListeners();
        return;
      }
      try {
        await FlutterBluePlus.adapterState
            .where((s) => s != BluetoothAdapterState.unknown)
            .first
            .timeout(const Duration(seconds: 5));
      } catch (_) {}
      if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.off) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {}
        await Future.delayed(const Duration(seconds: 2));
      }

      await _scanSub?.cancel();
      _scanSub = FlutterBluePlus.onScanResults.listen(_onResults);
      await FlutterBluePlus.startScan(
        androidScanMode: AndroidScanMode.lowLatency,
        continuousUpdates: true,
        androidUsesFineLocation: true,
      );
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _evaluate());
      scanning = true;
      status = 'Scanning for the nearest booth...';
    } catch (e) {
      status = 'Error: $e';
    }
    notifyListeners();
  }

  Future<void> stop() async {
    _timer?.cancel();
    await _scanSub?.cancel();
    await FlutterBluePlus.stopScan();
    _seen.clear();
    current = null;
    scanning = false;
    status = 'Scan stopped';
    notifyListeners();
  }

  void _onResults(List<ScanResult> results) {
    final now = DateTime.now();
    for (final r in results) {
      final mac = r.device.remoteId.str.toUpperCase();
      if (!booths.containsKey(mac)) continue; // ignore anything that is not a booth
      final s = _seen.putIfAbsent(mac, () => _Seen());
      s.h.add(r.rssi);
      if (s.h.length > 4) s.h.removeAt(0);
      s.t = now;
    }
  }

  void _evaluate() {
    final now = DateTime.now();
    // forget beacons not heard for 4 seconds
    _seen.removeWhere((_, s) => now.difference(s.t).inSeconds > 4);

    // strongest beacon right now
    String? bestMac;
    int bestRssi = -999;
    _seen.forEach((mac, s) {
      if (s.h.isEmpty) return;
      if (s.avg > bestRssi) {
        bestRssi = s.avg;
        bestMac = mac;
      }
    });

    final before = current?.mac;

    // 1) drop the current booth if the visitor walked away
    if (current != null) {
      final cs = _seen[current!.mac.toUpperCase()];
      if (cs == null || cs.h.isEmpty || cs.avg < exitRssi) current = null;
    }

    // 2) pick / switch to the nearest booth, only if it is close enough
    if (bestMac != null && bestRssi >= enterRssi) {
      if (current == null) {
        current = booths[bestMac];
      } else if (bestMac != current!.mac.toUpperCase()) {
        final curAvg = _seen[current!.mac.toUpperCase()]!.avg;
        if (bestRssi >= curAvg + 4) current = booths[bestMac]; // clearly nearer
      }
    }

    status = current == null
        ? 'No booth close to you'
        : 'You are at ${current!.companyName}';

    if (before != current?.mac || scanning) notifyListeners();
  }

  @override
  void dispose() {
    _boothSub?.cancel();
    _setSub?.cancel();
    _scanSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}

final engine = Engine();