import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class Provider {
  String name, baseUrl, apiKey, model, type; // type: openai | anthropic
  bool enabled;
  Provider(this.name, this.baseUrl, this.apiKey, this.model, this.type, [this.enabled = true]);
  Map<String, dynamic> toJson() =>
      {'n': name, 'u': baseUrl, 'k': apiKey, 'm': model, 't': type, 'e': enabled};
  factory Provider.fromJson(Map j) => Provider(j['n'], j['u'], j['k'], j['m'], j['t'], j['e']);

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        if (type == 'anthropic') ...{'x-api-key': apiKey, 'anthropic-version': '2023-06-01'}
        else 'authorization': 'Bearer $apiKey',
      };

  Uri _uri(String path) {
    final u = Uri.parse(baseUrl.replaceAll(RegExp(r'/+$'), '') + path);
    if (u.scheme != 'https') throw 'يجب أن يبدأ الرابط بـ https';
    return u;
  }

  Map _decode(http.Response r) {
    if (r.statusCode >= 300) {
      final body = utf8.decode(r.bodyBytes).replaceAll(apiKey.isEmpty ? '\u0000' : apiKey, '***');
      throw 'خطأ ${r.statusCode}: ${body.length > 300 ? body.substring(0, 300) : body}';
    }
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  Future<List<String>> models() async {
    final r = await http.get(_uri('/models'), headers: _headers).timeout(const Duration(seconds: 30));
    return [for (final m in _decode(r)['data'] as List) m['id'] as String];
  }

  Future<String> chat(List<Map<String, String>> messages) async {
    final anthropic = type == 'anthropic';
    final r = await http
        .post(_uri(anthropic ? '/messages' : '/chat/completions'),
            headers: _headers,
            body: jsonEncode({'model': model, 'messages': messages, if (anthropic) 'max_tokens': 4096}))
        .timeout(const Duration(seconds: 120));
    final j = _decode(r);
    if (anthropic) {
      return (j['content'] as List).where((c) => c['type'] == 'text').map((c) => c['text']).join();
    }
    return j['choices'][0]['message']['content'] ?? '';
  }
}

class Store extends ChangeNotifier {
  final _s = const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));
  List<Provider> providers = [];
  List<Map<String, String>> messages = [];
  int selected = 0;

  List<Provider> get active => providers.where((p) => p.enabled).toList();
  Provider? get current => active.isEmpty ? null : active[selected.clamp(0, active.length - 1)];

  Future<void> load() async {
    try {
      final p = await _s.read(key: 'providers');
      final m = await _s.read(key: 'messages');
      if (p != null) providers = [for (final j in jsonDecode(p)) Provider.fromJson(j)];
      if (m != null) messages = [for (final j in jsonDecode(m)) Map<String, String>.from(j)];
    } catch (_) {}
    notifyListeners();
  }

  Future<void> save() async {
    notifyListeners();
    await _s.write(key: 'providers', value: jsonEncode(providers));
    await _s.write(key: 'messages', value: jsonEncode(messages));
  }
}

const presets = {
  'OpenAI': ['https://api.openai.com/v1', 'openai'],
  'Gemini': ['https://generativelanguage.googleapis.com/v1beta/openai', 'openai'],
  'Claude': ['https://api.anthropic.com/v1', 'anthropic'],
  'DeepSeek': ['https://api.deepseek.com/v1', 'openai'],
  'Groq': ['https://api.groq.com/openai/v1', 'openai'],
  'OpenRouter': ['https://openrouter.ai/api/v1', 'openai'],
  'Hugging Face': ['https://router.huggingface.co/v1', 'openai'],
  'Together': ['https://api.together.xyz/v1', 'openai'],
  'مخصص': ['', 'openai'],
};
