import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/file_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/entities.dart';
import '../../presentation/blocs/ai_chat/ai_chat_bloc.dart';
import '../../presentation/blocs/document/document_bloc.dart';
import '../../presentation/widgets/common/app_button.dart';
import '../../presentation/widgets/common/app_snackbar.dart';
import '../../presentation/widgets/common/app_text_field.dart';
import '../../presentation/widgets/common/glass_card.dart';
import '../../presentation/widgets/common/tag_chip.dart';
import '../../presentation/widgets/document/document_type_icon.dart';
import '../document_detail/document_detail_page.dart';

class UploadPage extends StatefulWidget {
  final UserEntity user;
  const UploadPage({super.key, required this.user});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _imagePicker = ImagePicker();

  // ── Single file ────────────────────────────────────────────────────────────
  File? _selectedFile;
  DocumentType _selectedType = DocumentType.pdf;
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final Set<String> _selectedTagNames = {};

  // ── Images → PDF ───────────────────────────────────────────────────────────
  final List<File> _images = [];
  final _pdfTitleCtrl = TextEditingController();

  // ── Merge PDFs ─────────────────────────────────────────────────────────────
  final Set<String> _selectedPdfIds = {};
  final _mergeTitleCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _pdfTitleCtrl.dispose();
    _mergeTitleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DocumentBloc, DocumentState>(
      listener: (context, state) {
        if (state is DocumentUploadSuccess) {
          Navigator.of(context).pushReplacement(MaterialPageRoute(
            builder: (_) => DocumentDetailPage(
                document: state.document, user: widget.user),
          ));
        } else if (state is DocumentError) {
          AppSnackbar.showError(context, state.message);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: AppColors.bgSecondary,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded,
                color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('Upload Document',
              style: AppTextStyles.headlineSmall),
          bottom: TabBar(
            controller: _tabController,
            labelStyle: AppTextStyles.labelMedium,
            unselectedLabelStyle: AppTextStyles.labelMedium,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textTertiary,
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.label,
            tabs: const [
              Tab(text: 'File Upload'),
              Tab(text: 'Images → PDF'),
              Tab(text: 'Merge PDFs'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildFileTab(),
            _buildImagesToPdfTab(),
            _buildMergePdfsTab(),
          ],
        ),
      ),
    );
  }

  // ── File Upload Tab ────────────────────────────────────────────────────────
  Widget _buildFileTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FilePicker(
              selectedFile: _selectedFile,
              onPick: _pickFile,
              onClear: () => setState(() => _selectedFile = null),
            ).animate().fadeIn().slideY(begin: 0.15, end: 0),

            if (_selectedFile != null) ...[
              const SizedBox(height: 20),
              Text('File Type', style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),
              _TypeSelector(
                selected: _selectedType,
                onSelect: (t) => setState(() => _selectedType = t),
              ),
            ],

            const SizedBox(height: 20),

            AppTextField(
              controller: _titleCtrl,
              label: 'Document Title',
              hint: 'e.g. Project Report Q4',
              prefixIcon: Icons.title_rounded,
              validator: AppValidators.documentTitle,
            ).animate().fadeIn(delay: 80.ms),

            const SizedBox(height: 16),

            AppTextField(
              controller: _descCtrl,
              label: 'Description (optional)',
              hint: 'Brief description...',
              prefixIcon: Icons.notes_rounded,
              maxLines: 3,
            ).animate().fadeIn(delay: 120.ms),

            const SizedBox(height: 20),

            _TagsSection(
              userId: widget.user.uid,
              selectedTagNames: _selectedTagNames,
              onToggle: (name) => setState(() {
                if (_selectedTagNames.contains(name)) {
                  _selectedTagNames.remove(name);
                } else {
                  _selectedTagNames.add(name);
                }
              }),
            ).animate().fadeIn(delay: 160.ms),

            const SizedBox(height: 32),

            BlocBuilder<DocumentBloc, DocumentState>(
              builder: (context, state) {
                final loading = state is DocumentUploading ||
                    (state is DocumentsLoaded && state.isUploading);
                return AppButton(
                  label: 'Upload Document',
                  isLoading: loading,
                  onPressed: _selectedFile != null ? _handleUpload : null,
                  gradient: AppColors.primaryGradient,
                );
              },
            ).animate().fadeIn(delay: 200.ms),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── Images → PDF Tab ───────────────────────────────────────────────────────
  Widget _buildImagesToPdfTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info banner
          GlassCard(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.info_outline_rounded,
                      color: AppColors.accent, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Select images from your gallery. They\'ll be combined into a single PDF.',
                    style: AppTextStyles.bodySmall.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(),

          const SizedBox(height: 20),

          // Image grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _images.length + 1,
            itemBuilder: (_, i) {
              // Last item = Add button
              if (i == _images.length) {
                return GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.bgTertiary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.primary.withOpacity(0.4),
                          width: 1.5,
                          style: BorderStyle.solid),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_photo_alternate_outlined,
                            color: AppColors.primary, size: 28),
                        const SizedBox(height: 4),
                        Text('Add',
                            style: AppTextStyles.labelSmall
                                .copyWith(color: AppColors.primary)),
                      ],
                    ),
                  ),
                );
              }

              // Image thumbnails
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_images[i], fit: BoxFit.cover),
                  ),
                  // Remove button
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => setState(() => _images.removeAt(i)),
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                  // Order badge
                  Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              );
            },
          ).animate().fadeIn(delay: 80.ms),

          const SizedBox(height: 20),

          // ✅ Button to add more images from gallery
          if (_images.isNotEmpty)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 12),
              ),
              onPressed: _pickImages,
              icon: const Icon(Icons.add_photo_alternate_outlined,
                  size: 18),
              label: Text('Add More Images',
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.primary)),
            ),

          const SizedBox(height: 20),

          AppTextField(
            controller: _pdfTitleCtrl,
            label: 'PDF Title',
            hint: 'e.g. Scanned Documents',
            prefixIcon: Icons.title_rounded,
          ),

          const SizedBox(height: 24),

          BlocBuilder<DocumentBloc, DocumentState>(
            builder: (context, state) {
              return AppButton(
                label: _images.isEmpty
                    ? 'Select Images First'
                    : 'Convert ${_images.length} Image${_images.length == 1 ? '' : 's'} to PDF',
                isLoading: state is DocumentUploading,
                onPressed:
                _images.isNotEmpty ? _handleImagesToPdf : null,
                gradient: AppColors.primaryGradient,
              );
            },
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ── Merge PDFs Tab ─────────────────────────────────────────────────────────
  Widget _buildMergePdfsTab() {
    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        final pdfs = state is DocumentsLoaded
            ? state.allDocuments
            .where((d) => d.fileType == DocumentType.pdf)
            .toList()
            : <DocumentEntity>[];

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner
              GlassCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.merge_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Select 2 or more PDFs from your library to merge them into one.',
                        style: AppTextStyles.bodySmall.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(),

              const SizedBox(height: 16),

              // ✅ Also allow picking PDF from device storage directly
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(
                      color: AppColors.border, width: 0.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                ),
                onPressed: _pickPdfFromDevice,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text('Pick PDF from Device',
                    style: AppTextStyles.labelMedium
                        .copyWith(color: AppColors.textPrimary)),
              ).animate().fadeIn(delay: 60.ms),

              const SizedBox(height: 16),

              if (pdfs.isEmpty)
                GlassCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'No PDFs in your library yet.\nUpload PDFs first or pick from device above.',
                        style: AppTextStyles.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else ...[
                Text('Your Library PDFs',
                    style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: pdfs.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final doc = pdfs[i];
                    final selected = _selectedPdfIds.contains(doc.id);
                    return GestureDetector(
                      onTap: () => setState(() {
                        if (selected) {
                          _selectedPdfIds.remove(doc.id);
                        } else {
                          _selectedPdfIds.add(doc.id);
                        }
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withOpacity(0.1)
                              : AppColors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: selected
                                  ? const Icon(Icons.check_rounded,
                                  size: 14,
                                  color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            DocumentTypeIcon(
                                type: DocumentType.pdf,
                                size: 36,
                                iconSize: 18,
                                borderRadius: 8),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(doc.title,
                                      style: AppTextStyles.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Text(doc.fileSizeFormatted,
                                      style: AppTextStyles.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(
                        delay: Duration(milliseconds: i * 50));
                  },
                ),
              ],

              const SizedBox(height: 20),

              AppTextField(
                controller: _mergeTitleCtrl,
                label: 'Merged PDF Title',
                hint: 'e.g. Combined Report',
                prefixIcon: Icons.title_rounded,
              ),

              const SizedBox(height: 24),

              BlocBuilder<DocumentBloc, DocumentState>(
                builder: (context, state) {
                  final canMerge = _selectedPdfIds.length >= 2;
                  return AppButton(
                    label: canMerge
                        ? 'Merge ${_selectedPdfIds.length} PDFs'
                        : 'Select at Least 2 PDFs',
                    isLoading: state is DocumentUploading,
                    onPressed: canMerge ? _handleMergePdfs : null,
                    gradient: AppColors.primaryGradient,
                  );
                },
              ),

              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  // ── File Actions ───────────────────────────────────────────────────────────

  /// Pick any document (PDF, DOCX, TXT) from device storage
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        // ✅ Use ANY type first so OS shows all files, then filter
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        allowMultiple: false,
      );
      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path!;
        setState(() {
          _selectedFile = File(path);
          _selectedType = FileUtils.detectType(path);
          if (_titleCtrl.text.isEmpty) {
            _titleCtrl.text = FileUtils.getFileName(path);
          }
        });
      }
    } catch (e) {
      AppSnackbar.showError(context, 'Could not open file picker: $e');
    }
  }

  /// ✅ FIX: Use ImagePicker for gallery — returns proper selected images
  Future<void> _pickImages() async {
    try {
      final List<XFile> picked = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked.isNotEmpty) {
        setState(() {
          _images.addAll(picked.map((x) => File(x.path)));
        });
      }
    } catch (e) {
      AppSnackbar.showError(context, 'Could not open gallery: $e');
    }
  }

  /// ✅ FIX: Use FilePicker with explicit PDF MIME type for Android
  Future<void> _pickPdfFromDevice() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: true,
      );
      if (result != null && result.files.isNotEmpty) {
        // Add these as new entries in merge list
        AppSnackbar.showInfo(
          context,
          '${result.files.length} PDF(s) ready. Upload them first via File Upload tab.',
        );
      }
    } catch (e) {
      AppSnackbar.showError(context, 'Could not open file picker: $e');
    }
  }

  void _handleUpload() {
    if (!_formKey.currentState!.validate()) return;
    context.read<DocumentBloc>().add(UploadDocumentEvent(
      userId: widget.user.uid,
      file: _selectedFile!,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.isNotEmpty
          ? _descCtrl.text.trim()
          : null,
      tags: _selectedTagNames.toList(),
      fileType: _selectedType,
    ));
  }

  void _handleImagesToPdf() {
    if (_pdfTitleCtrl.text.isEmpty) {
      AppSnackbar.showError(context, 'Please enter a title for the PDF');
      return;
    }
    context.read<DocumentBloc>().add(UploadImagesAsPdfEvent(
      userId: widget.user.uid,
      images: List.from(_images),
      title: _pdfTitleCtrl.text.trim(),
      tags: [],
    ));
  }

  void _handleMergePdfs() {
    if (_mergeTitleCtrl.text.isEmpty) {
      AppSnackbar.showError(context, 'Please enter a title');
      return;
    }
    final state = context.read<DocumentBloc>().state;
    if (state is! DocumentsLoaded) return;
    final selected = state.allDocuments
        .where((d) => _selectedPdfIds.contains(d.id))
        .toList();
    context.read<DocumentBloc>().add(MergePdfsEvent(
      userId: widget.user.uid,
      documents: selected,
      title: _mergeTitleCtrl.text.trim(),
    ));
  }
}

// ── File Picker Widget ─────────────────────────────────────────────────────────
class _FilePicker extends StatelessWidget {
  final File? selectedFile;
  final VoidCallback onPick;
  final VoidCallback onClear;
  const _FilePicker(
      {required this.selectedFile,
        required this.onPick,
        required this.onClear});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: selectedFile == null ? onPick : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        height: 150,
        decoration: BoxDecoration(
          color: selectedFile != null
              ? AppColors.primary.withOpacity(0.07)
              : AppColors.bgTertiary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selectedFile != null
                ? AppColors.primary
                : AppColors.border,
            width: selectedFile != null ? 1.5 : 0.5,
          ),
        ),
        child: selectedFile == null
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: AppColors.primaryShadow,
              ),
              child: const Icon(Icons.cloud_upload_outlined,
                  color: Colors.white, size: 26),
            ),
            const SizedBox(height: 14),
            Text('Tap to select a file',
                style: AppTextStyles.titleMedium),
            const SizedBox(height: 4),
            Text('PDF, DOCX, TXT supported',
                style: AppTextStyles.bodySmall),
          ],
        )
            : Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              DocumentTypeIcon(
                  type: FileUtils.detectType(selectedFile!.path),
                  size: 52),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      FileUtils.getFileName(selectedFile!.path),
                      style: AppTextStyles.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    FutureBuilder<int>(
                      future: selectedFile!.length(),
                      builder: (_, snap) => Text(
                        snap.hasData
                            ? FileUtils.formatBytes(snap.data!)
                            : '...',
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textTertiary, size: 20),
                onPressed: onClear,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── File Type Selector ─────────────────────────────────────────────────────────
class _TypeSelector extends StatelessWidget {
  final DocumentType selected;
  final ValueChanged<DocumentType> onSelect;
  const _TypeSelector({required this.selected, required this.onSelect});

  static const _types = [
    (DocumentType.pdf, 'PDF'),
    (DocumentType.docx, 'DOCX'),
    (DocumentType.image, 'Image'),
    (DocumentType.note, 'Note'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _types.map((t) {
        final isSelected = selected == t.$1;
        final cfg = DocTypeConfig.of(t.$1);
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(t.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? cfg.color.withOpacity(0.15)
                    : AppColors.bgTertiary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? cfg.color : AppColors.border,
                  width: isSelected ? 1.5 : 0.5,
                ),
              ),
              child: Column(
                children: [
                  Icon(cfg.icon,
                      color: isSelected
                          ? cfg.color
                          : AppColors.textTertiary,
                      size: 18),
                  const SizedBox(height: 4),
                  Text(t.$2,
                      style: AppTextStyles.labelSmall.copyWith(
                          color: isSelected
                              ? cfg.color
                              : AppColors.textTertiary)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Tags Section ───────────────────────────────────────────────────────────────
class _TagsSection extends StatelessWidget {
  final String userId;
  final Set<String> selectedTagNames;
  final ValueChanged<String> onToggle;

  const _TagsSection({
    required this.userId,
    required this.selectedTagNames,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TagBloc, TagState>(
      builder: (context, state) {
        final tags = state is TagsLoaded ? state.tags : <TagEntity>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Tags', style: AppTextStyles.titleMedium),
                const Spacer(),
                GestureDetector(
                  onTap: () => _showNewTagDialog(context, userId),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded,
                            color: AppColors.primary, size: 14),
                        const SizedBox(width: 4),
                        Text('New Tag',
                            style: AppTextStyles.labelSmall
                                .copyWith(color: AppColors.primary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (tags.isEmpty)
              Text('No tags yet. Create one!',
                  style: AppTextStyles.bodySmall)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: tags.map((tag) {
                  final color = Color(int.parse(
                      tag.colorHex.replaceFirst('#', '0xFF')));
                  return TagChip(
                    label: tag.name,
                    isSelected: selectedTagNames.contains(tag.name),
                    color: color,
                    onTap: () => onToggle(tag.name),
                  );
                }).toList(),
              ),
          ],
        );
      },
    );
  }

  void _showNewTagDialog(BuildContext context, String userId) {
    final nameCtrl = TextEditingController();
    final colors = [
      '#6C63FF', '#00D4FF', '#00F5A0',
      '#FF6B35', '#FF3CAC', '#FFB830',
      '#2E86FF', '#00C896',
    ];
    String pickedColor = colors[0];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppColors.bgElevated,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          title: Text('Create Tag',
              style: AppTextStyles.headlineSmall),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Tag Name',
                hint: 'e.g. Work, Study, Finance',
                prefixIcon: Icons.label_outline_rounded,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: colors.map((c) {
                  final color =
                  Color(int.parse(c.replaceFirst('#', '0xFF')));
                  final isSel = pickedColor == c;
                  return GestureDetector(
                    onTap: () => setS(() => pickedColor = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSel
                            ? Border.all(
                            color: Colors.white, width: 2.5)
                            : null,
                        boxShadow: isSel
                            ? [
                          BoxShadow(
                              color: color.withOpacity(0.5),
                              blurRadius: 8)
                        ]
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary),
              onPressed: () {
                if (nameCtrl.text.isNotEmpty) {
                  context.read<TagBloc>().add(CreateTagEvent(
                    userId: userId,
                    name: nameCtrl.text.trim(),
                    colorHex: pickedColor,
                  ));
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}