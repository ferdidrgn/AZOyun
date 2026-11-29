import 'package:flutter/material.dart';

import '../services/app_icon_service.dart';

/// The currently selected AZ Oyun brand icon used inside the app.
class AzAppMark extends StatelessWidget {
  const AzAppMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: AppIconService.instance,
        builder: (context, _) => ClipRRect(
          borderRadius: BorderRadius.circular(size * .23),
          child: Image.asset(
            AppIconService.instance.selectedAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      );
}
