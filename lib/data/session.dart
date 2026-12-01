import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogue.dart';

class Session extends ChangeNotifier {
  Session(this.prefs, this.api, this.services);
  final SharedPreferences prefs;
  final NavigatorApi api;
  List<Service> services;
  List<Json> videos = [], updates = [], walkthroughs = [];
  final Map<String, List<Json>> conversations = {};
  bool loading = false, offline = true;
  String voiceMode = "unknown";
  int chatGeneration = 0;
  static Future<Session> load(NavigatorApi api) async {
    final raw = jsonDecode(
      await rootBundle.loadString('assets/catalogue.json'),
    ) as List;
    final guides = jsonDecode(
      await rootBundle.loadString('assets/walkthroughs.json'),
    ) as List;
    return Session(
      await SharedPreferences.getInstance(),
      api,
      raw.cast<Json>().map(Service.new).toList(),
    )..walkthroughs = guides.cast<Json>();
  }

  String get lang => prefs.getString('language') ?? 'bn';
  bool get onboarded => prefs.getBool('onboarded') ?? false;
  bool get large => prefs.getBool('large') ?? false;
  bool get playback => prefs.getBool('playback') ?? true;
  bool get showUpdates => prefs.getBool('updates') ?? true;
  Set<String> get saved => (prefs.getStringList('saved') ?? []).toSet();
  Future<void> language(String lang) async {
    await prefs.setString('language', lang);
    notifyListeners();
  }

  Future<void> option(String key, bool value) async {
    await prefs.setBool(key, value);
    notifyListeners();
  }

  Future<void> bookmark(String key) async {
    final keys = saved;
    if (!keys.remove(key)) keys.add(key);
    await prefs.setStringList('saved', keys.toList());
    notifyListeners();
  }

  Future<void> clearSaved() async {
    await prefs.remove('saved');
    notifyListeners();
  }

  void clearChat() {
    chatGeneration++;
    conversations.clear();
    notifyListeners();
  }

  Service? find(String? slug) =>
      services.where((s) => s.slug == slug).firstOrNull;
  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    notifyListeners();
    try {
      final pages = <Json>[];
      while (true) {
        final page = (await api.get(
          'services?limit=100&offset=${pages.length}',
        ) as List).cast<Json>();
        pages.addAll(page);
        if (page.length < 100) break;
      }
      final extra = await Future.wait([
        api.get('videos'),
        api.get('updates'),
        api.get('capabilities'),
      ]);
      voiceMode = extra[2]['speech'];
      services = pages.map(Service.new).toList();
      videos = (extra[0] as List).cast<Json>();
      updates = (extra[1] as List).cast<Json>();
      offline = false;
    } catch (_) {
      offline = true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

class Scope extends InheritedNotifier<Session> {
  const Scope({super.key, required Session session, required super.child})
    : super(notifier: session);
  static Session of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<Scope>()!.notifier!;
}
