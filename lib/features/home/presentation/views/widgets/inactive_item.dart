import 'package:docdoc/core/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class InActiveItem extends StatelessWidget {
  const InActiveItem({super.key, required this.logoName, this.isPng = false});
  final bool isPng;
  final String logoName;
  @override
  Widget build(BuildContext context) {
    return isPng
        ? Center(child: UserAvatar(size: 30, fallback: logoName))
        : SvgPicture.asset(logoName);
  }
}
