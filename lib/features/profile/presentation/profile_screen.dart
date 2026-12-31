import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/data/models/auth_models.dart';
import '../../authentication/presentation/change_password_screen.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../settings/presentation/appearance_settings_screen.dart';
import '../data/profile_image_picker.dart';
import '../data/profile_service.dart';

final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService(ref.watch(apiClientProvider));
});

final profileImagePickerProvider = Provider<ProfileImagePicker>((ref) {
  return DeviceProfileImagePicker();
});

class ProfileScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenSettings;

  const ProfileScreen({super.key, this.onOpenSettings});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  List<SessionInfo> _sessions = const [];
  bool _loadingSessions = false;
  String? _sessionError;
  bool _uploadingImage = false;
  bool _removingImage = false;
  bool _refreshing = false;

  bool get _isMutatingImage => _uploadingImage || _removingImage;

  bool get _supportsCamera {
    if (kIsWeb) return false;
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
  }

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _refreshProfile() async {
    setState(() => _refreshing = true);
    try {
      await ref.read(authProvider.notifier).refreshCurrentUser();
      await _loadSessions();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loadingSessions = true;
      _sessionError = null;
    });
    try {
      final sessions = await ref.read(authRepositoryProvider).getSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loadingSessions = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionError = e.message;
        _loadingSessions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sessionError = 'Unable to load active sessions.';
        _loadingSessions = false;
      });
    }
  }

  void _showSnackBar(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  void _evictCachedImage(String? rawUrl) {
    final resolved = ref.read(appConfigProvider).resolveMediaUrl(rawUrl);
    if (resolved != null && resolved.isNotEmpty) {
      PaintingBinding.instance.imageCache.evict(NetworkImage(resolved));
    }
  }

  Future<void> _showPhotoOptions() async {
    if (_isMutatingImage) return;
    final user = ref.read(authProvider).user;
    final hasPhoto =
        user?.profileImageUrl != null && user!.profileImageUrl!.isNotEmpty;
    final supportsCamera = _supportsCamera;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.appColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final colors = sheetContext.appColors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  hasPhoto ? 'Update Profile Photo' : 'Upload Profile Photo',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'JPEG, PNG, or WEBP image up to 5 MB',
                  style: TextStyle(fontSize: 12.5, color: colors.textSecondary),
                ),
                const SizedBox(height: 12),
                if (supportsCamera)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(
                      Icons.photo_camera_outlined,
                      color: colors.primary,
                    ),
                    title: const Text(
                      'Take photo',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pickAndUploadImage(fromCamera: true);
                    },
                  ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: colors.primary,
                  ),
                  title: Text(
                    supportsCamera
                        ? 'Choose from gallery'
                        : 'Choose image file',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickAndUploadImage(fromCamera: false);
                  },
                ),
                if (hasPhoto)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(Icons.delete_outline, color: colors.error),
                    title: Text(
                      'Remove photo',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: colors.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _removeProfileImage();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadImage({required bool fromCamera}) async {
    if (_isMutatingImage) return;

    PickedProfileImage? picked;
    try {
      final picker = ref.read(profileImagePickerProvider);
      picked = fromCamera
          ? await picker.pickFromCamera()
          : await picker.pickFromGallery();
    } on PlatformException catch (e) {
      if (!mounted) return;
      _showSnackBar(
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Unable to access the selected image.',
      );
      return;
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Unable to pick an image on this device.');
      return;
    }

    if (picked == null || !mounted) return;

    final PreparedProfileImage prepared;
    try {
      prepared = ProfileImageHelper.prepareForUpload(
        bytes: picked.bytes,
        filename: picked.filename,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message);
      return;
    }

    final previousUrl = ref.read(authProvider).user?.profileImageUrl;
    setState(() => _uploadingImage = true);
    try {
      final response = await ref
          .read(profileServiceProvider)
          .uploadProfileImage(
            bytes: prepared.bytes,
            filename: prepared.filename,
            contentType: prepared.contentType,
          );
      if (!mounted) return;

      _evictCachedImage(previousUrl);
      final updatedProfile = response.data;
      if (updatedProfile != null) {
        _evictCachedImage(updatedProfile.profileImageUrl);
        ref
            .read(authProvider.notifier)
            .updateProfileImageUrl(updatedProfile.profileImageUrl);
      } else {
        await ref.read(authProvider.notifier).refreshCurrentUser();
      }
      if (!mounted) return;

      _showSnackBar(
        response.message.isNotEmpty
            ? response.message
            : 'Profile image updated.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.detailedMessage);
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _removeProfileImage() async {
    if (_isMutatingImage) return;
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Remove Profile Image',
      message: 'Are you sure you want to remove your current profile photo?',
      confirmText: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final previousUrl = ref.read(authProvider).user?.profileImageUrl;
    setState(() => _removingImage = true);
    try {
      final response = await ref
          .read(profileServiceProvider)
          .deleteProfileImage();
      if (!mounted) return;
      _evictCachedImage(previousUrl);
      ref
          .read(authProvider.notifier)
          .updateProfileImageUrl(response.data?.profileImageUrl);
      _showSnackBar(
        response.message.isNotEmpty
            ? response.message
            : 'Profile image removed.',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message);
    } finally {
      if (mounted) setState(() => _removingImage = false);
    }
  }

  Future<void> _revokeSession(SessionInfo session) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Revoke Session',
      message: 'Sign out device "${session.deviceName}"?',
      confirmText: 'Revoke',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(authRepositoryProvider).revokeSession(session.id);
      if (!mounted) return;
      if (session.isCurrent) {
        await ref.read(authProvider.notifier).logout();
      } else {
        await _loadSessions();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _logout() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Logout',
      message: 'Are you sure you want to sign out of this device?',
      confirmText: 'Logout',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(authProvider.notifier).logout();
  }

  Future<void> _logoutAll() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Logout All Devices',
      message: 'This will revoke all active sessions across all your devices. Continue?',
      confirmText: 'Logout All',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(authProvider.notifier).logoutAll();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final appearance = ref.watch(themeControllerProvider);
    final config = ref.watch(appConfigProvider);
    final user = auth.user;
    final colors = context.appColors;

    if (user == null) {
      return const Center(child: Text('No authenticated user found.'));
    }

    final hasPhoto =
        user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty;

    return RefreshIndicator(
      onRefresh: _refreshProfile,
      color: colors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Semantics(
                  button: true,
                  label: hasPhoto
                      ? 'Change profile photo'
                      : 'Upload profile photo',
                  child: InkWell(
                    onTap: _isMutatingImage ? null : _showPhotoOptions,
                    customBorder: const CircleBorder(),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AppAvatar(
                          key: ValueKey(
                            '${user.profileImageUrl}_${auth.profileImageRevision}',
                          ),
                          name: user.fullName,
                          imageUrl: user.profileImageUrl,
                          config: config,
                          radius: 42,
                        ),
                        if (_isMutatingImage)
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.42),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surface,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 15,
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: user.roles
                      .map((role) => AppStatusBadge(label: role))
                      .toList(),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _isMutatingImage ? null : _showPhotoOptions,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.primary,
                        side: BorderSide(color: colors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        _uploadingImage
                            ? 'Uploading...'
                            : (hasPhoto ? 'Change photo' : 'Upload photo'),
                      ),
                    ),
                    if (hasPhoto)
                      TextButton.icon(
                        onPressed: _isMutatingImage
                            ? null
                            : _removeProfileImage,
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: colors.error,
                        ),
                        label: Text(
                          _removingImage ? 'Removing...' : 'Remove photo',
                          style: TextStyle(color: colors.error),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'JPEG, PNG, or WEBP • Max 5 MB',
                  style: TextStyle(fontSize: 11.5, color: colors.textSecondary),
                ),
                if (_refreshing) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(minHeight: 2),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow('Mobile Number', user.mobileNumber, Icons.phone),
                if (user.email != null)
                  _detailRow('Email', user.email!, Icons.email_outlined),
                if (user.username != null)
                  _detailRow('Username', user.username!, Icons.alternate_email),
                if (user.studentId != null)
                  _detailRow(
                    'Student ID',
                    user.studentId!,
                    Icons.badge_outlined,
                  ),
                const SizedBox(height: 8),
                Text(
                  'Profile details are managed by your coaching administrator.',
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            onTap: () {
              if (widget.onOpenSettings != null) {
                widget.onOpenSettings!();
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Settings')),
                    body: const AppearanceSettingsScreen(),
                  ),
                ),
              );
            },
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.infoBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.palette_outlined, color: colors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Appearance & Settings',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${appearance.palette.label} • ${appearance.fontStyle.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Security',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'CHANGE PASSWORD',
                  isOutlined: true,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                AppButton(text: 'LOGOUT', onPressed: _logout),
                if (auth.permissionChecker.hasRole(AppConstants.roleTutor)) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: _logoutAll,
                      child: Text(
                        'Sign out from all devices',
                        style: TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Active Sessions',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh sessions',
                      onPressed: _loadingSessions ? null : _loadSessions,
                      icon: Icon(Icons.refresh, color: colors.primary),
                    ),
                  ],
                ),
                if (_loadingSessions)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_sessionError != null)
                  Text(_sessionError!, style: TextStyle(color: colors.error))
                else if (_sessions.isEmpty)
                  Text(
                    'No active sessions returned.',
                    style: TextStyle(color: colors.textSecondary),
                  )
                else
                  ..._sessions.map((session) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        session.isCurrent
                            ? Icons.phone_android
                            : Icons.devices_outlined,
                        color: session.isCurrent
                            ? colors.primary
                            : colors.textSecondary,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.deviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (session.isCurrent)
                            const AppStatusBadge.active(label: 'This device'),
                        ],
                      ),
                      subtitle: Text(
                        '${session.platform}${session.ipAddress != null ? ' • ${session.ipAddress}' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Revoke session',
                        icon: Icon(Icons.logout, size: 20, color: colors.error),
                        onPressed: () => _revokeSession(session),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
