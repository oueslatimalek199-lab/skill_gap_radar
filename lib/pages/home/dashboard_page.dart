import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/offers_store.dart';
import '../../data/skills_store.dart';
import '../../theme/app_theme.dart';
import '../learn/learning_path_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([mySkills, offers]),
      builder: (context, _) {
        final skills = mySkills.value;
        final list = offers.value;
        final avg = averageScore(list, skills);
        final missing = topMissing(list, skills);
        final color = AppColors.scoreColor(avg.toDouble());

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('Dashboard', style: text.headlineLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'How your skills match the saved offers.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),

            // average score
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AVERAGE MATCH', style: text.labelSmall),
                    Text('$avg%', style: AppText.score(color)),
                    Text(
                      'across ${list.length} offers',
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: avg / 100,
                        minHeight: 8,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // radar: you vs market demand
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SKILL RADAR', style: text.labelSmall),
                    const SizedBox(height: AppSpacing.md),
                    _MarketRadar(skills: skills, list: list),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // top missing skills
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOP MISSING SKILLS', style: text.labelSmall),
                    const SizedBox(height: AppSpacing.md),
                    if (missing.isEmpty)
                      Text(
                        'You cover every skill in your saved offers.',
                        style: text.bodyMedium,
                      )
                    else
                      for (final m in missing.take(4))
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(m.key, style: text.titleMedium),
                                  ),
                                  Text(
                                    '${m.value}/${list.length} offers',
                                    style: text.bodySmall?.copyWith(
                                      color: AppColors.amber,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                child: LinearProgressIndicator(
                                  value: m.value / list.length,
                                  minHeight: 6,
                                  color: AppColors.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LearningPathPage(),
                          ),
                        ),
                        icon: const Icon(Icons.school_outlined),
                        label: const Text('Learning path'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // offers with their score and application status
            Text('Saved offers', style: text.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final o in list) _OfferTile(offer: o, skills: skills),
          ],
        );
      },
    );
  }
}

class _OfferTile extends StatelessWidget {
  final Offer offer;
  final List<String> skills;
  const _OfferTile({required this.offer, required this.skills});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final score = matchScore(offer, skills);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(offer.title, style: text.titleMedium),
                        Text(offer.company, style: text.bodySmall),
                      ],
                    ),
                  ),
                  Text(
                    '$score%',
                    style: text.titleMedium?.copyWith(
                      color: AppColors.scoreColor(score.toDouble()),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'More',
                    icon: const Icon(Icons.more_vert),
                    onSelected: (v) {
                      if (v == 'delete') _confirmDelete(context, offer);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'delete', child: Text('Delete offer')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  _StatusChip(status: offer.status),
                  if (offer.appliedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Text(
                        _date(offer.appliedAt!),
                        style: text.bodySmall,
                      ),
                    ),
                  const Spacer(),
                  if (offer.status == 'saved')
                    FilledButton.tonalIcon(
                      onPressed: () => _apply(context, offer),
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: const Text('Apply'),
                    )
                  else
                    PopupMenuButton<String>(
                      tooltip: 'Change status',
                      icon: const Icon(Icons.more_horiz),
                      onSelected: (s) => setOfferStatus(offer, s),
                      itemBuilder: (_) => [
                        for (final e in offerStatuses.entries)
                          PopupMenuItem(value: e.key, child: Text(e.value)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

Future<void> _apply(BuildContext context, Offer o) async {
  final uri = Uri.tryParse(o.url);
  final hasLink = uri != null && uri.hasScheme && uri.host.isNotEmpty;
  if (hasLink) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  if (!context.mounted) return;

  final applied = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Did you apply?'),
      content: Text(
        hasLink
            ? 'Mark "${o.title}" as applied once you have sent your application.'
            : 'No link is saved for this offer. Mark "${o.title}" as applied?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Not yet'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Mark as applied'),
        ),
      ],
    ),
  );
  if (applied == true) setOfferStatus(o, 'applied');
}

Future<void> _confirmDelete(BuildContext context, Offer o) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete this offer?'),
      content: Text('"${o.title}" will be removed from your dashboard.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok == true) removeOffer(o);
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      'applied' => scheme.primary,
      'interview' => AppColors.amber,
      'offer' => AppColors.success,
      'rejected' => AppColors.danger,
      _ => scheme.onSurfaceVariant,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        offerStatuses[status] ?? status,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MarketRadar extends StatelessWidget {
  final List<String> skills;
  final List<Offer> list;
  const _MarketRadar({required this.skills, required this.list});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final top =
        (demand(list).entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .take(6)
            .toList();

    if (top.length < 3) {
      return Text('Add more offers to see the radar.', style: text.bodyMedium);
    }

    final market = [
      for (final e in top) RadarEntry(value: e.value * 100 / list.length),
    ];
    final you = [
      for (final e in top)
        RadarEntry(
          value: hasSkill(skills, e.key) ? levelOf(e.key) * 100 / 3 : 0,
        ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 260,
          child: RadarChart(
            RadarChartData(
              radarShape: RadarShape.polygon,
              radarBackgroundColor: Colors.transparent,
              tickCount: 4,
              ticksTextStyle: const TextStyle(
                color: Colors.transparent,
                fontSize: 0,
              ),
              tickBorderData: const BorderSide(color: RadarChartColors.grid),
              gridBorderData: const BorderSide(color: RadarChartColors.grid),
              radarBorderData: const BorderSide(color: RadarChartColors.grid),
              titleTextStyle: text.bodySmall ?? const TextStyle(),
              getTitle: (i, angle) => RadarChartTitle(text: top[i].key),
              dataSets: [
                RadarDataSet(
                  fillColor: RadarChartColors.offerFill,
                  borderColor: RadarChartColors.offerStroke,
                  entryRadius: 3,
                  borderWidth: 2,
                  dataEntries: market,
                ),
                RadarDataSet(
                  fillColor: RadarChartColors.userFill,
                  borderColor: RadarChartColors.userStroke,
                  entryRadius: 3,
                  borderWidth: 2,
                  dataEntries: you,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Dot(color: RadarChartColors.userStroke, label: 'You'),
            const SizedBox(width: AppSpacing.lg),
            _Dot(color: RadarChartColors.offerStroke, label: 'Market demand'),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  const _Dot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: AppSpacing.xs),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
