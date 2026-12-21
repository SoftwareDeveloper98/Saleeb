import 'dart:convert';

import 'package:flutter/services.dart';

/// Reads a JSON document that ships inside the app (static content such as the
/// first-run onboarding pages). It is never a stand-in for server data.
class ShippedJson {
  const ShippedJson({this._bundle});

  final AssetBundle? _bundle;

  Future<Map<String, dynamic>> loadMap(String assetPath) async {
    final raw = await (_bundle ?? rootBundle).loadString(assetPath);
    return (jsonDecode(raw) as Map).cast<String, dynamic>();
  }
}
