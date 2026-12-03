import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Asks Camera or Gallery, copies the photo into the app's local storage,
/// remembers its path, and returns that path (null if cancelled).
Future<String?> pickProfilePhoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.photo_camera),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        ListTile(
          leading: const Icon(Icons.photo_library),
          title: const Text('Choose from gallery'),
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
      ]),
    ),
  );
  if (source == null) return null;

  final x = await ImagePicker()
      .pickImage(source: source, maxWidth: 800, imageQuality: 80);
  if (x == null) return null;

  final dir = await getApplicationDocumentsDirectory();
  final path =
      '${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
  await File(x.path).copy(path);

  final p = await SharedPreferences.getInstance();
  final old = p.getString('photo');
  await p.setString('photo', path);
  if (old != null && old != path) {
    try {
      await File(old).delete();
    } catch (_) {}
  }
  return path;
}

class ProfileAvatar extends StatelessWidget {
  final String? path;
  final double radius;
  final VoidCallback? onTap;
  const ProfileAvatar({super.key, this.path, this.radius = 28, this.onTap});

  @override
  Widget build(BuildContext context) {
    final has = path != null && File(path!).existsSync();
    return GestureDetector(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.line,
          backgroundImage: has ? FileImage(File(path!)) : null,
          child: has
              ? null
              : Icon(Icons.person, size: radius, color: AppColors.muted),
        ),
        if (onTap != null)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                  color: AppColors.amber, shape: BoxShape.circle),
              child: Icon(Icons.camera_alt, size: radius * 0.45, color: Colors.white),
            ),
          ),
      ]),
    );
  }
}