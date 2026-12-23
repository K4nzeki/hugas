import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import 'supabase_service.dart';

class AppStore extends ChangeNotifier {
  Family? family;
  List<Sibling> siblings = [];
  List<Wash> washes = [];
  Sibling? currentUser;
  bool isInitialized = false;
  bool isRefreshing = false;
  String? errorMessage;

  RealtimeChannel? _realtimeChannel;

  AppStore();

  static const String _kCacheKey = 'cached_app_state_v1';

  // Initialize store: 1. Draw cached JSON state instantly, 2. Refresh from network, 3. Setup Realtime
  Future<void> initStore(Family initialFamily) async {
    family = initialFamily;
    await _loadFromCache();
    isInitialized = true;
    notifyListeners();

    // Background network refresh
    refreshFromNetwork();

    // Subscribe to Supabase Realtime for live updates across devices
    _setupRealtimeSubscription();
  }

  // Load cached JSON from SharedPreferences for 0ms initial load
  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_kCacheKey);
      final savedDeviceSiblingId = prefs.getString('device_sibling_id');

      if (cachedJson != null && cachedJson.isNotEmpty) {
        final Map<String, dynamic> data = jsonDecode(cachedJson);
        if (data['family'] != null) {
          family = Family.fromJson(data['family']);
        }
        if (data['siblings'] != null) {
          siblings = (data['siblings'] as List)
              .map((x) => Sibling.fromJson(x))
              .toList();
        }
        if (data['washes'] != null) {
          washes = (data['washes'] as List)
              .map((x) => Wash.fromJson(x))
              .toList();
        }
      }

      if (savedDeviceSiblingId != null && siblings.isNotEmpty) {
        final found = siblings.where((s) => s.id == savedDeviceSiblingId);
        if (found.isNotEmpty) {
          currentUser = found.first;
        }
      }
    } catch (_) {}
  }

  // Save current state as JSON in SharedPreferences
  Future<void> _saveToCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> data = {
        'family': family?.toJson(),
        'siblings': siblings.map((s) => s.toJson()).toList(),
        'washes': washes.map((w) => w.toJson()).toList(),
      };
      await prefs.setString(_kCacheKey, jsonEncode(data));
      if (currentUser != null) {
        await prefs.setString('device_sibling_id', currentUser!.id);
      }
    } catch (_) {}
  }

  // Background Network Refresh - Never blanks screen or shows full spinner
  Future<void> refreshFromNetwork() async {
    if (family == null) return;
    isRefreshing = true;
    notifyListeners();

    try {
      final fetchedSiblings = await SupabaseService.instance.getSiblings(family!.id);
      final fetchedWashes = await SupabaseService.instance.getWashes(family!.id);

      siblings = fetchedSiblings;
      washes = fetchedWashes;

      final prefs = await SharedPreferences.getInstance();
      final savedDeviceSiblingId = prefs.getString('device_sibling_id');
      if (savedDeviceSiblingId != null) {
        final found = siblings.where((s) => s.id == savedDeviceSiblingId);
        if (found.isNotEmpty) {
          currentUser = found.first;
        }
      } else if (siblings.isNotEmpty) {
        currentUser = siblings.first;
      }

      isRefreshing = false;
      errorMessage = null;
      await _saveToCache();
      notifyListeners();
    } catch (e) {
      isRefreshing = false;
      errorMessage = 'Network offline: Using cached data';
      notifyListeners();
    }
  }

  // Setup Supabase Realtime listeners for siblings & washes
  void _setupRealtimeSubscription() {
    if (family == null) return;
    try {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = SupabaseService.instance.client
          .channel('public:family_${family!.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'siblings',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'family_id',
              value: family!.id,
            ),
            callback: (payload) {
              refreshFromNetwork();
            },
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'washes',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'family_id',
              value: family!.id,
            ),
            callback: (payload) {
              refreshFromNetwork();
            },
          )
          .subscribe();
    } catch (_) {}
  }

  // Local calculation: Who is next?
  Sibling? get nextSibling {
    final available = siblings.where((s) => !s.isAway).toList();
    if (available.isEmpty) {
      return siblings.isNotEmpty ? siblings.first : null;
    }

    final confirmedWashes = washes.where((w) => w.status == 'confirmed').toList();
    Map<String, int> washCounts = {};
    Map<String, DateTime> lastWashTime = {};

    for (var s in siblings) {
      washCounts[s.id] = s.startingTotal;
    }

    for (var w in confirmedWashes) {
      washCounts[w.washerId] = (washCounts[w.washerId] ?? 0) + 1;
      if (!lastWashTime.containsKey(w.washerId) ||
          w.loggedAt.isAfter(lastWashTime[w.washerId]!)) {
        lastWashTime[w.washerId] = w.loggedAt;
      }
    }

    int minWashes = 999999;
    for (var s in available) {
      int count = washCounts[s.id] ?? 0;
      if (count < minWashes) {
        minWashes = count;
      }
    }

    final candidates = available
        .where((s) => (washCounts[s.id] ?? 0) == minWashes)
        .toList();

    if (candidates.length == 1) return candidates.first;

    candidates.sort((a, b) {
      final timeA = lastWashTime[a.id];
      final timeB = lastWashTime[b.id];
      if (timeA == null && timeB == null) return a.ageOrder.compareTo(b.ageOrder);
      if (timeA == null) return -1;
      if (timeB == null) return 1;
      return timeA.compareTo(timeB);
    });

    return candidates.first;
  }

  // Local calculation: Eldest available confirmer
  Sibling? getEldestConfirmer(String washerId) {
    final available = siblings.where((s) => !s.isAway).toList();
    available.sort((a, b) => a.ageOrder.compareTo(b.ageOrder));

    for (var s in available) {
      if (s.id != washerId) return s;
    }
    if (available.isNotEmpty) return available.first;
    return null;
  }

  // Local calculation: Start of current week (Monday 00:00:00 local time)
  DateTime get startOfWeek {
    final now = DateTime.now();
    final localNow = now.toLocal();
    final monday = localNow.subtract(Duration(days: localNow.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day, 0, 0, 0);
  }

  // OPTIMISTIC UI: Toggle Away Status (0ms local frame update + background sync + rollback)
  Future<bool> toggleAwayOptimistic(Sibling sibling) async {
    final oldState = sibling.isAway;
    final newState = !oldState;

    // Update in local store immediately
    final index = siblings.indexWhere((s) => s.id == sibling.id);
    if (index != -1) {
      siblings[index] = sibling.copyWith(isAway: newState);
      if (currentUser?.id == sibling.id) {
        currentUser = siblings[index];
      }
      notifyListeners();
      _saveToCache();
    }

    try {
      await SupabaseService.instance.updateAwayStatus(sibling.id, newState);
      return true;
    } catch (e) {
      // Rollback on error
      if (index != -1) {
        siblings[index] = sibling.copyWith(isAway: oldState);
        if (currentUser?.id == sibling.id) {
          currentUser = siblings[index];
        }
        notifyListeners();
        _saveToCache();
      }
      return false;
    }
  }

  // OPTIMISTIC UI: Log Wash (0ms local frame update + background sync + rollback)
  Future<bool> logWashOptimistic(String washerId) async {
    final now = DateTime.now();
    final tempId = 'temp_${now.millisecondsSinceEpoch}';

    final tempWash = Wash(
      id: tempId,
      familyId: family!.id,
      washerId: washerId,
      loggedAt: now,
      status: 'pending',
      createdAt: now,
    );

    washes.insert(0, tempWash);

    // If washer was away, optimistically lift away status
    int siblingIdx = siblings.indexWhere((s) => s.id == washerId);
    bool wasAway = false;
    if (siblingIdx != -1 && siblings[siblingIdx].isAway) {
      wasAway = true;
      siblings[siblingIdx] = siblings[siblingIdx].copyWith(isAway: false);
      if (currentUser?.id == washerId) currentUser = siblings[siblingIdx];
    }

    notifyListeners();
    _saveToCache();

    try {
      if (wasAway) {
        await SupabaseService.instance.updateAwayStatus(washerId, false);
      }
      final realWash = await SupabaseService.instance.logWash(
        familyId: family!.id,
        washerId: washerId,
        loggedAt: now,
      );

      // Replace temp wash with real wash from server
      int tempIdx = washes.indexWhere((w) => w.id == tempId);
      if (tempIdx != -1) {
        washes[tempIdx] = realWash;
      }
      notifyListeners();
      _saveToCache();
      return true;
    } catch (e) {
      // Rollback on error
      washes.removeWhere((w) => w.id == tempId);
      if (wasAway && siblingIdx != -1) {
        siblings[siblingIdx] = siblings[siblingIdx].copyWith(isAway: true);
        if (currentUser?.id == washerId) currentUser = siblings[siblingIdx];
      }
      notifyListeners();
      _saveToCache();
      return false;
    }
  }

  // OPTIMISTIC UI: Confirm Wash (0ms local frame update + background sync + rollback)
  Future<bool> confirmWashOptimistic(Wash wash, String confirmerId) async {
    final oldStatus = wash.status;
    final now = DateTime.now();

    int washIdx = washes.indexWhere((w) => w.id == wash.id);
    if (washIdx == -1) return false;

    washes[washIdx] = Wash(
      id: wash.id,
      familyId: wash.familyId,
      washerId: wash.washerId,
      coveredForId: wash.coveredForId,
      loggedAt: wash.loggedAt,
      status: 'confirmed',
      confirmedById: confirmerId,
      confirmedAt: now,
      createdAt: wash.createdAt,
    );

    // Lift away status for washer
    int washerIdx = siblings.indexWhere((s) => s.id == wash.washerId);
    bool washerWasAway = false;
    if (washerIdx != -1 && siblings[washerIdx].isAway) {
      washerWasAway = true;
      siblings[washerIdx] = siblings[washerIdx].copyWith(isAway: false);
      if (currentUser?.id == wash.washerId) currentUser = siblings[washerIdx];
    }

    notifyListeners();
    _saveToCache();

    try {
      if (washerWasAway) {
        await SupabaseService.instance.updateAwayStatus(wash.washerId, false);
      }
      await SupabaseService.instance.confirmWash(
        washId: wash.id,
        confirmerId: confirmerId,
      );
      return true;
    } catch (e) {
      // Rollback
      if (washIdx != -1) {
        washes[washIdx] = wash;
      }
      if (washerWasAway && washerIdx != -1) {
        siblings[washerIdx] = siblings[washerIdx].copyWith(isAway: true);
        if (currentUser?.id == wash.washerId) currentUser = siblings[washerIdx];
      }
      notifyListeners();
      _saveToCache();
      return false;
    }
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
}
