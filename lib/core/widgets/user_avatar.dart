import 'dart:typed_data';

import 'package:docdoc/core/services/user_avatar_service.dart';
import 'package:docdoc/core/utils/assets.dart';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar(
      {super.key,
      required this.size,
      this.userId,
      this.fallback = Assets.imagesDefaultAvatar});

  final String? userId;
  final double size;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final service = UserAvatarService.instance;
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: ListenableBuilder(
          listenable: service,
          builder: (context, _) {
            final placeholder = Image.asset(fallback, fit: BoxFit.cover);
            Widget render(Uint8List? bytes) => bytes == null
                ? placeholder
                : Image.memory(bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => placeholder);
            final viewer = service.currentUserId;
            if (viewer == null || userId == '') return placeholder;
            if (userId == null || userId == viewer) {
              return render(service.bytes);
            }
            return _ReviewerAvatar(
              key: ValueKey((viewer, userId)),
              uid: userId!,
              render: render,
            );
          },
        ),
      ),
    );
  }
}

class _ReviewerAvatar extends StatefulWidget {
  const _ReviewerAvatar({super.key, required this.uid, required this.render});

  final String uid;
  final Widget Function(Uint8List?) render;

  @override
  State<_ReviewerAvatar> createState() => _ReviewerAvatarState();
}

class _ReviewerAvatarState extends State<_ReviewerAvatar> {
  late final _photo = UserAvatarService.instance.download(widget.uid);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _photo,
        builder: (_, snapshot) => widget.render(snapshot.data),
      );
}
