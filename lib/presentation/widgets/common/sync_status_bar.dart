import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../blocs/sync/sync_bloc.dart';

/// Non-intrusive sync status banner.
/// Sits BELOW the app bar, above content.
/// Animates in/out — doesn't block any user interaction.
class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        if (state is SyncIdle) return const SizedBox.shrink();

        return _SyncBanner(state: state)
            .animate()
            .slideY(begin: -1, end: 0, duration: 300.ms, curve: Curves.easeOut)
            .fadeIn(duration: 250.ms);
      },
    );
  }
}

class _SyncBanner extends StatelessWidget {
  final SyncState state;
  const _SyncBanner({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state is SyncInProgress) {
      return _buildProgress(state as SyncInProgress);
    }
    if (state is SyncCompleted) {
      return _buildCompleted(state as SyncCompleted);
    }
    if (state is SyncError) {
      return _buildError((state as SyncError).message);
    }
    return const SizedBox.shrink();
  }

  Widget _buildProgress(SyncInProgress s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgElevated,
        border: const Border(
          bottom: BorderSide(color: AppColors.border, width: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Spinning sync icon
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor:
                  const AlwaysStoppedAnimation(AppColors.primary),
                  value: s.total > 0 ? s.progress : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.message,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (s.total > 0)
                Text(
                  '${s.done}/${s.total}',
                  style: AppTextStyles.labelSmall
                      .copyWith(color: AppColors.textTertiary),
                ),
            ],
          ),
          if (s.total > 0) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: s.progress.clamp(0.0, 1.0),
                minHeight: 3,
                backgroundColor: AppColors.bgTertiary,
                valueColor:
                const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompleted(SyncCompleted s) {
    final uploaded = s.uploadedCount;
    final message = uploaded > 0
        ? '✓ Synced $uploaded document${uploaded == 1 ? '' : 's'} to cloud'
        : '✓ All documents are up to date';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        border: Border(
          bottom: BorderSide(
              color: AppColors.success.withOpacity(0.3), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_done_rounded,
              color: AppColors.success, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        border: Border(
          bottom: BorderSide(
              color: AppColors.warning.withOpacity(0.3), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: AppColors.warning, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sync skipped: $message',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.warning),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}