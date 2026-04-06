import 'package:brainvault/core/constants/app_colors.dart';
import 'package:brainvault/core/constants/app_text_styles.dart';
import 'package:brainvault/domain/entities/entities.dart';
import 'package:brainvault/presentation/blocs/auth/auth_bloc.dart';
import 'package:brainvault/presentation/blocs/document/document_bloc.dart';
import 'package:brainvault/presentation/widgets/common/animated_gradient_border.dart';
import 'package:brainvault/presentation/widgets/common/glass_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../auth/auth_page.dart';

class ProfilePage extends StatelessWidget {
  final UserEntity user;
  const ProfilePage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Unauthenticated) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const AuthPage()),
                (_) => false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bgPrimary,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              automaticallyImplyLeading: false,
              backgroundColor: AppColors.bgSecondary,
              pinned: true,
              title: Text('Profile', style: AppTextStyles.headlineMedium),
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildProfileHeader(context),
                  _buildStatsRow(context),
                  const SizedBox(height: 24),
                  _buildSection(context, 'Account', [
                    _SettingTile(
                      icon: Icons.person_outline_rounded,
                      label: 'Edit Profile',
                      onTap: () {},
                    ),
                    _SettingTile(
                      icon: Icons.notifications_outlined,
                      label: 'Notifications',
                      onTap: () {},
                      trailing: Switch(
                        value: true,
                        onChanged: (_) {},
                        activeColor: AppColors.primary,
                      ),
                    ),
                    _SettingTile(
                      icon: Icons.lock_outline_rounded,
                      label: 'Privacy & Security',
                      onTap: () {},
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildSection(context, 'AI Preferences', [
                    _SettingTile(
                      icon: Icons.psychology_outlined,
                      label: 'AI Response Style',
                      subtitle: 'Detailed',
                      onTap: () {},
                    ),
                    _SettingTile(
                      icon: Icons.language_rounded,
                      label: 'AI Language',
                      subtitle: 'English',
                      onTap: () {},
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildSection(context, 'Support', [
                    _SettingTile(
                      icon: Icons.help_outline_rounded,
                      label: 'Help & FAQ',
                      onTap: () {},
                    ),
                    _SettingTile(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy Policy',
                      onTap: () {},
                    ),
                    _SettingTile(
                      icon: Icons.article_outlined,
                      label: 'Terms of Service',
                      onTap: () {},
                    ),
                    _SettingTile(
                      icon: Icons.info_outline_rounded,
                      label: 'App Version',
                      subtitle: 'v1.0.0',
                      onTap: () {},
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _buildLogoutButton(context),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        children: [
          SizedBox(
            height: 20,
            width: 20,
            child: AnimatedGradientBorder(
              borderRadius: 50,
              borderWidth: 2,
              child: Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: ClipOval(
                  child: user.photoUrl != null
                      ? Image.network(user.photoUrl!, fit: BoxFit.cover)
                      : Container(
                    color: AppColors.primary.withOpacity(0.15),
                    child: Center(
                      child: Text(
                        user.name.isNotEmpty
                            ? user.name[0].toUpperCase()
                            : 'U',
                        style: AppTextStyles.displayMedium
                            .copyWith(color: AppColors.primary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 16),

          Text(user.name, style: AppTextStyles.headlineSmall)
              .animate()
              .fadeIn(delay: 100.ms),
          const SizedBox(height: 4),
          Text(user.email, style: AppTextStyles.bodyMedium)
              .animate()
              .fadeIn(delay: 150.ms),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        final docs =
        state is DocumentsLoaded ? state.allDocuments : <DocumentEntity>[];
        final bookmarked =
            docs.where((d) => d.isBookmarked).length;
        final totalBytes =
        docs.fold<int>(0, (s, d) => s + d.fileSizeBytes);
        final sizeStr = totalBytes < 1024 * 1024
            ? '${(totalBytes / 1024).toStringAsFixed(1)} KB'
            : '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                _StatBubble('${docs.length}', 'Docs'),
                Container(width: 1, height: 36, color: AppColors.border),
                _StatBubble('$bookmarked', 'Saved'),
                Container(width: 1, height: 36, color: AppColors.border),
                _StatBubble(sizeStr, 'Storage'),
              ],
            ),
          ),
        ).animate().fadeIn(delay: 200.ms);
      },
    );
  }

  Widget _buildSection(
      BuildContext context, String title, List<Widget> tiles) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title.toUpperCase(),
              style: AppTextStyles.labelSmall
                  .copyWith(letterSpacing: 1.2, color: AppColors.textTertiary),
            ),
          ),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: List.generate(tiles.length * 2 - 1, (i) {
                if (i.isOdd) {
                  return const Divider(
                      color: AppColors.divider, height: 1, indent: 54);
                }
                return tiles[i ~/ 2];
              }),
            ),
          ).animate().fadeIn(
            delay: Duration(milliseconds: 100 * (title.length % 4)),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GestureDetector(
        onTap: () => context.read<AuthBloc>().add(const LogoutEvent()),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.error.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: AppColors.error.withOpacity(0.3), width: 0.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded,
                  color: AppColors.error, size: 20),
              const SizedBox(width: 10),
              Text('Logout',
                  style: AppTextStyles.buttonLarge
                      .copyWith(color: AppColors.error)),
            ],
          ),
        ),
      ).animate().fadeIn(delay: 400.ms),
    );
  }
}

class _StatBubble extends StatelessWidget {
  final String value;
  final String label;
  const _StatBubble(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppTextStyles.headlineMedium),
          const SizedBox(height: 3),
          Text(label, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SettingTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(label, style: AppTextStyles.titleSmall),
      subtitle: subtitle != null
          ? Text(subtitle!, style: AppTextStyles.bodySmall)
          : null,
      trailing: trailing ??
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textTertiary, size: 20),
    );
  }
}
