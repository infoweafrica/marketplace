import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Users list + detail + actions screen
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _filter = 'all'; // all, admin, seller, buyer, suspended
  String _search = '';
  Map<String, dynamic>? _selectedUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedUser != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminUsersProvider(null));
    return async.when(
      data: (users) {
        final items = users
            .map(
              (u) => {
                'id': u.id,
                'display_name': u.displayName,
                'phone_number': u.phoneNumber,
                'email': u.email,
                'role': u.role,
                'suspended': u.suspended,
                'created_at': u.createdAt.toIso8601String(),
                'is_verified_seller': u.isVerifiedSeller,
                'last_login': null,
              },
            )
            .toList();

        var filtered = items.where((u) {
          if (_search.isNotEmpty) {
            final name =
                (u['display_name'] as String? ??
                        u['phone_number'] as String? ??
                        '')
                    .toLowerCase();
            if (!name.contains(_search.toLowerCase())) return false;
          }
          switch (_filter) {
            case 'admin':
              return u['role'] == 'admin';
            case 'seller':
              return u['role'] == 'seller';
            case 'buyer':
              return u['role'] == 'buyer';
            case 'suspended':
              return u['suspended'] == true;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('User Management'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminUsersProvider(null)),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildFilters(theme),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No users found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final u = filtered[i];
                          final role = u['role'] as String? ?? 'buyer';
                          final suspended = u['suspended'] == true;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _roleColor(
                                role,
                              ).withValues(alpha: 0.15),
                              child: Icon(
                                _roleIcon(role),
                                color: _roleColor(role),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              u['display_name'] as String? ??
                                  u['phone_number'] as String? ??
                                  'Unknown',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: suspended
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: Text(
                              '${u['phone_number'] ?? ''} ${u['email'] != null ? '· ${u['email']}' : ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildRoleChip(role),
                                const SizedBox(width: 6),
                                if (suspended)
                                  _buildChip('Suspended', Colors.red),
                                if (u['is_verified_seller'] == true)
                                  _buildChip('Verified', Colors.green),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedUser = u),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(e),
    );
  }

  Widget _buildFilters(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by name or phone...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        const SizedBox(width: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'MW',
              label: Text('All', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'admin',
              label: Text('Admins', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'seller',
              label: Text('Sellers', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'suspended',
              label: Text('Suspended', style: TextStyle(fontSize: 11)),
            ),
          ],
          selected: {_filter},
          onSelectionChanged: (s) => setState(() => _filter = s.first),
          style: ButtonStyle(visualDensity: VisualDensity.compact),
        ),
      ],
    ),
  );

  Widget _buildDetailView(ThemeData theme) {
    final u = _selectedUser!;
    final id = u['id'] as String? ?? '';
    final role = u['role'] as String? ?? 'buyer';
    final suspended = u['suspended'] == true;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedUser = null),
        ),
        title: Text(
          u['display_name'] as String? ??
              u['phone_number'] as String? ??
              'User',
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (act) async {
              final repo = ref.read(adminRepositoryProvider);
              switch (act) {
                case 'make_buyer':
                  await repo.updateUserRole(id, 'buyer');
                  break;
                case 'make_seller':
                  await repo.updateUserRole(id, 'seller');
                  break;
                case 'make_admin':
                  await repo.updateUserRole(id, 'admin');
                  break;
                case 'suspend':
                  _showSuspendDialog(id);
                  return;
                case 'unsuspend':
                  await repo.unsuspendUser(id);
                  break;
                case 'verify':
                  await repo.verifySeller(id);
                  break;
                case 'block':
                  await repo.suspendUser(id, 'Blocked by admin');
                  break;
              }
              await _audit(repo, act, id);
              ref.invalidate(adminUsersProvider(null));
              if (mounted && act != 'suspend') {
                setState(() => _selectedUser = null);
              }
            },
            itemBuilder: (_) => [
              if (role != 'buyer')
                const PopupMenuItem(
                  value: 'make_buyer',
                  child: ListTile(
                    leading: Icon(Icons.person),
                    title: Text('Make Buyer'),
                    dense: true,
                  ),
                ),
              if (role != 'seller')
                const PopupMenuItem(
                  value: 'make_seller',
                  child: ListTile(
                    leading: Icon(Icons.store),
                    title: Text('Make Seller'),
                    dense: true,
                  ),
                ),
              if (role != 'admin')
                const PopupMenuItem(
                  value: 'make_admin',
                  child: ListTile(
                    leading: Icon(
                      Icons.admin_panel_settings,
                      color: Colors.deepPurple,
                    ),
                    title: Text('Make Admin'),
                    dense: true,
                  ),
                ),
              if (suspended)
                const PopupMenuItem(
                  value: 'unsuspend',
                  child: ListTile(
                    leading: Icon(Icons.lock_open, color: Colors.green),
                    title: Text('Unsuspend'),
                    dense: true,
                  ),
                )
              else
                const PopupMenuItem(
                  value: 'suspend',
                  child: ListTile(
                    leading: Icon(Icons.block, color: Colors.red),
                    title: Text('Suspend'),
                    dense: true,
                  ),
                ),
              const PopupMenuItem(
                value: 'block',
                child: ListTile(
                  leading: Icon(Icons.do_not_disturb, color: Colors.red),
                  title: Text('Block User'),
                  dense: true,
                ),
              ),
              if (role == 'seller')
                const PopupMenuItem(
                  value: 'verify',
                  child: ListTile(
                    leading: Icon(Icons.verified),
                    title: Text('Verify Seller'),
                    dense: true,
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _roleColor(role).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _roleColor(role).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(_roleIcon(role), color: _roleColor(role), size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role.toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _roleColor(role),
                          ),
                        ),
                        if (suspended)
                          const Text(
                            'ACCOUNT SUSPENDED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminDetailCard(
              title: 'Profile',
              items: [
                AdminDetailItem(label: 'User ID', value: id),
                AdminDetailItem(
                  label: 'Display Name',
                  value: u['display_name']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Phone',
                  value: u['phone_number']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Email',
                  value: u['email']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(label: 'Role', value: role, highlight: true),
                AdminDetailItem(
                  label: 'Verified Seller',
                  value: u['is_verified_seller'] == true ? 'Yes' : 'No',
                  highlight: u['is_verified_seller'] == true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Activity',
              items: [
                AdminDetailItem(label: 'Joined', value: _fmt(u['created_at'])),
                AdminDetailItem(
                  label: 'Last Login',
                  value: _fmt(u['last_login']),
                ),
                AdminDetailItem(
                  label: 'Status',
                  value: suspended ? 'Suspended' : 'Active',
                  warning: suspended,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: role != 'admin'
                        ? () {
                            ref
                                .read(adminRepositoryProvider)
                                .updateUserRole(id, 'admin');
                            ref.invalidate(adminUsersProvider(null));
                            setState(() => _selectedUser = null);
                          }
                        : null,
                    icon: const Icon(
                      Icons.admin_panel_settings,
                      color: Colors.deepPurple,
                    ),
                    label: const Text('Make Admin'),
                    style: _btnStyle(Colors.deepPurple),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: role != 'seller'
                        ? () {
                            ref
                                .read(adminRepositoryProvider)
                                .updateUserRole(id, 'seller');
                            ref.invalidate(adminUsersProvider(null));
                            setState(() => _selectedUser = null);
                          }
                        : null,
                    icon: const Icon(Icons.store, color: Colors.green),
                    label: const Text('Make Seller'),
                    style: _btnStyle(Colors.green),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: !suspended ? () => _showSuspendDialog(id) : null,
                    icon: const Icon(Icons.block, color: Colors.red),
                    label: const Text('Suspend User'),
                    style: _btnStyle(Colors.red),
                  ),
                ),
                if (suspended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ref.read(adminRepositoryProvider).unsuspendUser(id);
                        ref.invalidate(adminUsersProvider(null));
                        setState(() => _selectedUser = null);
                      },
                      icon: const Icon(Icons.lock_open, color: Colors.green),
                      label: const Text('Unsuspend'),
                      style: _btnStyle(Colors.green),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSuspendDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Suspend User',
        icon: Icons.block,
        iconColor: Colors.red,
        confirmLabel: 'Suspend',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.suspendUser(id, ctrl.text);
          await _audit(repo, 'suspend_user', id);
          ref.invalidate(adminUsersProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedUser = null);
        },
        children: [
          const Text('This will block all access.'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Policy violation',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Future<void> _audit(AdminRepository repo, String action, String id) async {
    try {
      await repo.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $action',
        body: 'Entity: $id',
        type: 'audit',
        category: 'user',
      );
    } catch (_) {}
  }

  ButtonStyle _btnStyle(Color c) => ElevatedButton.styleFrom(
    backgroundColor: c.withValues(alpha: 0.1),
    foregroundColor: Colors.black87,
    padding: const EdgeInsets.all(16),
  );
  Color _roleColor(String r) => switch (r) {
    'admin' => Colors.deepPurple,
    'seller' => Colors.green,
    _ => Colors.blue,
  };
  IconData _roleIcon(String r) => switch (r) {
    'admin' => Icons.admin_panel_settings,
    'seller' => Icons.store,
    _ => Icons.person,
  };
  Widget _buildRoleChip(String r) {
    final c = _roleColor(r);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        r.toUpperCase(),
        style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildChip(String l, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      l,
      style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600),
    ),
  );
  Widget _errorView(e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(
          onPressed: () => ref.invalidate(adminUsersProvider(null)),
          child: const Text('Retry'),
        ),
      ],
    ),
  );
  String _fmt(dynamic d) {
    if (d == null) return 'N/A';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return d.toString();
    }
  }
}
