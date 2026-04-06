import 'package:brainvault/core/constants/app_colors.dart';
import 'package:brainvault/core/constants/app_constants.dart';
import 'package:brainvault/core/constants/app_text_styles.dart';
import 'package:brainvault/domain/entities/entities.dart';
import 'package:brainvault/presentation/blocs/ai_chat/ai_chat_bloc.dart';
import 'package:brainvault/presentation/blocs/document/document_bloc.dart';
import 'package:brainvault/presentation/widgets/common/glass_card.dart';
import 'package:brainvault/presentation/widgets/common/gradient_icon.dart';
import 'package:brainvault/presentation/widgets/common/tag_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AIInsightsPage extends StatefulWidget {
  final UserEntity user;
  const AIInsightsPage({super.key, required this.user});

  @override
  State<AIInsightsPage> createState() => _AIInsightsPageState();
}

class _AIInsightsPageState extends State<AIInsightsPage> {
  bool _loadingInsights = false;
  String? _insights;

  void _generateInsights(List<DocumentEntity> docs) {
    if (docs.isEmpty) return;
    setState(() => _loadingInsights = true);
    // Trigger AI insights generation
    // We reuse AIChatBloc's GenerateSummary with a combined prompt
    context.read<AIChatBloc>().add(GenerateSummaryEvent(
      documentText: docs
          .map((d) => '- ${d.title} (${d.fileType.name})')
          .join('\n'),
      documentTitle: 'All Documents Overview',
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AIChatBloc, AIChatState>(
      listener: (context, state) {
        if (state is SummaryGenerated) {
          setState(() {
            _insights = state.summary;
            _loadingInsights = false;
          });
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: BlocBuilder<DocumentBloc, DocumentState>(
          builder: (context, docState) {
            final docs = docState is DocumentsLoaded
                ? docState.allDocuments
                : <DocumentEntity>[];

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  automaticallyImplyLeading: false,
                  backgroundColor: AppColors.bgSecondary,
                  pinned: true,
                  title:
                  Text('AI Insights', style: AppTextStyles.headlineMedium),
                  actions: [
                    if (docs.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: _loadingInsights
                              ? null
                              : () => _generateInsights(docs),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                _loadingInsights
                                    ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white),
                                )
                                    : const Icon(Icons.auto_awesome_rounded,
                                    color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text('Analyse',
                                    style: AppTextStyles.labelSmall
                                        .copyWith(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // AI Insights card
                      if (_insights != null) ...[
                        _InsightCard(
                          icon: Icons.auto_awesome_rounded,
                          color: AppColors.primary,
                          title: 'AI Analysis',
                          content: _insights!,
                          gradient: AppColors.primaryGradient,
                        ).animate().fadeIn().slideY(begin: 0.15, end: 0),
                        const SizedBox(height: 16),
                      ],

                      // Overview
                      _InsightCard(
                        icon: Icons.bar_chart_rounded,
                        color: AppColors.accent,
                        title: 'Knowledge Overview',
                        content: docs.isEmpty
                            ? 'Upload your first document to start building your knowledge base.'
                            : 'You have ${docs.length} document${docs.length == 1 ? '' : 's'} stored. '
                            '${docs.where((d) => d.isBookmarked).length} bookmarked for quick access.',
                      ).animate().fadeIn(delay: 50.ms),

                      const SizedBox(height: 16),

                      // Document types breakdown
                      _buildTypeBreakdown(docs)
                          .animate()
                          .fadeIn(delay: 100.ms),

                      const SizedBox(height: 16),

                      // Top tags
                      _buildTopTopics(docs).animate().fadeIn(delay: 150.ms),

                      const SizedBox(height: 16),

                      // Recent activity
                      _buildRecentActivity(docs)
                          .animate()
                          .fadeIn(delay: 200.ms),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTypeBreakdown(List<DocumentEntity> docs) {
    final counts = <DocumentType, int>{};
    for (final doc in docs) {
      counts[doc.fileType] = (counts[doc.fileType] ?? 0) + 1;
    }

    final typeLabels = {
      DocumentType.pdf: ('PDF', AppColors.docPdf),
      DocumentType.docx: ('DOCX', AppColors.docDocx),
      DocumentType.image: ('Image', AppColors.docImage),
      DocumentType.note: ('Note', AppColors.docNote),
    };

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const GradientIconBox(
              icon: Icons.pie_chart_outline_rounded,
              gradient: LinearGradient(
                  colors: [AppColors.accentOrange, AppColors.accentPink]),
              boxSize: 36,
              iconSize: 18,
              borderRadius: 10,
            ),
            const SizedBox(width: 12),
            Text('Document Types', style: AppTextStyles.titleMedium),
          ]),
          const SizedBox(height: 16),
          if (docs.isEmpty)
            Text('No documents yet.', style: AppTextStyles.bodySmall)
          else
            ...typeLabels.entries.map((e) {
              final count = counts[e.key] ?? 0;
              if (count == 0) return const SizedBox.shrink();
              final pct = docs.isEmpty ? 0.0 : count / docs.length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(e.value.$1,
                            style: AppTextStyles.labelMedium),
                        const Spacer(),
                        Text('$count',
                            style: AppTextStyles.labelMedium),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: AppColors.bgTertiary,
                        valueColor: AlwaysStoppedAnimation(e.value.$2),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildTopTopics(List<DocumentEntity> docs) {
    final tagCounts = <String, int>{};
    for (final doc in docs) {
      for (final tag in doc.tags) {
        tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
      }
    }
    final sorted = tagCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const GradientIconBox(
              icon: Icons.tag_rounded,
              gradient: AppColors.primaryGradient,
              boxSize: 36,
              iconSize: 18,
              borderRadius: 10,
            ),
            const SizedBox(width: 12),
            Text('Top Topics', style: AppTextStyles.titleMedium),
          ]),
          const SizedBox(height: 16),
          if (sorted.isEmpty)
            Text(
              'Add tags to your documents\nto discover topic patterns.',
              style: AppTextStyles.bodySmall.copyWith(height: 1.6),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sorted
                  .take(10)
                  .map((e) => TagChip(
                label: '${e.key} (${e.value})',
                isSelected: true,
              ))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity(List<DocumentEntity> docs) {
    final recent = docs.take(5).toList();
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const GradientIconBox(
              icon: Icons.history_rounded,
              gradient: LinearGradient(
                  colors: [AppColors.accentGreen, AppColors.accent]),
              boxSize: 36,
              iconSize: 18,
              borderRadius: 10,
            ),
            const SizedBox(width: 12),
            Text('Recently Added', style: AppTextStyles.titleMedium),
          ]),
          const SizedBox(height: 16),
          if (recent.isEmpty)
            Text('No documents uploaded yet.',
                style: AppTextStyles.bodySmall)
          else
            ...recent.map((doc) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                        Icons.insert_drive_file_outlined,
                        color: AppColors.primary,
                        size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(doc.title,
                        style: AppTextStyles.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  Text(doc.fileSizeFormatted,
                      style: AppTextStyles.bodySmall),
                ],
              ),
            )),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String content;
  final Gradient? gradient;

  const _InsightCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.content,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient != null
            ? LinearGradient(
          colors: [
            color.withOpacity(0.13),
            color.withOpacity(0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
            : null,
        color: gradient == null ? AppColors.bgCard : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withOpacity(0.25),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.titleMedium),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: AppTextStyles.bodyMedium.copyWith(height: 1.65),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
