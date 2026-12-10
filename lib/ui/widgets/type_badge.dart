import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/search_result.dart';

/// Etiqueta COMMIT / ARQUIVO / ANOTAÇÃO.
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key});

  final ResultType type;

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg) = switch (type) {
      ResultType.commit => (
          'COMMIT',
          Icons.commit,
          AppColors.commitSoft,
          AppColors.navy,
        ),
      ResultType.file => (
          'ARQUIVO',
          Icons.description_outlined,
          AppColors.fileSoft,
          AppColors.fileText,
        ),
      ResultType.note => (
          'ANOTAÇÃO',
          Icons.sticky_note_2_outlined,
          AppColors.cyanSoft,
          AppColors.cyanText,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: fg)),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppFonts.body(11, weight: FontWeight.w700, color: fg)
                .copyWith(letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }
}
