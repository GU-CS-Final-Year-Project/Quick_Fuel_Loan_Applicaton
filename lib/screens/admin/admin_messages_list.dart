import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/admin_bottom_nav.dart';

class AdminMessagesList extends StatefulWidget {
  const AdminMessagesList({super.key});

  @override
  State<AdminMessagesList> createState() => _AdminMessagesListState();
}

class _AdminMessagesListState extends State<AdminMessagesList>
    with SingleTickerProviderStateMixin {
  Map<int, List<dynamic>> _conversations = {};
  late TabController _tabController;
  String _filterTab = 'all';
  Timer? _refreshTimer;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _filterTab = ['all', 'riders', 'staff', 'unread'][_tabController.index];
        });
      }
    });

    // Load from cache immediately — no spinner if data is already there
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.supportMessages.isNotEmpty) {
      _groupMessages(dataCache.supportMessages);
    }

    // Then refresh in background if stale
    _fetchMessages(silent: true);

    // Auto-reload every 30s just like the dashboard
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetchMessages(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) {
        final messages = await ApiService.getAdminSupportMessages(token);
        if (mounted) {
          _error = null;
          _groupMessages(messages);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  bool _sameId(dynamic a, dynamic b) {
    final ai = _asInt(a);
    final bi = _asInt(b);
    return ai != null && bi != null && ai == bi;
  }

  void _groupMessages(List<dynamic> allMessages) {
    if (!mounted) return;
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.userId;
    final Map<int, List<dynamic>> groups = {};

    for (var msg in allMessages) {
      final isMine = _sameId(msg['sender_id'], currentUserId);
      final otherId = _asInt(isMine ? msg['receiver_id'] : msg['sender_id']);
      if (otherId == null) continue;
      groups.putIfAbsent(otherId, () => []).add(msg);
    }

    for (final thread in groups.values) {
      thread.sort((a, b) {
        final ad = DateTime.tryParse((a['created_at'] ?? '').toString()) ?? DateTime(2000);
        final bd = DateTime.tryParse((b['created_at'] ?? '').toString()) ?? DateTime(2000);
        return bd.compareTo(ad);
      });
    }

    setState(() => _conversations = groups);
  }

  String _personType(dynamic lastMsg, int personId, int currentUserId) {
    final isSentByMe = _sameId(lastMsg['sender_id'], currentUserId);
    final p = isSentByMe ? lastMsg['receiver'] : lastMsg['sender'];
    final flatRole = [
      lastMsg['sender_role'],
      lastMsg['receiver_role'],
      lastMsg['role_name'],
      lastMsg['sender_role_name'],
      lastMsg['receiver_role_name'],
    ].whereType<Object>().join(' ').toLowerCase();
    final role = '${p?['role_name'] ?? ''} $flatRole'.toLowerCase();
    if (p?['station_staff_id'] != null || lastMsg['station_staff_id'] != null) return 'staff';
    if (role.contains('station') || role.contains('attendant') || role.contains('staff')) return 'staff';
    if (p?['rider_id'] != null || lastMsg['rider_id'] != null || role.contains('rider')) return 'rider';
    return 'other';
  }

  List<int> _filteredIds(int currentUserId) {
    final sorted = _conversations.keys.toList()
      ..sort((a, b) {
        final la = DateTime.tryParse(_conversations[a]!.first['created_at'] ?? '') ?? DateTime(2000);
        final lb = DateTime.tryParse(_conversations[b]!.first['created_at'] ?? '') ?? DateTime(2000);
        return lb.compareTo(la);
      });

    if (_filterTab == 'all') return sorted;
    return sorted.where((id) {
      final thread = _conversations[id]!;
      final type = _personType(thread.first, id, currentUserId);
      if (_filterTab == 'riders') return type == 'rider';
      if (_filterTab == 'staff') return type == 'staff';
      if (_filterTab == 'unread') {
        return thread.any((m) => m['status'] == 'sent' && _sameId(m['receiver_id'], currentUserId));
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DataCacheProvider>(
      builder: (context, dataCache, _) {
        final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.userId ?? 0;

        // Always re-group when cache updates
        if (dataCache.supportMessages.isNotEmpty && _conversations.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _groupMessages(dataCache.supportMessages));
        }

        final filteredIds = _filteredIds(currentUserId);

        final totalUnread = _conversations.values.fold<int>(0, (sum, thread) =>
            sum + thread.where((m) => m['status'] == 'sent' && _sameId(m['receiver_id'], currentUserId)).length);

        final riderCount = _conversations.keys
            .where((id) => _personType(_conversations[id]!.first, id, currentUserId) == 'rider')
            .length;
        final staffCount = _conversations.keys
            .where((id) => _personType(_conversations[id]!.first, id, currentUserId) == 'staff')
            .length;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false, // ← no back button
            title: Row(
              children: [
                const Text('Messages', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
                if (totalUnread > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)),
                    child: Text('$totalUnread', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(LucideIcons.refreshCw, size: 18, color: Colors.black54),
                onPressed: () => _fetchMessages(),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: Colors.black87,
              unselectedLabelColor: Colors.grey.shade500,
              indicatorColor: Colors.black87,
              indicatorWeight: 2,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              tabs: [
                Tab(text: 'All (${_conversations.length})'),
                Tab(text: 'Riders ($riderCount)'),
                Tab(text: 'Staff ($staffCount)'),
                Tab(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Unread'),
                    if (totalUnread > 0) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                        child: Text('$totalUnread', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ]),
                ),
              ],
            ),
          ),
          body: RefreshIndicator(
            onRefresh: _fetchMessages,
            color: Colors.black87,
            child: _error != null
                ? _buildErrorState(_error!)
                : filteredIds.isEmpty
                ? _buildEmptyState()
                : CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            // Summary card
                            Container(
                              margin: const EdgeInsets.all(16),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                              ),
                              child: Row(children: [
                                Expanded(child: _statItem(LucideIcons.messageSquare, 'Total', '${_conversations.length}')),
                                _vDivider(),
                                Expanded(child: _statItem(LucideIcons.users, 'Riders', '$riderCount')),
                                _vDivider(),
                                Expanded(child: _statItem(LucideIcons.hardHat, 'Staff', '$staffCount')),
                                _vDivider(),
                                Expanded(child: _statItem(LucideIcons.bellRing, 'Unread', '$totalUnread', highlight: totalUnread > 0)),
                              ]),
                            ),

                            // Section label
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _filterTab == 'riders' ? 'Rider Conversations' :
                                  _filterTab == 'staff'  ? 'Station Staff Conversations' :
                                  _filterTab == 'unread' ? 'Unread Messages' : 'All Conversations',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade500, letterSpacing: 1.0),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Conversation tiles
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: filteredIds.map((personId) {
                                  final thread = _conversations[personId]!;
                                  final lastMsg = thread.first;
                                  final date = DateTime.tryParse(lastMsg['created_at'] ?? '') ?? DateTime.now();
                                  final isSentByMe = _sameId(lastMsg['sender_id'], currentUserId);
                                  final personData = isSentByMe ? lastMsg['receiver'] : lastMsg['sender'];
                                  final personName = personData?['resolved_name'] ??
                                      personData?['full_name'] ?? personData?['name'] ??
                                      lastMsg['sender_name'] ?? lastMsg['receiver_name'] ?? 'User #$personId';
                                  final unread = thread.where((m) =>
                                      m['status'] == 'sent' && _sameId(m['receiver_id'], currentUserId)).length;
                                  final type = _personType(lastMsg, personId, currentUserId);

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _buildTile(
                                      personId: personId, personName: personName,
                                      personType: type, lastMsg: lastMsg,
                                      date: date, isSentByMe: isSentByMe, unreadCount: unread,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          bottomNavigationBar: const AdminBottomNav(active: 'support'),
        );
      },
    );
  }

  Widget _vDivider() => Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2));

  Widget _statItem(IconData icon, String label, String value, {bool highlight = false}) {
    return Column(children: [
      Icon(icon, color: highlight ? Colors.amber : Colors.white, size: 18),
      const SizedBox(height: 6),
      Text(label, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.7))),
      const SizedBox(height: 2),
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: highlight ? Colors.amber : Colors.white)),
    ]);
  }

  Widget _buildTile({
    required int personId,
    required String personName,
    required String personType,
    required dynamic lastMsg,
    required DateTime date,
    required bool isSentByMe,
    required int unreadCount,
  }) {
    final initials = personName.trim().split(' ').take(2)
        .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
    final hasUnread = unreadCount > 0;

    final Color avatarBg;
    final Color avatarFg;
    final Color badgeBg;
    final String badgeLabel;
    final IconData badgeIcon;

    if (personType == 'staff') {
      avatarBg = hasUnread ? Colors.orange.shade700 : Colors.orange.shade50;
      avatarFg = hasUnread ? Colors.white : Colors.orange.shade700;
      badgeBg  = Colors.orange.shade50;
      badgeLabel = 'Station Staff';
      badgeIcon  = LucideIcons.hardHat;
    } else if (personType == 'rider') {
      avatarBg = hasUnread ? Colors.black87 : Colors.grey.shade100;
      avatarFg = hasUnread ? Colors.white : Colors.black87;
      badgeBg  = Colors.grey.shade100;
      badgeLabel = 'Rider';
      badgeIcon  = LucideIcons.bike;
    } else {
      avatarBg = hasUnread ? Colors.purple.shade700 : Colors.purple.shade50;
      avatarFg = hasUnread ? Colors.white : Colors.purple.shade700;
      badgeBg  = Colors.purple.shade50;
      badgeLabel = 'User';
      badgeIcon  = LucideIcons.user;
    }

    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context, '/admin/support/chat',
        arguments: {'rider_id': personId, 'rider_name': personName},
      ).then((_) => _fetchMessages(silent: true)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasUnread
                ? (personType == 'staff' ? Colors.orange.shade200 : Colors.black87.withOpacity(0.2))
                : Colors.grey.shade200,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(color: avatarBg, shape: BoxShape.circle),
            child: Center(child: Text(initials, style: TextStyle(color: avatarFg, fontWeight: FontWeight.bold, fontSize: 16))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(personName, style: TextStyle(
                  fontWeight: hasUnread ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14, color: Colors.black87,
                ))),
                Text(_formatDate(date), style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade500,
                  fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                )),
              ]),
              const SizedBox(height: 5),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(badgeIcon, size: 9, color: personType == 'staff' ? Colors.orange.shade700 : Colors.black54),
                    const SizedBox(width: 3),
                    Text(badgeLabel, style: TextStyle(
                      fontSize: 9, fontWeight: FontWeight.w600,
                      color: personType == 'staff' ? Colors.orange.shade700 : Colors.black54,
                    )),
                  ]),
                ),
                const SizedBox(width: 6),
                if (isSentByMe)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(LucideIcons.cornerUpRight, size: 11, color: Colors.grey.shade400),
                  ),
                Expanded(
                  child: Text(lastMsg['message_text'] ?? '',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: hasUnread ? Colors.black87 : Colors.grey.shade500,
                      fontWeight: hasUnread ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
                if (hasUnread) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: personType == 'staff' ? Colors.orange.shade700 : Colors.black87,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ]),
            ]),
          ),
          const SizedBox(width: 6),
          Icon(LucideIcons.chevronRight, size: 16, color: Colors.grey.shade400),
        ]),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day && date.month == now.month && date.year == now.year) {
      return DateFormat.jm().format(date);
    }
    if (now.difference(date).inDays < 7) return DateFormat.E().format(date);
    return DateFormat('MMM d').format(date);
  }

  Widget _buildEmptyState() {
    final label = _filterTab == 'riders' ? 'rider' :
                  _filterTab == 'staff'  ? 'station staff' :
                  _filterTab == 'unread' ? 'unread' : '';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 400,
          child: Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                child: Icon(LucideIcons.messageCircle, size: 36, color: Colors.grey.shade400),
              ),
              const SizedBox(height: 16),
              Text(
                label.isEmpty ? 'No messages yet' : 'No $label messages',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                'Messages from riders and station staff will appear here',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 400,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(LucideIcons.alertCircle, size: 56, color: Colors.red.shade400),
                const SizedBox(height: 16),
                const Text('Unable to load messages',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _fetchMessages, child: const Text('Retry')),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}
