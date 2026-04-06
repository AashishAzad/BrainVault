import 'package:brainvault/core/constants/app_colors.dart';
import 'package:brainvault/core/constants/app_constants.dart';
import 'package:brainvault/core/constants/app_text_styles.dart';
import 'package:brainvault/domain/entities/entities.dart';
import 'package:brainvault/presentation/blocs/document/document_bloc.dart';
import 'package:brainvault/presentation/blocs/tag/tag_bloc.dart';
import 'package:brainvault/presentation/widgets/common/empty_state.dart';
import 'package:brainvault/presentation/widgets/common/tag_chip.dart';
import 'package:brainvault/presentation/widgets/document/document_card.dart';
import 'package:brainvault/presentation/widgets/document/document_grid_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../presentation/widgets/common/app_snackbar.dart';
import '../document_detail/document_detail_page.dart';

class LibraryPage extends StatefulWidget {
  final UserEntity user;
  const LibraryPage({super.key, required this.user});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _searchCtrl = TextEditingController();
  bool _searchActive = false;
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DocumentBloc, DocumentState>(
      listener: (context, state) {
        if (state is DocumentDeleteSuccess) {
          AppSnackbar.showSuccess(context, 'Document deleted');
        } else if (state is DocumentError) {
          AppSnackbar.showError(context, state.message);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            _buildSliverAppBar(context),
            SliverToBoxAdapter(child: _buildFilterRow()),
          ],
          body: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      floating: true,
      backgroundColor: AppColors.bgSecondary,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: _searchActive
          ? TextField(
        controller: _searchCtrl,
        focusNode: _searchFocus,
        autofocus: true,
        style: AppTextStyles.bodyLarge
            .copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search documents...',
          hintStyle: AppTextStyles.bodyMedium
              .copyWith(color: AppColors.textTertiary),
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (q) {
          if (q.isEmpty) {
            context.read<DocumentBloc>().add(const ClearSearchEvent());
          } else {
            context.read<DocumentBloc>().add(
              SearchDocumentsEvent(
                  userId: widget.user.uid, query: q),
            );
          }
        },
      )
          : Text('Library', style: AppTextStyles.headlineMedium),
      actions: [
        // Search toggle
        IconButton(
          icon: Icon(
            _searchActive ? Icons.close_rounded : Icons.search_rounded,
            color: _searchActive
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
          onPressed: () {
            setState(() => _searchActive = !_searchActive);
            if (!_searchActive) {
              _searchCtrl.clear();
              context
                  .read<DocumentBloc>()
                  .add(const ClearSearchEvent());
            }
          },
        ),
        // Grid/List toggle
        BlocBuilder<DocumentBloc, DocumentState>(
          builder: (context, state) {
            final isGrid = state is DocumentsLoaded &&
                state.viewMode == ViewMode.grid;
            return IconButton(
              icon: Icon(
                isGrid
                    ? Icons.view_list_rounded
                    : Icons.grid_view_rounded,
                color: AppColors.textSecondary,
              ),
              onPressed: () =>
                  context.read<DocumentBloc>().add(ChangeViewModeEvent(
                    isGrid ? ViewMode.list : ViewMode.grid,
                  )),
            );
          },
        ),
        // Sort menu
        PopupMenuButton<SortOrder>(
          icon: const Icon(Icons.sort_rounded,
              color: AppColors.textSecondary),
          color: AppColors.bgElevated,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          onSelected: (o) => context
              .read<DocumentBloc>()
              .add(ChangeSortOrderEvent(o)),
          itemBuilder: (_) => [
            _sortItem(SortOrder.recentFirst, Icons.access_time_rounded,
                'Recent First'),
            _sortItem(SortOrder.oldestFirst, Icons.history_rounded,
                'Oldest First'),
            _sortItem(SortOrder.nameAZ, Icons.sort_by_alpha_rounded,
                'Name A–Z'),
            _sortItem(SortOrder.sizeDesc,
                Icons.data_usage_rounded, 'Largest First'),
          ],
        ),
      ],
    );
  }

  PopupMenuItem<SortOrder> _sortItem(
      SortOrder v, IconData icon, String label) {
    return PopupMenuItem(
      value: v,
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Text(label, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return BlocBuilder<TagBloc, TagState>(
      builder: (context, tagState) {
        final tags =
        tagState is TagsLoaded ? tagState.tags : <TagEntity>[];
        if (tags.isEmpty) return const SizedBox(height: 12);

        return BlocBuilder<DocumentBloc, DocumentState>(
          builder: (context, docState) {
            final active = docState is DocumentsLoaded
                ? docState.filterTag
                : null;
            return SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: tags.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return TagChip(
                      label: 'All',
                      showHash: false,
                      isSelected: active == null,
                      onTap: () => context
                          .read<DocumentBloc>()
                          .add(const FilterByTagEvent(null)),
                    );
                  }
                  final tag = tags[i - 1];
                  final color = Color(int.parse(
                      tag.colorHex.replaceFirst('#', '0xFF')));
                  return TagChip(
                    label: tag.name,
                    isSelected: active == tag.name,
                    color: color,
                    onTap: () => context
                        .read<DocumentBloc>()
                        .add(FilterByTagEvent(tag.name)),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBody() {
    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        if (state is DocumentLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (state is DocumentsLoaded) {
          final docs = state.displayedDocuments;
          if (docs.isEmpty) {
            return EmptyState(
              icon: state.searchQuery != null
                  ? Icons.search_off_rounded
                  : Icons.folder_open_rounded,
              title: state.searchQuery != null
                  ? 'No results for "${state.searchQuery}"'
                  : 'No documents here',
              subtitle: state.searchQuery != null
                  ? 'Try a different search term'
                  : 'Upload a document to get started',
              iconColor: AppColors.primary,
            );
          }

          if (state.viewMode == ViewMode.grid) {
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
              physics: const BouncingScrollPhysics(),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemCount: docs.length,
              itemBuilder: (_, i) => DocumentGridCard(
                document: docs[i],
                onTap: () => _openDoc(context, docs[i]),
                onLongPress: () => _showDocumentActions(context, docs[i]),
              ).animate().fadeIn(delay: Duration(milliseconds: i * 40)),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
            physics: const BouncingScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => Dismissible(
              key: ValueKey(docs[i].id),
              direction: DismissDirection.endToStart,
              background: _buildDeleteBackground(),
              confirmDismiss: (_) => _confirmDelete(context, docs[i]),
              onDismissed: (_) => _deleteDocument(context, docs[i]),
              child: DocumentCard(
                document: docs[i],
                onTap: () => _openDoc(context, docs[i]),
                onLongPress: () => _showDocumentActions(context, docs[i]),
              ).animate().fadeIn(delay: Duration(milliseconds: i * 40)),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  void _openDoc(BuildContext context, DocumentEntity doc) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DocumentDetailPage(
          document: doc, user: widget.user),
    ));
  }

  Widget _buildDeleteBackground() {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withOpacity(0.35)),
      ),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: AppColors.error,
      ),
    );
  }

  Future<void> _showDocumentActions(
      BuildContext context,
      DocumentEntity document,
      ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textTertiary.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(document.title, style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.open_in_new_rounded,
                      color: AppColors.textSecondary),
                  title: Text('Open', style: AppTextStyles.bodyMedium),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openDoc(context, document);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                  title: Text(
                    'Delete',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.error),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final confirmed = await _confirmDelete(context, document);
                    if (confirmed == true && context.mounted) {
                      _deleteDocument(context, document);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _confirmDelete(
      BuildContext context,
      DocumentEntity document,
      ) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete Document', style: AppTextStyles.headlineSmall),
        content: Text(
          'Delete "${document.title}"? This cannot be undone.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteDocument(BuildContext context, DocumentEntity document) {
    context.read<DocumentBloc>().add(DeleteDocumentEvent(
      userId: widget.user.uid,
      documentId: document.id,
      cloudinaryPublicId: document.cloudinaryPublicId,
      localPath: document.localPath,
    ));
  }
}
