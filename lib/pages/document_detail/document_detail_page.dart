import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/utils/docx_preview_utils.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../../presentation/blocs/ai_chat/ai_chat_bloc.dart';
import '../../presentation/blocs/document/document_bloc.dart';
import '../../presentation/widgets/common/app_snackbar.dart';
import '../../presentation/widgets/common/gradient_icon.dart';
import '../../presentation/widgets/common/section_header.dart';
import '../../presentation/widgets/common/tag_chip.dart';
import '../../presentation/widgets/document/document_stats_row.dart';
import '../../presentation/widgets/document/document_type_icon.dart';
import '../ai_chat/ai_chat_page.dart';

class DocumentDetailPage extends StatefulWidget {
  final DocumentEntity document;
  final UserEntity user;

  const DocumentDetailPage({
    super.key,
    required this.document,
    required this.user,
  });

  @override
  State<DocumentDetailPage> createState() => _DocumentDetailPageState();
}

class _DocumentDetailPageState extends State<DocumentDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final PdfViewerController _pdfController = PdfViewerController();
  final _searchCtrl = TextEditingController();
  PdfTextSearchResult? _searchResult;
  Future<String>? _docxHtmlFuture;
  WebViewController? _webViewController;

  bool _isBookmarked = false;
  bool _showSearch = false;
  bool _generatingSummary = false;
  bool _isDeleting = false;
  String? _summary;
  int _currentSearchIndex = 0;
  int _totalSearchMatches = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _isBookmarked = widget.document.isBookmarked;
    _summary = widget.document.aiSummary;

    // Pre-load DOCX preview
    if (widget.document.fileType == DocumentType.docx) {
      _docxHtmlFuture = _loadDocxHtml();
    }
  }

  @override
  void dispose() {
    _searchResult?.clear();
    _tabController.dispose();
    _pdfController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Path resolution ────────────────────────────────────────────────────────

  /// The best URL/path to use for viewing
  String get _resolvedPath {
    // If fileUrl is a valid cloud URL → use it
    final url = widget.document.fileUrl;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    // Otherwise fall back to localPath
    if (widget.document.localPath != null &&
        widget.document.localPath!.isNotEmpty) {
      return widget.document.localPath!;
    }
    return url;
  }

  /// ✅ FIX: Only local if fileUrl is NOT a cloud URL
  bool get _isLocalFile {
    final url = widget.document.fileUrl;
    return !(url.startsWith('http://') || url.startsWith('https://'));
  }

  Future<String> _loadDocxHtml() async {
    // Try local path first, then fall back to fileUrl
    final path = widget.document.localPath?.isNotEmpty == true
        ? widget.document.localPath!
        : widget.document.fileUrl;
    return DocxPreviewUtils.extractHtml(path);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AIChatBloc, AIChatState>(
          listener: (context, state) {
            if (state is SummaryGenerated) {
              setState(() {
                _summary = state.summary;
                _generatingSummary = false;
              });
              context.read<DocumentBloc>().add(UpdateDocumentEvent(
                userId: widget.user.uid,
                document:
                widget.document.copyWith(aiSummary: state.summary),
              ));
            }
          },
        ),
        BlocListener<DocumentBloc, DocumentState>(
          listener: (context, state) {
            if (!mounted) return;
            if (state is DocumentDeleteSuccess && _isDeleting) {
              Navigator.of(context).pop();
            } else if (state is DocumentError && _isDeleting) {
              setState(() => _isDeleting = false);
              AppSnackbar.showError(context, state.message);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: Column(
          children: [
            _buildHeader(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildViewerTab(),
                  _buildAITab(),
                  _buildInfoTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── App Header ─────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: AppColors.bgSecondary,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_rounded,
                        color: AppColors.textPrimary, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      widget.document.title,
                      style: AppTextStyles.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Search (PDF only)
                  if (widget.document.fileType == DocumentType.pdf)
                    IconButton(
                      icon: Icon(
                        _showSearch
                            ? Icons.search_off_rounded
                            : Icons.search_rounded,
                        color: _showSearch
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        size: 22,
                      ),
                      onPressed: () =>
                          setState(() => _showSearch = !_showSearch),
                    ),
                  IconButton(
                    icon: Icon(
                      _isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: _isBookmarked
                          ? AppColors.accentOrange
                          : AppColors.textSecondary,
                      size: 22,
                    ),
                    onPressed: _toggleBookmark,
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppColors.textSecondary, size: 22),
                    color: AppColors.bgElevated,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    onSelected: _onMenuAction,
                    itemBuilder: (_) => [
                      _menuItem(
                          'share', Icons.share_outlined, 'Share'),
                      _menuItem('delete',
                          Icons.delete_outline_rounded, 'Delete',
                          color: AppColors.error),
                    ],
                  ),
                ],
              ),
            ),
            DocumentStatsRow(document: widget.document),
            // ✅ FIX: Badge only shows when truly local (no cloud URL)
            if (_isLocalFile)
              Padding(
                padding:
                const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppColors.accentOrange.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.sync_rounded,
                          color: AppColors.accentOrange, size: 12),
                      const SizedBox(width: 5),
                      Text(
                        'Stored locally · Pending cloud sync',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppColors.accentOrange),
                      ),
                    ],
                  ),
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String v, IconData icon, String label,
      {Color? color}) {
    return PopupMenuItem(
      value: v,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? AppColors.textSecondary),
          const SizedBox(width: 12),
          Text(label,
              style:
              AppTextStyles.bodyMedium.copyWith(color: color)),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.bgSecondary,
      child: TabBar(
        controller: _tabController,
        labelStyle: AppTextStyles.labelMedium,
        unselectedLabelStyle: AppTextStyles.labelMedium,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textTertiary,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        indicatorWeight: 2,
        tabs: const [
          Tab(text: 'View'),
          Tab(text: 'AI'),
          Tab(text: 'Info'),
        ],
      ),
    );
  }

  // ── Viewer Tab ─────────────────────────────────────────────────────────────
  Widget _buildViewerTab() {
    return Column(
      children: [
        // PDF search bar
        if (_showSearch && widget.document.fileType == DocumentType.pdf)
          _buildSearchBar(),
        Expanded(child: _buildViewer()),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: AppColors.bgSecondary,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search in document...',
                hintStyle: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textTertiary),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.textTertiary, size: 20),
                suffixText: _totalSearchMatches > 0
                    ? '${_currentSearchIndex + 1}/$_totalSearchMatches'
                    : null,
                suffixStyle: AppTextStyles.bodySmall,
                filled: true,
                fillColor: AppColors.bgTertiary,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (text) {
                if (text.isNotEmpty) {
                  _searchResult = _pdfController.searchText(text);
                  _searchResult?.addListener(() {
                    if (mounted) {
                      setState(() {
                        _totalSearchMatches =
                            _searchResult?.totalInstanceCount ?? 0;
                        _currentSearchIndex =
                            _searchResult?.currentInstanceIndex ?? 0;
                      });
                    }
                  });
                } else {
                  _searchResult?.clear();
                  setState(() {
                    _totalSearchMatches = 0;
                    _currentSearchIndex = 0;
                  });
                }
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up_rounded,
                color: AppColors.textSecondary),
            onPressed: () => _searchResult?.previousInstance(),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.textSecondary),
            onPressed: () => _searchResult?.nextInstance(),
          ),
        ],
      ),
    );
  }

  Widget _buildViewer() {
    switch (widget.document.fileType) {
      case DocumentType.pdf:
        return _buildPdfViewer();
      case DocumentType.docx:
        return _buildDocxViewer();
      case DocumentType.image:
        return _buildImageViewer();
      default:
        return _buildUnsupportedViewer();
    }
  }

  // ✅ FIX: .file() for local, .network() for cloud
  Widget _buildPdfViewer() {
    final path = _resolvedPath;
    final isLocal = !(path.startsWith('http://') || path.startsWith('https://'));

    if (isLocal) {
      final file = File(path);
      if (!file.existsSync()) return _buildFileNotFound();
      return SfPdfViewer.file(
        file,
        controller: _pdfController,
        enableTextSelection: true,
        canShowScrollHead: true,
        pageSpacing: 2,
      );
    }

    return SfPdfViewer.network(
      path,
      controller: _pdfController,
      enableTextSelection: true,
      canShowScrollHead: true,
      pageSpacing: 2,
    );
  }

  // ✅ DOCX viewer using flutter_html (pure Flutter, no platform views)
  Widget _buildDocxViewer() {
    return FutureBuilder<String>(
      future: _docxHtmlFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text(
                  'Loading document...',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        if (snap.hasError || !snap.hasData || snap.data!.isEmpty) {
          return _buildUnsupportedViewer();
        }

        // flutter_html renders HTML as native Flutter widgets
        // No WebView lifecycle issues, works perfectly inside TabBarView
        return Container(
          color: Colors.white,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Html(
              data: snap.data!,
              style: {
                'body': Style(
                  fontFamily: 'serif',
                  fontSize: FontSize(15),
                  lineHeight: const LineHeight(1.75),
                  color: const Color(0xFF1A1A2E),
                  margin: Margins.zero,
                  padding: HtmlPaddings.zero,
                ),
                'h1': Style(
                  fontSize: FontSize(24),
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0D0D2B),
                  margin: Margins.only(top: 16, bottom: 8),
                ),
                'h2': Style(
                  fontSize: FontSize(20),
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0D0D2B),
                  margin: Margins.only(top: 12, bottom: 6),
                ),
                'h3': Style(
                  fontSize: FontSize(17),
                  fontWeight: FontWeight.w600,
                  margin: Margins.only(top: 10, bottom: 4),
                ),
                'p': Style(margin: Margins.only(bottom: 10)),
                'li': Style(margin: Margins.only(bottom: 4)),
                'strong': Style(fontWeight: FontWeight.bold),
                'em': Style(fontStyle: FontStyle.italic),
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageViewer() {
    final path = _resolvedPath;
    final isLocal =
    !(path.startsWith('http://') || path.startsWith('https://'));
    return InteractiveViewer(
      child: Center(
        child: isLocal
            ? Image.file(File(path), fit: BoxFit.contain)
            : Image.network(path, fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return Center(
                child: CircularProgressIndicator(
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                      progress.expectedTotalBytes!
                      : null,
                  color: AppColors.primary,
                ),
              );
            }),
      ),
    );
  }

  Widget _buildUnsupportedViewer() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DocumentTypeIcon(type: widget.document.fileType, size: 72),
          const SizedBox(height: 20),
          Text('Preview not available',
              style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text('Open in external app to view',
              style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildFileNotFound() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image_outlined,
                color: AppColors.textTertiary, size: 64),
            const SizedBox(height: 16),
            Text('File not found on device',
                style: AppTextStyles.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'This file was stored locally but cannot be found.\nIt may have been moved or deleted.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── AI Tab ─────────────────────────────────────────────────────────────────
  Widget _buildAITab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        _AIActionCard(
          icon: Icons.chat_bubble_outline_rounded,
          color: AppColors.primary,
          title: 'Chat with AI',
          subtitle: 'Ask questions about this document',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AIChatPage(
                document: widget.document, user: widget.user),
          )),
        ).animate().fadeIn(),

        const SizedBox(height: 12),

        _AIActionCard(
          icon: Icons.auto_awesome_outlined,
          color: AppColors.accentGreen,
          title: 'AI Summary',
          subtitle: _summary != null
              ? 'Summary ready — scroll down to read'
              : 'Generate a smart summary of this document',
          onTap: _summary == null && !_generatingSummary
              ? _generateSummary
              : null,
          trailingWidget: _generatingSummary
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary),
          )
              : _summary == null
              ? Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Generate',
                  style: AppTextStyles.labelMedium
                      .copyWith(color: Colors.white)))
              : const Icon(Icons.check_circle_rounded,
              color: AppColors.accentGreen, size: 20),
        ).animate().fadeIn(delay: 80.ms),

        if (_summary != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const GradientIconBox(
                    icon: Icons.auto_awesome_rounded,
                    gradient: AppColors.primaryGradient,
                    boxSize: 32,
                    iconSize: 16,
                    borderRadius: 8,
                  ),
                  const SizedBox(width: 10),
                  Text('AI Summary', style: AppTextStyles.titleMedium),
                ]),
                const SizedBox(height: 14),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: 14),
                Text(_summary!,
                    style: AppTextStyles.bodyMedium.copyWith(height: 1.7)),
              ],
            ),
          ).animate().fadeIn().slideY(begin: 0.15, end: 0),
        ],
      ],
    );
  }

  // ── Info Tab ───────────────────────────────────────────────────────────────
  Widget _buildInfoTab() {
    final doc = widget.document;
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        _InfoSection(title: 'Document Details', rows: [
          _InfoRow('Title', doc.title),
          if (doc.description?.isNotEmpty == true)
            _InfoRow('Description', doc.description!),
          _InfoRow('Type', doc.fileExtension),
          _InfoRow('Size', doc.fileSizeFormatted),
          if (doc.pageCount > 0) _InfoRow('Pages', '${doc.pageCount}'),
          _InfoRow('Storage',
              _isLocalFile ? 'Local device (pending sync)' : 'Cloud (Cloudinary)'),
        ]),
        const SizedBox(height: 16),
        _InfoSection(title: 'Dates', rows: [
          _InfoRow('Uploaded', AppDateUtils.formatDateLong(doc.uploadedAt)),
          _InfoRow('Last Accessed',
              AppDateUtils.formatDateLong(doc.lastAccessedAt)),
        ]),
        if (doc.tags.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeader(title: 'Tags'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: doc.tags
                .map((t) => TagChip(label: t, isSelected: true))
                .toList(),
          ),
        ],
        const SizedBox(height: 80),
      ],
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────
  void _toggleBookmark() {
    setState(() => _isBookmarked = !_isBookmarked);
    context.read<DocumentBloc>().add(ToggleBookmarkEvent(
      userId: widget.user.uid,
      documentId: widget.document.id,
      isBookmarked: _isBookmarked,
    ));
  }

  void _generateSummary() {
    // ✅ Check config is loaded before generating
    final configState = context.read<ConfigBloc>().state;
    if (configState is! ConfigLoaded) {
      AppSnackbar.showError(
          context, 'AI is still loading. Please wait a moment.');
      return;
    }
    setState(() => _generatingSummary = true);
    final docContext = widget.document.description?.isNotEmpty == true
        ? widget.document.description!
        : 'Document: ${widget.document.title}';
    context.read<AIChatBloc>().add(GenerateSummaryEvent(
      documentText: docContext,
      documentTitle: widget.document.title,
    ));
  }

  void _onMenuAction(String action) {
    if (action == 'delete') _confirmDelete();
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete Document',
            style: AppTextStyles.headlineSmall),
        content: Text(
          'Delete "${widget.document.title}"? This cannot be undone.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _isDeleting = true);
              context.read<DocumentBloc>().add(DeleteDocumentEvent(
                userId: widget.user.uid,
                documentId: widget.document.id,
                cloudinaryPublicId:
                widget.document.cloudinaryPublicId,
                localPath: widget.document.localPath,
              ));
            },
            child: Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ─────────────────────────────────────────────────────────────
class _AIActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailingWidget;

  const _AIActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailingWidget,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.titleMedium),
                  const SizedBox(height: 3),
                  Text(subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            if (trailingWidget != null)
              trailingWidget!
            else if (onTap != null)
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<_InfoRow> rows;
  const _InfoSection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style:
            AppTextStyles.labelMedium.copyWith(letterSpacing: 0.8)),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Column(
            children: List.generate(rows.length * 2 - 1, (i) {
              if (i.isOdd) {
                return const Divider(
                    color: AppColors.divider, height: 1, indent: 16);
              }
              return rows[i ~/ 2];
            }),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: AppTextStyles.labelMedium
                    .copyWith(color: AppColors.textTertiary)),
          ),
          Expanded(
            child: Text(value,
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }
}