import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserAvatarService extends ChangeNotifier {
  static final instance = UserAvatarService._();

  final _client = Supabase.instance.client;
  String? _userId;
  Uint8List? _bytes;
  int _generation = 0;
  bool _busy = false;

  UserAvatarService._() {
    _loadCurrentUser();
    _client.auth.onAuthStateChange.listen((_) => _loadCurrentUser());
  }

  bool get busy => _busy;
  String? get currentUserId => _client.auth.currentUser?.id;

  Future<Uint8List> download(String uid) =>
      _client.storage.from('avatars').download('$uid/avatar.png');

  Uint8List? get bytes =>
      _userId == _client.auth.currentUser?.id ? _bytes : null;

  Future<void> _loadCurrentUser() async {
    final uid = _client.auth.currentUser?.id;
    if (_userId == uid) return;
    _userId = uid;
    final generation = ++_generation;
    _bytes = null;
    _busy = false;
    notifyListeners();
    if (uid == null) return;

    try {
      final image = await download(uid);
      if (_generation != generation) return;
      _bytes = image;
      notifyListeners();
    } catch (_) {
      // Keep the default image for new profiles and unavailable downloads.
    }
  }

  Future<bool> choosePhoto() async {
    if (_busy) return false;
    final uid = _userId;
    if (uid == null) throw StateError('Sign in required');
    final generation = _generation;
    _busy = true;
    notifyListeners();
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 768,
        maxHeight: 768,
        requestFullMetadata: false,
      );
      if (photo == null || generation != _generation) return false;
      final image = await _asPng(await photo.readAsBytes());
      if (generation != _generation || uid != _client.auth.currentUser?.id) {
        return false;
      }
      await _client.storage.from('avatars').uploadBinary(
            '$uid/avatar.png',
            image,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              cacheControl: '0',
              upsert: true,
            ),
          );
      if (generation != _generation) return false;
      // Ignore any earlier download that finishes after this upload.
      _generation++;
      _bytes = image;
      _busy = false;
      notifyListeners();
      return true;
    } finally {
      if (generation == _generation) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  Future<Uint8List> _asPng(Uint8List source) async {
    final codec = await ui.instantiateImageCodec(source);
    try {
      final frame = await codec.getNextFrame();
      try {
        final data =
            await frame.image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw const FormatException('Invalid photo');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
