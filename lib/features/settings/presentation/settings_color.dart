import 'package:flutter/material.dart';

Color settingsColorWithOpacity(Color color, double opacity) =>
    color.withAlpha((opacity * 255).round());
