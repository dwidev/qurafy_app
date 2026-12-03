import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/recitation_feedback_colors.dart';
import 'package:qurafy_app/core/design_system/tajweed_colors.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

export 'package:qurafy_app/core/design_system/colors.dart';
export 'package:qurafy_app/core/design_system/recitation_feedback_colors.dart';
export 'package:qurafy_app/core/design_system/tajweed_colors.dart';
export 'package:qurafy_app/core/design_system/typography.dart';

extension BuildContextExt on BuildContext {
  QurafyColors get colors => Theme.of(this).extension<QurafyColors>()!;
  QurafyTypography get typography =>
      Theme.of(this).extension<QurafyTypography>()!;
  TajweedColors get tajweedColors => Theme.of(this).extension<TajweedColors>()!;
  RecitationFeedbackColors get recitationFeedback =>
      Theme.of(this).extension<RecitationFeedbackColors>()!;
  ThemeData get theme => Theme.of(this);
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  AppLocalizations get l10n => AppLocalizations.of(this);
}
