import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

export 'package:qurafy_app/core/design_system/colors.dart';
export 'package:qurafy_app/core/design_system/typography.dart';

extension BuildContextExt on BuildContext {
  QurafyColors get colors => Theme.of(this).extension<QurafyColors>()!;
  QurafyTypography get typography =>
      Theme.of(this).extension<QurafyTypography>()!;
  ThemeData get theme => Theme.of(this);
  MediaQueryData get mediaQuery => MediaQuery.of(this);
}
