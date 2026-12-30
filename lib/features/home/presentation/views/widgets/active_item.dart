import 'package:docdoc/core/widgets/user_avatar.dart';
import 'package:docdoc/core/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class ActiveItem extends StatelessWidget {
  const ActiveItem({super.key, required this.logoName, this.isPng = false});
  final bool isPng;
  final String logoName;
  @override
  Widget build(BuildContext context) {
    return isPng
        ? CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.primaryColor,
            child: UserAvatar(size: 26, fallback: logoName),
          )
        : SvgPicture.asset(logoName);
  }
}
