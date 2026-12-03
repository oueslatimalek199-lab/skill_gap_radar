// lib/data/api_client.dart
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_store.dart';

const _timeout = Duration(seconds: 8);

/// Calls the API with the user's token.
/// Returns null for guests, when the API is offline or too slow,
/// and when the session has expired (the user is then logged out).
Future<http.Response?> api(
  String method,
  String path, [
  Map<String, dynamic>? body,
]) async {
  if (!isLoggedIn) return null;
  try {
    final uri = Uri.parse('$apiBase$path');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $authToken',
    };

    final http.Response r;
    switch (method) {
      case 'GET':
        r = await http.get(uri, headers: headers).timeout(_timeout);
      case 'POST':
        r = await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(_timeout);
      case 'PUT':
        r = await http
            .put(uri, headers: headers, body: jsonEncode(body))
            .timeout(_timeout);
      case 'DELETE':
        r = await http.delete(uri, headers: headers).timeout(_timeout);
      default:
        return null;
    }

    if (r.statusCode == 401) {
      onSessionExpired?.call();
      return null;
    }
    return r;
  } catch (_) {
    // API offline: the change stays in memory only
    return null;
  }
}
