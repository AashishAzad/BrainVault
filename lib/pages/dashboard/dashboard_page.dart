import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/entities.dart';
import '../../presentation/blocs/ai_chat/ai_chat_bloc.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../presentation/blocs/document/document_bloc.dart';
import '../../presentation/blocs/sync/sync_bloc.dart';
import '../../presentation/widgets/common/custom_bottom_nav.dart';
import '../../presentation/widgets/common/empty_state.dart';
import '../../presentation/widgets/common/glass_card.dart';
import '../../presentation/widgets/common/gradient_icon.dart';
import '../../presentation/widgets/common/section_header.dart';
import '../../presentation/widgets/common/sync_status_bar.dart';
import '../../presentation/widgets/document/document_card.dart';
import '../library/library_page.dart';
import '../ai_insights/ai_insights_page.dart';
import '../profile/profile_page.dart';
import '../upload/upload_page.dart';
import '../document_detail/document_detail_page.dart';

class DashboardPage extends StatefulWidget {
  final UserEntity user;
  const DashboardPage({super.key, required this.user});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  bool _syncTriggered = false;

  @override
  void initState() {
    super.initState();
    context.read<DocumentBloc>().add(WatchDocumentsStarted(widget.user.uid));
    context.read<TagBloc>().add(WatchTagsStarted(widget.user.uid));

    // Trigger sync if config is already loaded
    _tryTriggerSync();
  }

  void _tryTriggerSync() {
    if (_syncTriggered) return;
    final configState = context.read<ConfigBloc>().state;
    if (configState is ConfigLoaded) {
      _syncTriggered = true;
      context.read<SyncBloc>().add(StartSyncEvent(widget.user.uid));
    }
    // If not loaded yet, BlocListener below handles it
  }

  void _onNavTap(int index) => setState(() => _selectedIndex = index);

  void _openUpload() {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => UploadPage(user: widget.user),
      transitionDuration: const Duration(milliseconds: 400),
      transitionsBuilder: (_, animation, __, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
            parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(user: widget.user),
      LibraryPage(user: widget.user),
      AIInsightsPage(user: widget.user),
      ProfilePage(user: widget.user),
    ];

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is Unauthenticated) {
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/auth', (_) => false);
            }
          },
        ),
        // ✅ Trigger sync as soon as config finishes loading
        BlocListener<ConfigBloc, ConfigState>(
          listener: (context, state) {
            if (state is ConfigLoaded && !_syncTriggered) {
              _syncTriggered = true;
              context
                  .read<SyncBloc>()
                  .add(StartSyncEvent(widget.user.uid));
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        extendBody: true,
        body: Column(
          children: [
            // ✅ Sync status bar — sits above content, non-blocking
            const SyncStatusBar(),
            Expanded(
              child: IndexedStack(
                  index: _selectedIndex, children: pages),
            ),
          ],
        ),
        floatingActionButton:
        (_selectedIndex == 0 || _selectedIndex == 1)
            ? BrainVaultFAB(onTap: _openUpload)
            : null,
        floatingActionButtonLocation:
        FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: BrainVaultBottomNav(
          currentIndex: _selectedIndex,
          onTap: _onNavTap,
        ),
      ),
    );
  }
}

// ── Home Tab ───────────────────────────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final UserEntity user;
  const _HomeTab({required this.user});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.bgElevated,
      // ✅ Pull to force re-sync
      onRefresh: () async {
        context.read<SyncBloc>().add(ForceResyncEvent(user.uid));
        // Wait for sync to start
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          SliverToBoxAdapter(child: _buildSearchBar(context)),
          SliverToBoxAdapter(child: _buildStatsRow(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 28),
              child: SectionHeader(
                title: 'Recent Documents',
                actionLabel: 'See All',
                onActionTap: () {},
                leadingIcon: const GradientIcon(
                  icon: Icons.history_rounded,
                  gradient: AppColors.primaryGradient,
                  size: 20,
                ),
              ),
            ),
          ),
          _buildDocumentList(context),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 24,
        right: 24,
        bottom: 4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting, style: AppTextStyles.bodyMedium)
                    .animate()
                    .fadeIn(duration: 400.ms),
                const SizedBox(height: 2),
                Text(
                  user.name.split(' ').first,
                  style: AppTextStyles.headlineLarge,
                ).animate().fadeIn(delay: 80.ms).slideX(begin: -0.15),
              ],
            ),
          ),
          // Avatar
          GestureDetector(
            onTap: () {},
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2),
                boxShadow: AppColors.primaryShadow,
              ),
              child: user.photoUrl != null
                  ? ClipOval(
                child: Image.network(user.photoUrl!,
                    fit: BoxFit.cover),
              )
                  : Center(
                child: Text(
                  user.name.isNotEmpty
                      ? user.name[0].toUpperCase()
                      : 'U',
                  style: AppTextStyles.titleLarge
                      .copyWith(color: Colors.white),
                ),
              ),
            ),
          ).animate().fadeIn(delay: 150.ms).scale(),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: GestureDetector(
        onTap: () {},
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.bgTertiary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded,
                  color: AppColors.textTertiary, size: 20),
              const SizedBox(width: 12),
              Text(
                'Search documents, tags...',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildStatsRow(BuildContext context) {
    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        final docs = state is DocumentsLoaded
            ? state.allDocuments
            : <DocumentEntity>[];
        final pdfs =
            docs.where((d) => d.fileType == DocumentType.pdf).length;
        final bookmarks = docs.where((d) => d.isBookmarked).length;

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: Row(
            children: [
              _StatCard(
                value: '${docs.length}',
                label: 'Total',
                icon: Icons.folder_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              _StatCard(
                value: '$pdfs',
                label: 'PDFs',
                icon: Icons.picture_as_pdf_rounded,
                color: AppColors.docPdf,
              ),
              const SizedBox(width: 10),
              _StatCard(
                value: '$bookmarks',
                label: 'Saved',
                icon: Icons.bookmark_rounded,
                color: AppColors.accentOrange,
              ),
            ],
          ),
        ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0);
      },
    );
  }

  Widget _buildDocumentList(BuildContext context) {
    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        if (state is DocumentLoading) {
          return SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (_, i) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _ShimmerCard(),
                ),
                childCount: 4,
              ),
            ),
          );
        }

        if (state is DocumentsLoaded && state.allDocuments.isEmpty) {
          return SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.upload_file_rounded,
              title: 'No documents yet',
              subtitle:
              'Tap the + button to upload\nyour first document',
              iconColor: AppColors.primary,
            ),
          );
        }

        if (state is DocumentsLoaded) {
          final docs = state.allDocuments.take(8).toList();
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DocumentCard(
                    document: docs[i],
                    onTap: () =>
                        Navigator.of(ctx).push(MaterialPageRoute(
                          builder: (_) => DocumentDetailPage(
                              document: docs[i], user: user),
                        )),
                  ).animate().fadeIn(
                      delay: Duration(milliseconds: i * 60)),
                ),
                childCount: docs.length,
              ),
            ),
          );
        }
        return const SliverToBoxAdapter(child: SizedBox.shrink());
      },
    );
  }
}

// ── Stat Card ──────────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(value, style: AppTextStyles.headlineMedium),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.labelSmall),
          ],
        ),
      ),
    );
  }
}

// ── Shimmer placeholder ────────────────────────────────────────────────────────
class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 88,
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
      duration: 1200.ms,
      color: AppColors.bgElevated.withOpacity(0.6),
    );
  }
}