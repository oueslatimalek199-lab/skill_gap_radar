import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/offers_store.dart';
import '../../data/skills_store.dart';
import '../../theme/app_theme.dart';
import '../learn/learning_path_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Offer> _filter(List<Offer> list) {
    final q = _query.trim().toLowerCase();
    return list.where((o) {
      if (_statusFilter != 'all' && o.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return o.title.toLowerCase().contains(q) ||
          o.company.toLowerCase().contains(q) ||
          o.required.any((s) => s.toLowerCase().contains(q));
    }).toList();
  }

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
        final filtered = _filter(list);
        final appliedCount = list.where((o) => o.status != 'saved').length;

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

            // offers header + search + status filters
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Saved offers (${list.length})',
                    style: text.titleMedium,
                  ),
                ),
                if (appliedCount > 0)
                  Text(
                    '$appliedCount active',
                    style: text.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Find an offer by title, company, or skill...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text('All (${list.length})'),
                      selected: _statusFilter == 'all',
                      onSelected: (_) => setState(() => _statusFilter = 'all'),
                    ),
                  ),
                  for (final e in offerStatuses.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(
                          '${e.value} (${list.where((o) => o.status == e.key).length})',
                        ),
                        selected: _statusFilter == e.key,
                        onSelected: (_) =>
                            setState(() => _statusFilter = e.key),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            if (list.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    'No offers saved yet. Go to Analyze to add a job offer.',
                    style: text.bodyMedium,
                  ),
                ),
              )
            else if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No offers match your current filter.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _query = '';
                            _statusFilter = 'all';
                          });
                        },
                        child: const Text('Reset filters'),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final o in filtered) _OfferTile(offer: o, skills: skills),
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
    final hasLink = parseOfferUri(offer.url) != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showOfferDetails(context, offer, skills),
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  offer.company,
                                  style: text.bodySmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (hasLink) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.link,
                                  size: 14,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ],
                            ],
                          ),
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
                  ],
                ),
                if (offer.required.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final req in offer.required)
                        _SkillBadge(
                          skill: req,
                          matched: hasSkill(skills, req),
                        ),
                    ],
                  ),
                ],
                if (offer.note.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    offer.note,
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _StatusChip(status: offer.status),
                    if (offer.status != 'saved' && offer.appliedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Text(
                          _date(offer.appliedAt!),
                          style: text.bodySmall,
                        ),
                      ),
                    const Spacer(),
                    if (hasLink)
                      IconButton(
                        tooltip: 'Open offer link',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.open_in_new, size: 18),
                        onPressed: () => _openOfferUrl(context, offer.url),
                      ),
                    if (offer.status == 'saved')
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () => _showApplySheet(context, offer, skills),
                        icon: const Icon(Icons.send_outlined, size: 16),
                        label: const Text('Apply'),
                      ),
                    PopupMenuButton<String>(
                      tooltip: 'Offer options',
                      icon: const Icon(Icons.more_horiz),
                      onSelected: (value) async {
                        if (value == '_details') {
                          await _showOfferDetails(context, offer, skills);
                        } else if (value == '_delete') {
                          await _confirmDelete(context, offer);
                        } else {
                          await setOfferStatus(offer, value);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: '_details',
                          child: Text('View details'),
                        ),
                        const PopupMenuDivider(),
                        for (final e in offerStatuses.entries)
                          PopupMenuItem(
                            value: e.key,
                            child: Row(
                              children: [
                                Icon(
                                  offer.status == e.key
                                      ? Icons.check
                                      : Icons.circle_outlined,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(e.value),
                              ],
                            ),
                          ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: '_delete',
                          child: Text(
                            'Delete offer',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkillBadge extends StatelessWidget {
  final String skill;
  final bool matched;
  const _SkillBadge({required this.skill, required this.matched});

  @override
  Widget build(BuildContext context) {
    final color = matched ? AppColors.success : AppColors.amber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            matched ? Icons.check : Icons.close,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            skill,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

Future<bool> _openOfferUrl(BuildContext context, String rawUrl) async {
  final uri = parseOfferUri(rawUrl);
  if (uri == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Enter a valid offer URL (https://...)')),
    );
    return false;
  }
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the offer link')),
      );
    }
    return launched;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the offer link')),
      );
    }
    return false;
  }
}

Future<void> _confirmDelete(BuildContext context, Offer offer) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete offer?'),
      content: Text('Remove "${offer.title}" from your dashboard?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok == true) {
    await deleteOffer(offer);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Removed "${offer.title}"')),
      );
    }
  }
}

Future<void> _showApplySheet(
  BuildContext context,
  Offer offer,
  List<String> skills,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ApplyOfferSheet(offer: offer, skills: skills),
  );
}

class _ApplyOfferSheet extends StatefulWidget {
  final Offer offer;
  final List<String> skills;
  const _ApplyOfferSheet({required this.offer, required this.skills});

  @override
  State<_ApplyOfferSheet> createState() => _ApplyOfferSheetState();
}

class _ApplyOfferSheetState extends State<_ApplyOfferSheet> {
  late final TextEditingController _urlCtrl = TextEditingController(
    text: widget.offer.url,
  );
  late final TextEditingController _noteCtrl = TextEditingController(
    text: widget.offer.note,
  );
  bool _submitting = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _openLink() async {
    final ok = await _openOfferUrl(context, _urlCtrl.text);
    if (ok && _urlCtrl.text.trim() != widget.offer.url) {
      await updateOfferDetails(widget.offer, url: _urlCtrl.text);
    }
  }

  Future<void> _submitApplication() async {
    setState(() => _submitting = true);
    await applyToOffer(
      widget.offer,
      url: _urlCtrl.text,
      note: _noteCtrl.text,
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Marked "${widget.offer.title}" as applied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final score = matchScore(widget.offer, widget.skills);
    final scoreColor = AppColors.scoreColor(score.toDouble());
    final missing = widget.offer.required
        .where((s) => !hasSkill(widget.skills, s))
        .toList();
    final hasValidUrl = parseOfferUri(_urlCtrl.text) != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Apply to offer', style: text.labelSmall),
                      const SizedBox(height: 4),
                      Text(widget.offer.title, style: text.titleLarge),
                      Text(widget.offer.company, style: text.bodyMedium),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '$score% match',
                    style: text.labelLarge?.copyWith(color: scoreColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: (missing.isEmpty ? AppColors.success : AppColors.amber)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: (missing.isEmpty ? AppColors.success : AppColors.amber)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                missing.isEmpty
                    ? 'You match all required skills for this role.'
                    : 'Missing skills: ${missing.join(', ')}. You can still apply now and track them in your learning path.',
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Offer link (optional)',
                hintText: 'https://company.com/careers/job-id',
                prefixIcon: Icon(Icons.link),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _noteCtrl,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Application note (optional)',
                hintText: 'e.g. Sent CV & portfolio via LinkedIn',
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (hasValidUrl) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _submitting ? null : _openLink,
                icon: const Icon(Icons.open_in_new, size: 18),
                label: const Text('Open offer link in browser'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _submitting ? null : _submitApplication,
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(
                hasValidUrl
                    ? 'Confirm & mark as applied'
                    : 'Mark as applied',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showOfferDetails(
  BuildContext context,
  Offer initialOffer,
  List<String> skills,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => ListenableBuilder(
      listenable: offers,
      builder: (_, _) {
        final offer = offers.value.firstWhere(
          (o) =>
              (o.id != null && initialOffer.id != null)
                  ? o.id == initialOffer.id
                  : identical(o, initialOffer),
          orElse: () => initialOffer,
        );
        final text = Theme.of(sheetCtx).textTheme;
        final score = matchScore(offer, skills);
        final matched = offer.required.where((s) => hasSkill(skills, s));
        final missing = offer.required.where((s) => !hasSkill(skills, s));
        final hasLink = parseOfferUri(offer.url) != null;

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(sheetCtx).colorScheme.outline,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(offer.title, style: text.titleLarge),
                          Text(offer.company, style: text.bodyMedium),
                        ],
                      ),
                    ),
                    Text(
                      '$score%',
                      style: text.headlineMedium?.copyWith(
                        color: AppColors.scoreColor(score.toDouble()),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _StatusChip(status: offer.status),
                    if (offer.status != 'saved' && offer.appliedAt != null)
                      Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: Text(
                          'Applied on ${_date(offer.appliedAt!)}',
                          style: text.bodySmall,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('YOU HAVE', style: text.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                if (matched.isEmpty)
                  Text('None of the required skills yet.', style: text.bodySmall)
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in matched)
                        _SkillBadge(skill: s, matched: true),
                    ],
                  ),
                const SizedBox(height: AppSpacing.md),
                Text('MISSING', style: text.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                if (missing.isEmpty)
                  Text('You cover every required skill.', style: text.bodySmall)
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in missing)
                        _SkillBadge(skill: s, matched: false),
                    ],
                  ),
                if (hasLink) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('OFFER LINK', style: text.labelSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(offer.url, style: text.bodySmall),
                ],
                if (offer.note.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('APPLICATION NOTE', style: text.labelSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(offer.note, style: text.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('STATUS', style: text.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final e in offerStatuses.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: offer.status == e.key,
                        onSelected: (_) => setOfferStatus(offer, e.key),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (hasLink) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => _openOfferUrl(sheetCtx, offer.url),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open offer link'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (offer.status == 'saved') ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      _showApplySheet(context, offer, skills);
                    },
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: const Text('Apply to this offer'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (missing.isNotEmpty)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LearningPathPage(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.school_outlined, size: 18),
                        label: const Text('Close gaps'),
                      )
                    else
                      const SizedBox.shrink(),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        await _confirmDelete(context, offer);
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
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
