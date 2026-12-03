// lib/data/session.dart
import 'offers_store.dart';
import 'skills_store.dart';
import 'stats_store.dart';

/// Loads everything for the logged-in user.
Future<void> loadAllData() async {
  pauseTracking = true;
  try {
    await loadSkills();
    await loadOffers();
    await loadHistory();
  } finally {
    pauseTracking = false;
  }
}

/// Back to an empty state (logout, guest).
void clearAllData() {
  pauseTracking = true;
  try {
    clearSkills();
    offers.value = List.of(sampleOffers);
    scoreHistory.value = [];
  } finally {
    pauseTracking = false;
  }
}
