import 'package:brainvault/data/repositories/repositories_impl.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/repositories/repositories.dart';
import '../../../domain/usecases/usecases.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/datasources/remote/remote_datasources.dart';

const _uuid = Uuid();

// ═══════════════════════════════════════════════════════════════════════════════
// CONFIG BLOC - loads Gemini key & Cloudinary config
// ═══════════════════════════════════════════════════════════════════════════════

abstract class ConfigEvent extends Equatable {
  const ConfigEvent();
  @override
  List<Object?> get props => [];
}

class LoadConfigEvent extends ConfigEvent {
  const LoadConfigEvent();
}

abstract class ConfigState extends Equatable {
  const ConfigState();
  @override
  List<Object?> get props => [];
}

class ConfigInitial extends ConfigState {
  const ConfigInitial();
}

class ConfigLoading extends ConfigState {
  const ConfigLoading();
}

class ConfigLoaded extends ConfigState {
  final AppConfigEntity config;
  const ConfigLoaded(this.config);
  @override
  List<Object?> get props => [config];
}

class ConfigError extends ConfigState {
  final String message;
  const ConfigError(this.message);
  @override
  List<Object?> get props => [message];
}

class ConfigBloc extends Bloc<ConfigEvent, ConfigState> {
  final GetAppConfigUseCase getAppConfig;
  final AIRepositoryImpl aiRepository;
  final CloudinaryDataSourceImpl cloudinaryDataSource;

  ConfigBloc({
    required this.getAppConfig,
    required this.aiRepository,
    required this.cloudinaryDataSource,
  }) : super(const ConfigInitial()) {
    on<LoadConfigEvent>(_onLoad);
  }

  Future<void> _onLoad(LoadConfigEvent event, Emitter<ConfigState> emit) async {
    emit(const ConfigLoading());
    final result = await getAppConfig(const NoParams());
    result.fold(
          (failure) => emit(ConfigError(failure.message)),
          (config) {
        // Initialize AI with fetched key
        aiRepository.initialize(config.geminiApiKey);
        // Initialize Cloudinary
        cloudinaryDataSource.initialize(
          cloudName: config.cloudinaryCloudName,
          uploadPreset: config.cloudinaryUploadPreset,
        );
        emit(ConfigLoaded(config));
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// AI CHAT BLOC
// ═══════════════════════════════════════════════════════════════════════════════

abstract class AIChatEvent extends Equatable {
  const AIChatEvent();
  @override
  List<Object?> get props => [];
}

class InitChatEvent extends AIChatEvent {
  final String userId;
  final String documentId;
  final String documentTitle;
  final String documentText;
  const InitChatEvent({
    required this.userId,
    required this.documentId,
    required this.documentTitle,
    required this.documentText,
  });
}

class SendMessageEvent extends AIChatEvent {
  final String userId;
  final String message;
  const SendMessageEvent({required this.userId, required this.message});
  @override
  List<Object?> get props => [message];
}

class GenerateSummaryEvent extends AIChatEvent {
  final String documentText;
  final String documentTitle;
  const GenerateSummaryEvent({
    required this.documentText,
    required this.documentTitle,
  });
}

class ClearChatEvent extends AIChatEvent {
  final String userId;
  final String chatId;
  const ClearChatEvent({required this.userId, required this.chatId});
}

abstract class AIChatState extends Equatable {
  const AIChatState();
  @override
  List<Object?> get props => [];
}

class AIChatInitial extends AIChatState {
  const AIChatInitial();
}

class AIChatLoading extends AIChatState {
  const AIChatLoading();
}

class AIChatReady extends AIChatState {
  final String chatId;
  final String documentId;
  final String documentTitle;
  final String documentText;
  final List<ChatMessageEntity> messages;
  final List<String> suggestedQuestions;
  final bool isAITyping;
  final String? generatedSummary;

  const AIChatReady({
    required this.chatId,
    required this.documentId,
    required this.documentTitle,
    required this.documentText,
    required this.messages,
    this.suggestedQuestions = const [],
    this.isAITyping = false,
    this.generatedSummary,
  });

  @override
  List<Object?> get props => [
    chatId,
    messages,
    isAITyping,
    generatedSummary,
    suggestedQuestions,
  ];

  AIChatReady copyWith({
    List<ChatMessageEntity>? messages,
    List<String>? suggestedQuestions,
    bool? isAITyping,
    String? generatedSummary,
  }) {
    return AIChatReady(
      chatId: chatId,
      documentId: documentId,
      documentTitle: documentTitle,
      documentText: documentText,
      messages: messages ?? this.messages,
      suggestedQuestions: suggestedQuestions ?? this.suggestedQuestions,
      isAITyping: isAITyping ?? this.isAITyping,
      generatedSummary: generatedSummary ?? this.generatedSummary,
    );
  }
}

class AIChatError extends AIChatState {
  final String message;
  const AIChatError(this.message);
  @override
  List<Object?> get props => [message];
}

class SummaryGenerated extends AIChatState {
  final String summary;
  const SummaryGenerated(this.summary);
  @override
  List<Object?> get props => [summary];
}

class AIChatBloc extends Bloc<AIChatEvent, AIChatState> {
  final AskAIUseCase askAI;
  final GenerateSummaryUseCase generateSummary;
  final GenerateSuggestedQuestionsUseCase generateSuggestedQuestions;
  final ChatRepository chatRepository;

  AIChatBloc({
    required this.askAI,
    required this.generateSummary,
    required this.generateSuggestedQuestions,
    required this.chatRepository,
  }) : super(const AIChatInitial()) {
    on<InitChatEvent>(_onInit);
    on<SendMessageEvent>(_onSendMessage);
    on<GenerateSummaryEvent>(_onGenerateSummary);
    on<ClearChatEvent>(_onClearChat);
  }

  Future<void> _onInit(InitChatEvent event, Emitter<AIChatState> emit) async {
    emit(const AIChatLoading());

    final sessionResult = await chatRepository.getOrCreateChatSession(
      userId: event.userId,
      documentId: event.documentId,
      documentTitle: event.documentTitle,
    );

    await sessionResult.fold(
          (failure) async => emit(AIChatError(failure.message)),
          (session) async {
        // Generate suggested questions
        final questionsResult = await generateSuggestedQuestions(SummaryParams(
          documentText: event.documentText,
          documentTitle: event.documentTitle,
        ));

        final questions = questionsResult.fold(
              (_) => <String>[],
              (q) => q,
        );

        emit(AIChatReady(
          chatId: session.id,
          documentId: event.documentId,
          documentTitle: event.documentTitle,
          documentText: event.documentText,
          messages: session.messages,
          suggestedQuestions: questions,
        ));
      },
    );
  }

  Future<void> _onSendMessage(
      SendMessageEvent event,
      Emitter<AIChatState> emit,
      ) async {
    final currentState = state;
    if (currentState is! AIChatReady) return;

    final userMessage = ChatMessageEntity(
      id: _uuid.v4(),
      role: MessageRole.user,
      content: event.message,
      timestamp: DateTime.now(),
    );

    // Add user message + show typing indicator
    emit(currentState.copyWith(
      messages: [...currentState.messages, userMessage],
      isAITyping: true,
    ));

    // Save user message to Firestore
    await chatRepository.saveChatMessage(
      userId: event.userId,
      chatId: currentState.chatId,
      message: userMessage,
    );

    // Build conversation history for AI context
    final history = currentState.messages.map((m) => {
      'role': m.role.name,
      'content': m.content,
    }).toList();

    // Call AI
    final result = await askAI(AskAIParams(
      question: event.message,
      documentContext: currentState.documentText,
      conversationHistory: history,
    ));

    await result.fold(
          (failure) async {
        final errorMessage = ChatMessageEntity(
          id: _uuid.v4(),
          role: MessageRole.ai,
          content: 'Sorry, I encountered an error: ${failure.message}',
          timestamp: DateTime.now(),
        );
        emit(currentState.copyWith(
          messages: [
            ...currentState.messages,
            userMessage,
            errorMessage,
          ],
          isAITyping: false,
        ));
      },
          (response) async {
        final aiMessage = ChatMessageEntity(
          id: _uuid.v4(),
          role: MessageRole.ai,
          content: response,
          timestamp: DateTime.now(),
        );

        // Save AI message
        await chatRepository.saveChatMessage(
          userId: event.userId,
          chatId: currentState.chatId,
          message: aiMessage,
        );

        final updatedMessages = [...currentState.messages, userMessage, aiMessage];
        emit(currentState.copyWith(
          messages: updatedMessages,
          isAITyping: false,
        ));
      },
    );
  }

  Future<void> _onGenerateSummary(
      GenerateSummaryEvent event,
      Emitter<AIChatState> emit,
      ) async {
    final currentState = state;

    final result = await generateSummary(SummaryParams(
      documentText: event.documentText,
      documentTitle: event.documentTitle,
    ));

    result.fold(
          (failure) => emit(AIChatError(failure.message)),
          (summary) {
        if (currentState is AIChatReady) {
          emit(currentState.copyWith(generatedSummary: summary));
        } else {
          emit(SummaryGenerated(summary));
        }
      },
    );
  }

  Future<void> _onClearChat(ClearChatEvent event, Emitter<AIChatState> emit) async {
    await chatRepository.clearChatHistory(
      userId: event.userId,
      chatId: event.chatId,
    );
    final currentState = state;
    if (currentState is AIChatReady) {
      emit(currentState.copyWith(messages: []));
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAG BLOC
// ═══════════════════════════════════════════════════════════════════════════════

abstract class TagEvent extends Equatable {
  const TagEvent();
  @override
  List<Object?> get props => [];
}

class WatchTagsStarted extends TagEvent {
  final String userId;
  const WatchTagsStarted(this.userId);
}

class TagsUpdated extends TagEvent {
  final List<TagEntity> tags;
  const TagsUpdated(this.tags);
}

class CreateTagEvent extends TagEvent {
  final String userId;
  final String name;
  final String colorHex;
  const CreateTagEvent({
    required this.userId,
    required this.name,
    required this.colorHex,
  });
}

abstract class TagState extends Equatable {
  const TagState();
  @override
  List<Object?> get props => [];
}

class TagInitial extends TagState {
  const TagInitial();
}

class TagsLoaded extends TagState {
  final List<TagEntity> tags;
  const TagsLoaded(this.tags);
  @override
  List<Object?> get props => [tags];
}

class TagBloc extends Bloc<TagEvent, TagState> {
  final WatchTagsUseCase watchTags;
  final CreateTagUseCase createTag;

  TagBloc({
    required this.watchTags,
    required this.createTag,
  }) : super(const TagInitial()) {
    on<WatchTagsStarted>(_onWatch);
    on<TagsUpdated>(_onUpdated);
    on<CreateTagEvent>(_onCreate);
  }

  void _onWatch(WatchTagsStarted event, Emitter<TagState> emit) {
    watchTags(event.userId).listen(
          (tags) => add(TagsUpdated(tags)),
    );
  }

  void _onUpdated(TagsUpdated event, Emitter<TagState> emit) {
    emit(TagsLoaded(event.tags));
  }

  Future<void> _onCreate(CreateTagEvent event, Emitter<TagState> emit) async {
    await createTag(CreateTagParams(
      userId: event.userId,
      name: event.name,
      colorHex: event.colorHex,
    ));
  }
}
