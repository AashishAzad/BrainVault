import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../domain/entities/entities.dart';
import '../../presentation/blocs/ai_chat/ai_chat_bloc.dart';
import '../../presentation/widgets/ai/ai_typing_indicator.dart';
import '../../presentation/widgets/ai/message_bubble.dart';
import '../../presentation/widgets/ai/suggested_question_card.dart';

class AIChatPage extends StatefulWidget {
  final DocumentEntity document;
  final UserEntity user;

  const AIChatPage({
    super.key,
    required this.document,
    required this.user,
  });

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initChatIfReady();
  }

  // ✅ FIX: Only init chat if config is already loaded
  void _initChatIfReady() {
    final configState = context.read<ConfigBloc>().state;
    if (configState is ConfigLoaded) {
      _startChat();
    }
    // If not loaded yet, BlocListener below will trigger it when ready
  }

  void _startChat() {
    context.read<AIChatBloc>().add(InitChatEvent(
      userId: widget.user.uid,
      documentId: widget.document.id,
      documentTitle: widget.document.title,
      documentText:
      widget.document.description ?? widget.document.title,
    ));
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    _messageCtrl.clear();
    context
        .read<AIChatBloc>()
        .add(SendMessageEvent(userId: widget.user.uid, message: text));
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      appBar: _buildAppBar(),
      // ✅ FIX: Listen to ConfigBloc — start chat when config loads
      body: BlocListener<ConfigBloc, ConfigState>(
        listener: (context, configState) {
          if (configState is ConfigLoaded) {
            final chatState = context.read<AIChatBloc>().state;
            if (chatState is AIChatInitial || chatState is AIChatError) {
              _startChat();
            }
          }
        },
        child: BlocConsumer<AIChatBloc, AIChatState>(
          listener: (context, state) {
            if (state is AIChatReady) _scrollToBottom();
          },
          builder: (context, state) {
            // ✅ FIX: Show config loading state
            return BlocBuilder<ConfigBloc, ConfigState>(
              builder: (context, configState) {
                if (configState is ConfigLoading ||
                    configState is ConfigInitial) {
                  return _buildConfigLoading();
                }

                if (configState is ConfigError) {
                  return _buildConfigError(configState.message);
                }

                // Config loaded — show chat
                if (state is AIChatLoading) {
                  return _buildChatLoading();
                }
                if (state is AIChatReady) {
                  return Column(
                    children: [
                      Expanded(
                        child: state.messages.isEmpty
                            ? _buildEmptyChat(state)
                            : _buildMessageList(state),
                      ),
                      if (state.isAITyping) const AITypingIndicator(),
                      _buildInputBar(state),
                    ],
                  );
                }
                if (state is AIChatError) {
                  return _buildChatError(state.message);
                }
                return _buildChatLoading();
              },
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.bgSecondary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded,
            color: AppColors.textPrimary, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI Chat', style: AppTextStyles.titleLarge),
          Text(
            widget.document.title,
            style: AppTextStyles.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: [
        BlocBuilder<AIChatBloc, AIChatState>(
          builder: (context, state) {
            if (state is! AIChatReady || state.messages.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppColors.textSecondary),
              onPressed: () => context.read<AIChatBloc>().add(
                ClearChatEvent(
                    userId: widget.user.uid, chatId: state.chatId),
              ),
            );
          },
        ),
      ],
    );
  }

  // ✅ Config not loaded yet
  Widget _buildConfigLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 20),
          Text('Setting up AI...', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Loading configuration from server',
            style: AppTextStyles.bodyMedium,
          ),
        ],
      ),
    );
  }

  // ✅ Config error — likely Firestore app_config not set up
  Widget _buildConfigError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  color: AppColors.error, size: 32),
            ),
            const SizedBox(height: 20),
            Text('AI Configuration Error',
                style: AppTextStyles.headlineSmall,
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(
              'Could not load AI settings from Firestore.\n\nMake sure you have created:\n• app_config/gemini → api_key\n• app_config/cloudinary → cloud_name, upload_preset',
              style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: () =>
                  context.read<ConfigBloc>().add(const LoadConfigEvent()),
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.primary),
              label: Text('Retry',
                  style: AppTextStyles.labelLarge
                      .copyWith(color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatLoading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 26),
          )
              .animate(onPlay: (c) => c.repeat())
              .scaleXY(begin: 0.9, end: 1.1, duration: 800.ms)
              .then()
              .scaleXY(begin: 1.1, end: 0.9, duration: 800.ms),
          const SizedBox(height: 20),
          Text('Initializing AI Chat...', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          Text('Reading your document', style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildChatError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: AppColors.error, size: 48),
            const SizedBox(height: 16),
            Text('Chat Error', style: AppTextStyles.headlineSmall),
            const SizedBox(height: 8),
            Text(message,
                style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: _startChat,
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.primary),
              label: Text('Try Again',
                  style: AppTextStyles.labelLarge
                      .copyWith(color: AppColors.primary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChat(AIChatReady state) {
    return ListView(
      padding: const EdgeInsets.all(24),
      physics: const BouncingScrollPhysics(),
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withOpacity(0.14),
                AppColors.accent.withOpacity(0.07),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppColors.primary.withOpacity(0.25), width: 0.5),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.primaryShadow,
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BrainVault AI', style: AppTextStyles.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'I\'ve read "${widget.document.title}". Ask me anything!',
                      style: AppTextStyles.bodySmall.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn().slideY(begin: 0.2, end: 0),

        if (state.suggestedQuestions.isNotEmpty) ...[
          const SizedBox(height: 28),
          Text('Suggested Questions', style: AppTextStyles.titleMedium)
              .animate()
              .fadeIn(delay: 150.ms),
          const SizedBox(height: 12),
          ...state.suggestedQuestions.asMap().entries.map(
                (e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SuggestedQuestionCard(
                question: e.value,
                index: e.key,
                onTap: () {
                  _messageCtrl.text = e.value;
                  _send();
                },
              ).animate().fadeIn(
                  delay: Duration(milliseconds: 200 + e.key * 80)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMessageList(AIChatReady state) {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      physics: const BouncingScrollPhysics(),
      itemCount: state.messages.length,
      itemBuilder: (_, i) => MessageBubble(
        message: state.messages[i],
        showTimestamp: i == state.messages.length - 1,
      ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.2, end: 0),
    );
  }

  Widget _buildInputBar(AIChatReady state) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgSecondary,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: AppColors.bgTertiary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _messageCtrl,
                focusNode: _focusNode,
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Ask about this document...',
                  hintStyle: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textTertiary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: state.isAITyping ? null : _send,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient:
                state.isAITyping ? null : AppColors.primaryGradient,
                color: state.isAITyping ? AppColors.bgTertiary : null,
                shape: BoxShape.circle,
                boxShadow:
                state.isAITyping ? null : AppColors.primaryShadow,
              ),
              child: Icon(
                Icons.send_rounded,
                color: state.isAITyping
                    ? AppColors.textTertiary
                    : Colors.white,
                size: 19,
              ),
            ),
          ),
        ],
      ),
    );
  }
}