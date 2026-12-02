import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

//RECUADROS QUE 'PERMITEN' SUBIR CONTENIDO, FALTA AGREGARLO AL ONTAP XD
//MERAMENTE DEMOSTRATIVO
class UploadBox extends StatelessWidget {
  const UploadBox({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.15,
      child: Material(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary, width: 1.4),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.upload_rounded, color: AppColors.ink, size: 28),
                const SizedBox(height: 6),
                Text(label, style: AppText.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}