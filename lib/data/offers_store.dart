// lib/data/offers_store.dart
import 'dart:convert';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'auth_store.dart';
import 'skills_store.dart';

class Offer {
  final String? id;
  final String title;
  final String company;
  final List<String> required;
  final String url;
  final String status;
  final DateTime? appliedAt;
  final String note;

  const Offer(
    this.title,
    this.company,
    this.required, {
    this.id,
    this.url = '',
    this.status = 'saved',
    this.appliedAt,
    this.note = '',
  });

  Offer copyWith({
    String? id,
    String? title,
    String? company,
    List<String>? required,
    String? url,
    String? status,
    DateTime? appliedAt,
    bool clearAppliedAt = false,
    String? note,
  }) => Offer(
    title ?? this.title,
    company ?? this.company,
    required ?? this.required,
    id: id ?? this.id,
    url: url ?? this.url,
    status: status ?? this.status,
    appliedAt: clearAppliedAt ? null : (appliedAt ?? this.appliedAt),
    note: note ?? this.note,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'company': company,
    'required': required,
    'url': url,
    'status': status,
    'note': note,
  };

  factory Offer.fromJson(Map<String, dynamic> j) => Offer(
    (j['title'] ?? '') as String,
    (j['company'] ?? '') as String,
    List<String>.from((j['required'] as List?) ?? const []),
    id: j['id'] as String?,
    url: (j['url'] ?? '') as String,
    status: (j['status'] ?? 'saved') as String,
    appliedAt: j['appliedAt'] == null
        ? null
        : DateTime.tryParse(j['appliedAt'] as String)?.toLocal(),
    note: (j['note'] ?? '') as String,
  );
}

/// Normalizes an offer URL (adds `https://` if missing) and returns null if invalid.
Uri? parseOfferUri(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (!uri.host.contains('.') && uri.host != 'localhost') return null;
  return uri;
}

/// Returns a clean URL string if valid, otherwise returns the trimmed input.
String normalizeOfferUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  return parseOfferUri(trimmed)?.toString() ?? trimmed;
}

/// Application status of an offer, in order.
const offerStatuses = {
  'saved': 'Saved',
  'applied': 'Applied',
  'interview': 'Interview',
  'offer': 'Offer',
  'rejected': 'Rejected',
};

/// Sample offers: what guests see, and what new accounts start with.
const sampleOffers = [
  Offer('Data Analyst Intern', 'Company A', [
    'SQL',
    'Power BI',
    'Python',
    'Git',
  ]),
  Offer('Flutter Developer', 'Company B', ['Flutter', 'Dart', 'Git', 'Docker']),
  Offer('Full Stack Developer', 'Company C', [
    'React',
    'Node.js',
    'Docker',
    'Git',
  ]),
  Offer('BI Developer', 'Company D', ['SQL', 'Power BI', 'Python', 'Docker']),
];

/// Offers on screen. Guests see the samples, accounts load theirs from the API.
final ValueNotifier<List<Offer>> offers = ValueNotifier<List<Offer>>(
  List.of(sampleOffers),
);

bool _sameOffer(Offer a, Offer b) =>
    (a.id != null && b.id != null) ? a.id == b.id : identical(a, b);

void _replaceOffer(Offer target, Offer updated) {
  offers.value = [
    for (final x in offers.value) _sameOffer(x, target) ? updated : x,
  ];
}

Future<bool> loadOffers() async {
  final r = await api('GET', '/offers');
  if (r == null) return true;
  if (r.statusCode == 401) return false;
  if (r.statusCode != 200) return true;
  offers.value = (jsonDecode(r.body) as List)
      .map((e) => Offer.fromJson(e as Map<String, dynamic>))
      .toList();
  return true;
}

Future<void> addOffer(Offer o) async {
  final clean = o.copyWith(url: normalizeOfferUrl(o.url));
  offers.value = [clean, ...offers.value];
  final r = await api('POST', '/offers', clean.toJson());
  if (r == null || r.statusCode != 201) return;

  final created = Offer.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  _replaceOffer(clean, created);
}

Future<void> applyToOffer(Offer o, {String? url, String? note}) async {
  final nextUrl = url != null ? normalizeOfferUrl(url) : o.url;
  final nextNote = note != null ? note.trim() : o.note;
  final updated = o.copyWith(
    status: 'applied',
    appliedAt: o.appliedAt ?? DateTime.now(),
    url: nextUrl,
    note: nextNote,
  );
  _replaceOffer(o, updated);

  if (o.id != null) {
    final r = await api('PUT', '/offers/${o.id}', {
      'status': 'applied',
      'url': nextUrl,
      'note': nextNote,
    });
    if (r != null && r.statusCode == 200) {
      _replaceOffer(
        updated,
        Offer.fromJson(jsonDecode(r.body) as Map<String, dynamic>),
      );
    }
  } else if (isLoggedIn) {
    final r = await api('POST', '/offers', updated.toJson());
    if (r != null && r.statusCode == 201) {
      _replaceOffer(
        updated,
        Offer.fromJson(jsonDecode(r.body) as Map<String, dynamic>),
      );
    }
  }
}

Future<void> updateOfferDetails(Offer o, {String? url, String? note}) async {
  final nextUrl = url != null ? normalizeOfferUrl(url) : o.url;
  final nextNote = note != null ? note.trim() : o.note;
  final updated = o.copyWith(url: nextUrl, note: nextNote);
  _replaceOffer(o, updated);

  if (o.id != null) {
    final r = await api('PUT', '/offers/${o.id}', {
      'url': nextUrl,
      'note': nextNote,
    });
    if (r != null && r.statusCode == 200) {
      _replaceOffer(
        updated,
        Offer.fromJson(jsonDecode(r.body) as Map<String, dynamic>),
      );
    }
  }
}

Future<void> setOfferStatus(Offer o, String status) async {
  final updated = o.copyWith(
    status: status,
    clearAppliedAt: status == 'saved',
    appliedAt: status == 'applied' && o.appliedAt == null
        ? DateTime.now()
        : null,
  );
  _replaceOffer(o, updated);
  if (o.id != null) {
    final r = await api('PUT', '/offers/${o.id}', {'status': status});
    if (r != null && r.statusCode == 200) {
      _replaceOffer(
        updated,
        Offer.fromJson(jsonDecode(r.body) as Map<String, dynamic>),
      );
    }
  }
}

Future<void> deleteOffer(Offer o) async {
  offers.value = offers.value.where((x) => !_sameOffer(x, o)).toList();
  if (o.id != null) {
    await api('DELETE', '/offers/${o.id}');
  }
}

bool hasSkill(List<String> skills, String s) =>
    skills.any((m) => m.toLowerCase() == s.toLowerCase());

/// Level an offer is assumed to expect (2 = intermediate).
const kRequiredLevel = 2;

/// Match score (0-100): a skill at beginner level counts half,
/// intermediate or advanced counts fully.
int matchScore(Offer o, List<String> skills) {
  if (o.required.isEmpty) return 0;
  var points = 0.0;
  for (final r in o.required) {
    if (hasSkill(skills, r)) {
      points += min(levelOf(r), kRequiredLevel) / kRequiredLevel;
    }
  }
  return (points * 100 / o.required.length).round();
}

int averageScore(List<Offer> list, List<String> skills) {
  if (list.isEmpty) return 0;
  final sum = list.fold<int>(0, (a, o) => a + matchScore(o, skills));
  return (sum / list.length).round();
}

/// How many offers require each skill.
Map<String, int> demand(List<Offer> list) {
  final m = <String, int>{};
  for (final o in list) {
    for (final r in o.required) {
      m[r] = (m[r] ?? 0) + 1;
    }
  }
  return m;
}

/// Skills the user lacks, most demanded first.
List<MapEntry<String, int>> topMissing(List<Offer> list, List<String> skills) {
  final out =
      demand(list).entries.where((e) => !hasSkill(skills, e.key)).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
  return out;
}

/// Skills the app knows how to detect in an offer text.
const knownSkills = [
  'Flutter',
  'Dart',
  'Python',
  'SQL',
  'Power BI',
  'Node.js',
  'React',
  'Git',
  'Docker',
  'Django',
  'Java',
  'JavaScript',
  'TypeScript',
  'Kotlin',
  'PHP',
  'Laravel',
  'Angular',
  'Vue',
  'MongoDB',
  'PostgreSQL',
  'Excel',
  'Tableau',
  'Spark',
  'Kubernetes',
  'AWS',
  'Azure',
  'CI/CD',
  'Linux',
  'Figma',
  'Scrum',
];

/// Finds the known skills mentioned in a text (whole words only).
List<String> extractSkills(String text) {
  final t = text.toLowerCase();
  return knownSkills.where((s) {
    final pattern = RegExp(
      '(?<![a-z0-9])${RegExp.escape(s.toLowerCase())}(?![a-z0-9])',
    );
    return pattern.hasMatch(t);
  }).toList();
}
