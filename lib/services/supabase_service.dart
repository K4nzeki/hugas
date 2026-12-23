import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../models/swap.dart';
import '../models/history_log.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._init();
  SupabaseService._init();

  SupabaseClient get client => Supabase.instance.client;

  // Initialize Supabase (called in main.dart)
  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(url: url, anonKey: anonKey);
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

  // Sibling Operations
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
  }) async {
    final response = await client
        .from('siblings')
        .insert({
          'family_id': familyId,
          'name': name,
          'age_order': ageOrder,
          'starting_total': startingTotal,
          'is_away': false,
        })
        .select()
        .single();
    return Sibling.fromJson(response);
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
          'logged_at': loggedAt.toIso8601String(),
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
      'confirmed_at': DateTime.now().toIso8601String(),
    }).eq('id', washId);
  }

  // Helper algorithm to determine WHO IS NEXT:
  // Available sibling with fewest confirmed washes. If tied, pick the one who washed least recently.
  // A new sibling starts with the lowest current total so they don't do many washes in a row.
  Future<Sibling?> computeNextSibling(String familyId) async {
    final siblings = await getSiblings(familyId);
    final availableSiblings = siblings.where((s) => !s.isAway).toList();
    if (availableSiblings.isEmpty) {
      if (siblings.isNotEmpty) return siblings.first;
      return null;
    }

    final washes = await getWashes(familyId);
    final confirmedWashes = washes.where((w) => w.status == 'confirmed').toList();

    // Calculate total washes per sibling (startingTotal + confirmed washes count)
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

    // Find minimum wash count among available siblings
    int minWashes = 999999;
    for (var s in availableSiblings) {
      int count = washCounts[s.id] ?? 0;
      if (count < minWashes) {
        minWashes = count;
      }
    }

    // Candidates with minimum washes
    final candidates = availableSiblings
        .where((s) => (washCounts[s.id] ?? 0) == minWashes)
        .toList();

    if (candidates.length == 1) return candidates.first;

    // Tie-breaker: pick the one who washed least recently (or earliest last wash time, or null last wash time)
    candidates.sort((a, b) {
      final timeA = lastWashTime[a.id];
      final timeB = lastWashTime[b.id];
      if (timeA == null && timeB == null) return a.ageOrder.compareTo(b.ageOrder);
      if (timeA == null) return -1; // Never washed before gets priority
      if (timeB == null) return 1;
      return timeA.compareTo(timeB); // Oldest last wash time first
    });

    return candidates.first;
  }

  // Helper to determine Eldest Available Confirmer (excluding washer if possible)
  Sibling? getEldestConfirmer(List<Sibling> siblings, String washerId) {
    final available = siblings.where((s) => !s.isAway).toList();
    available.sort((a, b) => a.ageOrder.compareTo(b.ageOrder));

    // Find eldest available who is not the washer
    for (var s in available) {
      if (s.id != washerId) return s;
    }
    // If all available are the washer, return eldest available anyway
    if (available.isNotEmpty) return available.first;
    return null;
  }
}
