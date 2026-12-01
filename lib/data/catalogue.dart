import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class Service {
  final Json data;
  const Service(this.data);
  String get slug => data['slug'];
  String get portal => data['portal'];
  String name(String lang) => data[lang];
  String category(String lang) => data['category_$lang'];
  String authority(String lang) => data['authority_$lang'];
  bool matches(String term) {
    final haystack = [
      data['en'],
      data['bn'],
      data['aliases'],
      slug,
    ].join(' ').toLowerCase();
    return term
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .every(haystack.contains);
  }
}

class NavigatorApi {
  final String base;
  final http.Client client;
  NavigatorApi(this.base, this.client);
  Uri endpoint(String path) => Uri.parse('$base/api/v1/$path');
  Future<dynamic> get(String path) async {
    if (base.isEmpty) throw StateError('API unavailable');
    return _data(
      await client.get(endpoint(path)).timeout(const Duration(seconds: 15)),
    );
  }

  dynamic _data(http.Response response) {
    if (response.statusCode != 200) throw StateError('Request failed');
    return jsonDecode(utf8.decode(response.bodyBytes))['data'];
  }

  Future<Json> post(String path, Json payload) async {
    if (base.isEmpty) throw StateError('API unavailable');
    final response = await client
        .post(
          endpoint(path),
          headers: {'content-type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 60));
    return _data(response);
  }

  Future<String> transcribe(Uint8List pcm, String lang) async {
    if (base.isEmpty) throw StateError('API unavailable');
    final response = await client
        .post(
          endpoint('ai/voice/transcribe?language=$lang'),
          headers: {'content-type': 'application/octet-stream'},
          body: pcm,
        )
        .timeout(const Duration(seconds: 60));
    return _data(response)['text'];
  }

  Future<Uint8List> speak(String text, String lang) async {
    if (base.isEmpty) throw StateError('API unavailable');
    final response = await client
        .post(
          endpoint('ai/voice/speak'),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'text': text, 'language': lang}),
        )
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) throw StateError('Playback unavailable');
    return response.bodyBytes;
  }
}
