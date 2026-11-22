import 'package:remindme_app/core/config/extensions/localization_extension.dart';
import 'package:flutter/widgets.dart';

class Validators {
  Validators._();

  static String? requiredField(
    BuildContext context,
    String value, {
    required String requiredMsg,
    int minLength = 1,
  }) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) {
      return requiredMsg;
    }

    if (trimmed.length < minLength) {
      return context.text.minLength(minLength);
    }

    return null;
  }

  static String? firstName(BuildContext context, String value) {
    final trimmed = value.trim();

    if (trimmed.isEmpty) {
      return context.text.firstNameRequired;
    }

    if (trimmed.length < 2) {
      return context.text.firstNameMinLength;
    }

    return null;
  }
}
