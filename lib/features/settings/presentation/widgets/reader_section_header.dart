import 'package:flutter/material.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';

class ReaderSectionHeader extends StatelessWidget {
  final String title;

  const ReaderSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return QfSectionLabel(title);
  }
}
