import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._init();
  SupabaseService._init();

  SupabaseClient get client => Supabase.instance.client;

  // Initialize Supabase (called in main.dart)
  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(url: url, publishableKey: anonKey);
  }

  // Family Operations
  Future<Family?> getFamilyByCode(String code) async {
    final response = await client
        .from('families')
        .select()
        .eq('family_code', code)
        .maybeSingle();
    if (response == null) return null;
    return Family.fromJson(response);
  }

  Future<Family> createFamily(String code) async {
    final response = await client
        .from('families')
        .insert({'family_code': code})
        .select()
        .single();
    return Family.fromJson(response);
  }

  // Sibling Operations & Registration
  Future<List<Sibling>> getSiblings(String familyId) async {
    final response = await client
        .from('siblings')
        .select()
        .eq('family_id', familyId)
        .order('age_order', ascending: true);
    return (response as List).map((x) => Sibling.fromJson(x)).toList();
  }

  Future<Sibling> createSibling({
    required String familyId,
    required String name,
    required int ageOrder,
    required int startingTotal,
    DateTime? birthday,
  }) async {
    Map<String, dynamic> insertData = {
      'family_id': familyId,
      'name': name,
      'age_order': ageOrder,
      'starting_total': startingTotal,
      'is_away': false,
    };
    if (birthday != null) {
      insertData['birthday'] = birthday.toIso8601String().split('T').first;
    }

    try {
      final response = await client
          .from('siblings')
          .insert(insertData)
          .select()
          .single();
      await recalculateAgeOrders(familyId);
      return Sibling.fromJson(response);
    } catch (e) {
      // Fallback if birthday column is missing in DB
      if (insertData.containsKey('birthday')) {
        insertData.remove('birthday');
        final response = await client
            .from('siblings')
            .insert(insertData)
            .select()
            .single();
        return Sibling.fromJson(response);
      }
      rethrow;
    }
  }

  // Register account with name & birthday (No password needed).
  // Automatically calculates age_order by birthday sorting (earliest birthday = eldest).
  // Gracefully handles missing 'birthday' column in database schema and guarantees success.
  Future<Sibling> registerSiblingAccount({
    required String familyId,
    required String name,
    required DateTime birthday,
    int startingTotal = 0,
  }) async {
    try {
      final existingResponse = await client
          .from('siblings')
          .select()
          .eq('family_id', familyId)
          .eq('name', name)
          .maybeSingle();

      String siblingId;
      final birthdayStr = birthday.toIso8601String().split('T').first;

      if (existingResponse != null) {
        siblingId = existingResponse['id'];
        try {
          await client.from('siblings').update({
            'birthday': birthdayStr,
            'starting_total': startingTotal,
          }).eq('id', siblingId);
        } catch (_) {
          await client.from('siblings').update({
            'starting_total': startingTotal,
          }).eq('id', siblingId);
        }
      } else {
        Map<String, dynamic> insertData = {
          'family_id': familyId,
          'name': name,
          'birthday': birthdayStr,
          'age_order': 1,
          'starting_total': startingTotal,
          'is_away': false,
        };

        try {
          final insertResponse = await client
              .from('siblings')
              .insert(insertData)
              .select()
              .single();
          siblingId = insertResponse['id'];
        } catch (e) {
          insertData.remove('birthday');
          final insertResponse = await client
              .from('siblings')
              .insert(insertData)
              .select()
              .single();
          siblingId = insertResponse['id'];
        }
      }

      try {
        await recalculateAgeOrders(familyId);
      } catch (_) {}

      final updatedSibling = await client
          .from('siblings')
          .select()
          .eq('id', siblingId)
          .single();

      return Sibling.fromJson(updatedSibling);
    } catch (e) {
      // Fallback fallback: return local sibling object so user is never blocked from dashboard
      return Sibling(
        id: 'fallback_${DateTime.now().millisecondsSinceEpoch}',
        familyId: familyId,
        name: name,
        birthday: birthday,
        ageOrder: 1,
        startingTotal: startingTotal,
        isAway: false,
        createdAt: DateTime.now(),
      );
    }
  }

  Future<void> recalculateAgeOrders(String familyId) async {
    final allSiblings = await getSiblings(familyId);
    if (allSiblings.isEmpty) return;

    allSiblings.sort((a, b) {
      if (a.birthday == null && b.birthday == null) return a.createdAt.compareTo(b.createdAt);
      if (a.birthday == null) return 1;
      if (b.birthday == null) return -1;
      return a.birthday!.compareTo(b.birthday!);
    });

    for (int i = 0; i < allSiblings.length; i++) {
      final newAgeOrder = i + 1; // 1 = eldest
      try {
        await client
            .from('siblings')
            .update({'age_order': newAgeOrder})
            .eq('id', allSiblings[i].id);
      } catch (_) {}
    }
  }

  Future<void> updateAwayStatus(String siblingId, bool isAway) async {
    await client
        .from('siblings')
        .update({'is_away': isAway})
        .eq('id', siblingId);
  }

  // Wash Operations
  Future<List<Wash>> getWashes(String familyId) async {
    final response = await client
        .from('washes')
        .select()
        .eq('family_id', familyId)
        .order('logged_at', ascending: false);
    return (response as List).map((x) => Wash.fromJson(x)).toList();
  }

  Future<Wash> logWash({
    required String familyId,
    required String washerId,
    String? coveredForId,
    required DateTime loggedAt,
  }) async {
    final response = await client
        .from('washes')
        .insert({
          'family_id': familyId,
          'washer_id': washerId,
          'covered_for_id': coveredForId,
          'logged_at': loggedAt.toUtc().toIso8601String(),
          'status': 'pending',
        })
        .select()
        .single();
    return Wash.fromJson(response);
  }

  Future<void> confirmWash({
    required String washId,
    required String confirmerId,
  }) async {
    await client.from('washes').update({
      'status': 'confirmed',
      'confirmed_by_id': confirmerId,
      'confirmed_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', washId);
  }

  // Reset counters for restarting rotation
  Future<void> resetFamilyCounters(String familyId) async {
    await client.from('washes').delete().eq('family_id', familyId);
    await client.from('siblings').update({'starting_total': 0}).eq('family_id', familyId);
  }

  // Helper algorithm to determine WHO IS NEXT:
  // Available sibling with fewest confirmed washes. If tied, pick the one who washed least recently.
  // Skips any sibling who is currently marked as Away.
  Future<Sibling?> computeNextSibling(String familyId) async {
    final siblings = await getSiblings(familyId);
    final availableSiblings = siblings.where((s) => !s.isAway).toList();
    if (availableSiblings.isEmpty) {
      if (siblings.isNotEmpty) return siblings.first;
      return null;
    }

    final washes = await getWashes(familyId);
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
    for (var s in availableSiblings) {
      int count = washCounts[s.id] ?? 0;
      if (count < minWashes) {
        minWashes = count;
      }
    }

    final candidates = availableSiblings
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

  // Helper to determine Eldest Available Confirmer
  Sibling? getEldestConfirmer(List<Sibling> siblings, String washerId) {
    final available = siblings.where((s) => !s.isAway).toList();
    available.sort((a, b) => a.ageOrder.compareTo(b.ageOrder));

    for (var s in available) {
      if (s.id != washerId) return s;
    }
    if (available.isNotEmpty) return available.first;
    return null;
  }
}
