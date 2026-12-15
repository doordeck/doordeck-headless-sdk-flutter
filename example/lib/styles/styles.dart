import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

InputDecoration inputDecoration(String label) => InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );

const TextStyle errorTextStyle = TextStyle(color: Colors.red);

const TextStyle successTextStyle = TextStyle(color: Colors.green);

/// A readable message for an error thrown by the plugin.
String describeError(Object error) {
  if (error is PlatformException) {
    return '${error.code}: ${error.message ?? 'Unknown error'}';
  }
  return error.toString();
}
