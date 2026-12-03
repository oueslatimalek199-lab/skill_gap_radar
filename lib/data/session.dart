// lib/data/session.dart
import 'auth_store.dart';
import 'offers_store.dart';
import 'skills_store.dart';
import 'stats_store.dart';

/// Loads everything for the logged-in user.
/// If the stored JWT was rejected (401), clears the session cleanly.
Future<void> loadAllData() async {
  pauseTracking = true;
  final skillsOk = await loadSkills();
  final offersOk = await loadOffers();
  if (!skillsOk || !offersOk) {
    await logout();
    clearSkills();
    offers.value = List.of(sampleOffers);
    scoreHistory.value = [];
    pauseTracking = false;
    return;
  }
  await loadHistory();
  pauseTracking = false;
}

/// Back to an empty state (logout, guest).
void clearAllData() {
  pauseTracking = true;
  clearSkills();
  offers.value = List.of(sampleOffers);
  scoreHistory.value = [];
  pauseTracking = false;
}
