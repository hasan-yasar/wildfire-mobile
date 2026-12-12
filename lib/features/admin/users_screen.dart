import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/format/time_format.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/section_label.dart';
import '../../core/widgets/status_view.dart';
import '../auth/auth_notifier.dart';
import 'admin_api.dart';
import 'admin_models.dart';

/// Kullanıcı yönetimi (15.4, sadece ADMIN): kullanıcıları aç/kapat, sil; rol seçip davet kodu oluştur, kodları iptal et.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  /// İşlemi süren satırlar: anahtar/buton bu sırada kilitli (çift basma olmasın)
  final _busyUsers = <int>{};
  final _busyInvites = <int>{};

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
  }

  Future<bool> _confirm({required String title, required String message, required String action, bool destructive = false}) async {
    final colors = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: colors.error, foregroundColor: colors.onError) : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _setEnabled(AppUser user, bool enabled) async {
    // Kapatmak kullanıcıyı hemen dışarı atar: sor. Açmak zararsız: sormadan yap.
    if (!enabled &&
        !await _confirm(
          title: 'Deactivate ${user.displayName}?',
          message: 'They will be signed out on all devices right away and stop receiving fire alerts. '
              'You can activate the account again later.',
          action: 'Deactivate',
        )) {
      return;
    }
    setState(() => _busyUsers.add(user.id));
    try {
      await ref.read(adminApiProvider).setEnabled(user.id, enabled);
      ref.invalidate(usersProvider);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busyUsers.remove(user.id));
    }
  }

  Future<void> _delete(AppUser user) async {
    if (!await _confirm(
      title: 'Delete ${user.displayName}?',
      message: 'The account "${user.username}" will be removed permanently. Alerts they handled keep their name. '
          'This cannot be undone.',
      action: 'Delete',
      destructive: true,
    )) {
      return;
    }
    setState(() => _busyUsers.add(user.id));
    try {
      await ref.read(adminApiProvider).deleteUser(user.id);
      ref.invalidate(usersProvider);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busyUsers.remove(user.id));
    }
  }

  Future<void> _revoke(Invite invite) async {
    if (!await _confirm(
      title: 'Revoke invite …${invite.codeHint}?',
      message: 'Nobody will be able to register with this code.',
      action: 'Revoke',
      destructive: true,
    )) {
      return;
    }
    setState(() => _busyInvites.add(invite.id));
    try {
      await ref.read(adminApiProvider).revokeInvite(invite.id);
      ref.invalidate(invitesProvider);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _busyInvites.remove(invite.id));
    }
  }

  Future<void> _createInvite() async {
    final role = await showModalBottomSheet<String>(context: context, showDragHandle: true, builder: (_) => const _RolePickerSheet());
    if (role == null || !mounted) return;
    try {
      final created = await ref.read(adminApiProvider).createInvite(role);
      ref.invalidate(invitesProvider);
      if (!mounted) return;
      await showDialog<void>(context: context, barrierDismissible: false, builder: (_) => _CreatedInviteDialog(invite: created));
    } catch (e) {
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider);
    final invites = ref.watch(invitesProvider);
    final me = ref.watch(authProvider).value;
    final myUsername = me is SignedIn ? me.username : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createInvite,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Invite'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(usersProvider);
          ref.invalidate(invitesProvider);
          try {
            await Future.wait([ref.read(usersProvider.future), ref.read(invitesProvider.future)]);
          } catch (_) {
            // Hata ekranda gösteriliyor
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Altta FAB'ın kapladığı yer kadar boşluk: son satırın butonu FAB'ın altında kalmasın
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 96),
          children: [
            const SectionLabel('Users'),
            switch (users) {
              AsyncValue(:final value?) => Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, u) in value.indexed) ...[
                        if (i > 0) const Divider(height: 1, indent: 72),
                        _UserRow(
                          user: u,
                          isMe: u.username == myUsername,
                          busy: _busyUsers.contains(u.id),
                          onEnabledChanged: (v) => _setEnabled(u, v),
                          onDelete: () => _delete(u),
                        ),
                      ],
                    ],
                  ),
                ),
              AsyncValue(:final error?) => StatusView.error(
                  title: 'Could not load users',
                  error: error,
                  onRetry: () => ref.invalidate(usersProvider),
                  compact: true,
                ),
              _ => const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator())),
            },
            const SectionLabel('Invite codes'),
            switch (invites) {
              AsyncValue(:final value?) when value.isEmpty => Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text('No invite codes in the last 30 days. Tap Invite to create one.',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ),
                ),
              AsyncValue(:final value?) => Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, inv) in value.indexed) ...[
                        if (i > 0) const Divider(height: 1, indent: 72),
                        _InviteRow(invite: inv, busy: _busyInvites.contains(inv.id), onRevoke: () => _revoke(inv)),
                      ],
                    ],
                  ),
                ),
              AsyncValue(:final error?) => StatusView.error(
                  title: 'Could not load invite codes',
                  error: error,
                  onRetry: () => ref.invalidate(invitesProvider),
                  compact: true,
                ),
              _ => const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: CircularProgressIndicator())),
            },
          ],
        ),
      ),
    );
  }
}

/// Kullanıcı satırı: avatar, ad, kullanıcı adı · rol, aktif anahtarı, sil. Kendi satırında anahtar/sil yok ("You").
class _UserRow extends StatelessWidget {
  const _UserRow({required this.user, required this.isMe, required this.busy, required this.onEnabledChanged, required this.onDelete});

  final AppUser user;
  final bool isMe;
  final bool busy;
  final ValueChanged<bool> onEnabledChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = !user.enabled; // pasif kullanıcı sönük görünsün

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: muted ? colors.surfaceContainerHighest : colors.primaryContainer,
        foregroundColor: muted ? colors.onSurfaceVariant : colors.onPrimaryContainer,
        child: Text(user.displayName.substring(0, 1).toUpperCase()),
      ),
      title: Text(
        user.displayName,
        style: TextStyle(color: muted ? colors.onSurfaceVariant : null),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${user.username} · ${user.isAdmin ? 'Admin' : 'Operator'}${user.enabled ? '' : ' · Inactive'}',
        overflow: TextOverflow.ellipsis,
      ),
      trailing: isMe
          ? Chip(label: const Text('You'), visualDensity: VisualDensity.compact, labelStyle: theme.textTheme.labelMedium)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: user.enabled ? 'Active' : 'Inactive',
                  child: Switch(value: user.enabled, onChanged: busy ? null : onEnabledChanged),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete user',
                  color: colors.error,
                  onPressed: busy ? null : onDelete,
                ),
              ],
            ),
    );
  }
}

/// Davet kodu satırı: "…64C9", rol, durum; aktifse iptal butonu
class _InviteRow extends StatelessWidget {
  const _InviteRow({required this.invite, required this.busy, required this.onRevoke});

  final Invite invite;
  final bool busy;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = context.status;
    final active = invite.status == InviteStatus.active;

    final (label, color) = switch (invite.status) {
      InviteStatus.active => ('Active', status.ok),
      InviteStatus.used => ('Used', colors.primary),
      InviteStatus.expired => ('Expired', colors.onSurfaceVariant),
      InviteStatus.revoked => ('Revoked', colors.onSurfaceVariant),
    };
    final detail = switch (invite.status) {
      InviteStatus.active => 'Expires ${formatDayMonth(invite.expiresAt)}',
      InviteStatus.used => 'Used by ${invite.usedBy}',
      InviteStatus.expired => 'Expired ${formatDayMonth(invite.expiresAt)}',
      InviteStatus.revoked => 'Created ${formatDayMonth(invite.createdAt)}',
    };

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: active ? colors.secondaryContainer : colors.surfaceContainerHighest,
        foregroundColor: active ? colors.onSecondaryContainer : colors.onSurfaceVariant,
        child: const Icon(Icons.vpn_key_outlined, size: 20),
      ),
      title: Text('…${invite.codeHint} · ${invite.role == 'ADMIN' ? 'Admin' : 'Operator'}'),
      subtitle: Text.rich(TextSpan(children: [
        TextSpan(text: label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        TextSpan(text: ' · $detail'),
      ])),
      trailing: active
          ? IconButton(
              icon: const Icon(Icons.block),
              tooltip: 'Revoke',
              onPressed: busy ? null : onRevoke,
            )
          : null,
    );
  }
}

/// Alttan açılan rol seçici: kodla kayıt olan kişi bu rolü alır
class _RolePickerSheet extends StatefulWidget {
  const _RolePickerSheet();

  @override
  State<_RolePickerSheet> createState() => _RolePickerSheetState();
}

class _RolePickerSheetState extends State<_RolePickerSheet> {
  String _role = 'OPERATOR'; // varsayılan: en az yetki

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Create invite code', style: text.titleLarge),
            const Gap(AppSpacing.sm),
            Text('The new user gets this role. The code works once and expires in 7 days.', style: text.bodyMedium),
            const Gap(AppSpacing.lg),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'OPERATOR', label: Text('Operator'), icon: Icon(Icons.person_outline)),
                ButtonSegment(value: 'ADMIN', label: Text('Admin'), icon: Icon(Icons.admin_panel_settings_outlined)),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.first),
            ),
            const Gap(AppSpacing.sm),
            Text(
              _role == 'ADMIN'
                  ? 'Admins can also manage users and reopen alerts.'
                  : 'Operators watch cameras and handle alerts.',
              style: text.bodySmall,
            ),
            const Gap(AppSpacing.xl),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(context).pop(_role),
              child: const Text('Create code'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Oluşturulan kod: büyük yazı + Copy. Tam kod bir daha gösterilemez → pencere dışına dokunarak kapanmaz.
class _CreatedInviteDialog extends StatelessWidget {
  const _CreatedInviteDialog({required this.invite});

  final CreatedInvite invite;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      icon: const Icon(Icons.vpn_key_outlined),
      title: const Text('Invite code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            invite.code,
            textAlign: TextAlign.center,
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 2),
          ),
          const Gap(AppSpacing.sm),
          Text(
            '${invite.role == 'ADMIN' ? 'Admin' : 'Operator'} · works once · expires ${formatDayMonth(invite.expiresAt)}',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
          const Gap(AppSpacing.md),
          Text('Share it now: it will not be shown again.', textAlign: TextAlign.center, style: text.bodyMedium),
        ],
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Copy'),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: invite.code));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite code copied')));
          },
        ),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
      ],
    );
  }
}
