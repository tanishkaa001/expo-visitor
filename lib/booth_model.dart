import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Turns "E6CA3781DDC1", "e6:ca:37:81:dd:c1" or "MAC:E6CA3781DDC1"
/// into "E6:CA:37:81:DD:C1". Returns '' when it is not a valid beacon ID.
String normalizeMac(String input) {
  var s = input.trim().toUpperCase();
  s = s.replaceFirst(RegExp(r'^MAC[:=\s-]*'), '');
  final hex = s.replaceAll(RegExp(r'[^0-9A-F]'), '');
  if (hex.length < 12) return '';
  final h = hex.substring(hex.length - 12);
  return List.generate(6, (i) => h.substring(i * 2, i * 2 + 2)).join(':');
}

const List<int> boothColors = [
  0xFF0F3D5E,
  0xFF14532D,
  0xFF4A1942,
  0xFF1E1B4B,
  0xFF7C2D12,
  0xFF0B1F3A,
  0xFF9D174D,
  0xFF0F766E,
  0xFF92400E,
  0xFF374151,
];

const Map<String, IconData> boothIcons = {
  'business': Icons.business,
  'memory': Icons.memory,
  'robot': Icons.precision_manufacturing,
  'energy': Icons.bolt,
  'health': Icons.medical_services,
  'flight': Icons.flight,
  'shipping': Icons.local_shipping,
  'eco': Icons.eco,
  'code': Icons.code,
  'school': Icons.school,
  'food': Icons.restaurant,
  'car': Icons.directions_car,
  'shop': Icons.storefront,
  'science': Icons.science,
  'security': Icons.security,
  'cloud': Icons.cloud,
};

Color darken(Color c, [double amount = 0.12]) {
  final hsl = HSLColor.fromColor(c);
  return hsl
      .withLightness((hsl.lightness - amount).clamp(0.0, 1.0).toDouble())
      .toColor();
}

class Booth {
  final String mac; // document ID in Firestore
  final String companyName;
  final String boothNumber;
  final String hall;
  final String description;
  final String wing; // 'Left' or 'Right'
  final int colorValue;
  final String iconKey;
  final String website;
  final String email;
  final String phone;
  final List<String> products;

  const Booth({
    required this.mac,
    required this.companyName,
    required this.boothNumber,
    required this.hall,
    required this.description,
    required this.wing,
    required this.colorValue,
    required this.iconKey,
    required this.website,
    required this.email,
    required this.phone,
    required this.products,
  });

  Color get color => Color(colorValue);
  IconData get icon => boothIcons[iconKey] ?? Icons.business;
  bool get isRight => wing.toLowerCase().startsWith('r');

  factory Booth.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    String s(String k) => (m[k] ?? '').toString();
    return Booth(
      mac: d.id,
      companyName: s('companyName'),
      boothNumber: s('boothNumber'),
      hall: s('hall'),
      description: s('description'),
      wing: s('wing').isEmpty ? 'Left' : s('wing'),
      colorValue: (m['color'] as num?)?.toInt() ?? boothColors.first,
      iconKey: s('icon'),
      website: s('website'),
      email: s('email'),
      phone: s('phone'),
      products: ((m['products'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'mac': mac,
    'companyName': companyName,
    'boothNumber': boothNumber,
    'hall': hall,
    'description': description,
    'wing': wing,
    'color': colorValue,
    'icon': iconKey,
    'website': website,
    'email': email,
    'phone': phone,
    'products': products,
  };
}