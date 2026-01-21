import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/constants.dart';

class StorageService {
  static const String _contactsKey = 'contacts';
  static const String _historyKey = 'history';
  static const String _phrasesKey = 'quick_phrases';
  static const String _statsKey = 'usage_stats';
  static const String _settingsKey = 'settings';

  SharedPreferences? _prefs;

  Future<void> init() async {
    await initialize();
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Contacts
  Future<List<Contact>> getContacts() async {
    final jsonStr = _prefs?.getString(_contactsKey);
    if (jsonStr == null) return [];

    final List<dynamic> jsonList = json.decode(jsonStr);
    return jsonList.map((j) => Contact.fromJson(j)).toList();
  }

  Future<void> saveContacts(List<Contact> contacts) async {
    final jsonList = contacts.map((c) => c.toJson()).toList();
    await _prefs?.setString(_contactsKey, json.encode(jsonList));
  }

  Future<void> saveContact(Contact contact) async {
    final contacts = await getContacts();
    final index = contacts.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      contacts[index] = contact;
    } else {
      contacts.add(contact);
    }
    await saveContacts(contacts);
  }

  Future<void> deleteContact(String contactId) async {
    final contacts = await getContacts();
    contacts.removeWhere((c) => c.id == contactId);
    await saveContacts(contacts);
  }

  // History
  Future<List<HistoryEntry>> getHistory() async {
    final jsonStr = _prefs?.getString(_historyKey);
    if (jsonStr == null) return [];

    final List<dynamic> jsonList = json.decode(jsonStr);
    return jsonList.map((j) => HistoryEntry.fromJson(j)).toList();
  }

  Future<void> saveHistory(List<HistoryEntry> history) async {
    final jsonList =
        history.take(maxHistoryItems).map((h) => h.toJson()).toList();
    await _prefs?.setString(_historyKey, json.encode(jsonList));
  }

  Future<void> addHistoryEntry(HistoryEntry entry) async {
    final history = await getHistory();
    history.insert(0, entry);
    await saveHistory(history);
  }

  Future<void> deleteHistoryEntry(String entryId) async {
    final history = await getHistory();
    history.removeWhere((e) => e.id == entryId);
    await saveHistory(history);
  }

  Future<void> clearHistory() async {
    await _prefs?.remove(_historyKey);
  }

  // Quick Phrases
  Future<List<QuickPhrase>> getQuickPhrases() async {
    final jsonStr = _prefs?.getString(_phrasesKey);
    if (jsonStr == null) {
      // Return default phrases
      return defaultQuickPhrases
          .asMap()
          .entries
          .map((e) => QuickPhrase(
                id: 'default_${e.key}',
                text: e.value,
                createdAt: DateTime.now(),
              ))
          .toList();
    }

    final List<dynamic> jsonList = json.decode(jsonStr);
    return jsonList.map((j) => QuickPhrase.fromJson(j)).toList();
  }

  Future<void> saveQuickPhrases(List<QuickPhrase> phrases) async {
    final jsonList = phrases.map((p) => p.toJson()).toList();
    await _prefs?.setString(_phrasesKey, json.encode(jsonList));
  }

  // Usage Statistics
  Future<UsageStats> getStats() async {
    final jsonStr = _prefs?.getString(_statsKey);
    if (jsonStr == null) {
      return UsageStats(lastUpdated: DateTime.now());
    }

    return UsageStats.fromJson(json.decode(jsonStr));
  }

  Future<void> saveStats(UsageStats stats) async {
    await _prefs?.setString(_statsKey, json.encode(stats.toJson()));
  }

  // Settings
  Future<double> getHoldTime() async {
    return _prefs?.getDouble('holdTime') ?? defaultHoldTime;
  }

  Future<void> setHoldTime(double time) async {
    await _prefs?.setDouble('holdTime', time);
  }

  Future<bool> getHapticsEnabled() async {
    return _prefs?.getBool('hapticsEnabled') ?? true;
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    await _prefs?.setBool('hapticsEnabled', enabled);
  }

  Future<String> getCameraFacing() async {
    return _prefs?.getString('cameraFacing') ?? 'front';
  }

  Future<void> setCameraFacing(String facing) async {
    await _prefs?.setString('cameraFacing', facing);
  }
}
