import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/message.dart';
import '../../widgets/attendant_bottom_nav.dart';

const _orange = Color(0xFFFF6F00);
const _orangeSurface = Color(0xFFFFF3E0);
const _black = Color(0xFF1A1A1A);
const _grey = Color(0xFF757575);

class AttendantMessagesScreen extends StatefulWidget {
  const AttendantMessagesScreen({super.key});

  @override
  State<AttendantMessagesScreen> createState() =>
      _AttendantMessagesScreenState();
}

class _AttendantMessagesScreenState
    extends State<AttendantMessagesScreen> {
  List<Message> _messages = [];
  List<dynamic> _rawMessages = [];
  final TextEditingController _textController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _fetchMessages(silent: true),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final authProvider =
          Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token != null) {
        final data = await ApiService.getSupportMessages(token);
        if (mounted) {
          _rawMessages = data;
          final msgs = data.map<Message>((m) {
            final isUser =
                _sameId(m['sender_id'], authProvider.user?.userId);
            return Message(
              id: m['message_id'],
              text: m['message_text'],
              sender: isUser ? 'user' : 'admin',
              timestamp: DateTime.parse(m['created_at']),
              type: m['message_type'] ?? 'text',
            );
          }).toList();

          if (msgs.length != _messages.length) {
            setState(() => _messages = msgs);
            _scrollToBottom();
            for (var m in data) {
              if (m['status'] == 'sent' &&
                  _sameId(m['receiver_id'], authProvider.user?.userId)) {
                ApiService.markMessageAsRead(token, m['message_id']);
              }
            }
          }
        }
      }
    } catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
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

  int? _findAdminId() {
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).user?.userId;
    if (currentUserId == null) return null;
    for (final m in _rawMessages) {
      final senderId = _asInt(m['sender_id']);
      if (senderId != null && senderId != currentUserId) return senderId;
    }
    return null;
  }

  int? _findAdminIdFromRole(Map<String, dynamic> user) {
    final name = (user['role_name'] ?? user['role'] ?? '').toString().toLowerCase();
    if (name.contains('admin') || name.contains('manager') || name.contains('support')) {
      final id = user['user_id'] ?? user['id'];
      return id is int ? id : int.tryParse(id?.toString() ?? '');
    }
    return null;
  }

  Future<void> _handleSend() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    try {
      final token =
          Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) {
        final Map<String, dynamic> payload = {
          'message_text': text,
          'message_type': 'Support',
        };
        int? adminId = _findAdminId();
        if (adminId == null) {
          try {
            final users = await ApiService.getUsers(token);
            for (final u in users) {
              adminId = _findAdminIdFromRole(u);
              if (adminId != null) break;
            }
          } catch (_) {}
        }
        if (adminId != null) payload['receiver_id'] = adminId;
        await ApiService.sendSupportMessage(token, payload);
        _fetchMessages(silent: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to send: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              bottom: 16,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Title
                const Text(
                  'Messages',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          // ── Messages ─────────────────────────────────────────────────
          Expanded(
            child: _isLoading && _messages.isEmpty
                ? const Center(
                    child:
                        CircularProgressIndicator(color: _orange))
                : _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: const BoxDecoration(
                                  color: _orangeSurface,
                                  shape: BoxShape.circle),
                              child: const Icon(
                                  LucideIcons.messageCircle,
                                  size: 36,
                                  color: _orange),
                            ),
                            const SizedBox(height: 16),
                            const Text('No messages yet',
                                style: TextStyle(
                                    color: _grey,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            const Text(
                                'Send a message to support below',
                                style: TextStyle(
                                    color: _grey, fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) =>
                            _buildBubble(_messages[i]),
                      ),
          ),

          // ── Input bar ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                  top: BorderSide(
                      color: Colors.grey.shade200)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.grey.shade200),
                    ),
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(
                          color: _black, fontSize: 14),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Type a message...',
                        hintStyle:
                            TextStyle(color: _grey, fontSize: 13),
                      ),
                      onSubmitted: (_) => _handleSend(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _handleSend,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: _orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(LucideIcons.send,
                        color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          const AttendantBottomNav(active: 'messages'),
    );
  }

  Widget _buildBubble(Message msg) {
    final isUser = msg.sender == 'user';
    return Align(
      alignment:
          isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? _orange : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: isUser
                  ? _orange.withOpacity(0.25)
                  : Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'Support Team',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _orange,
                  ),
                ),
              ),
            Text(
              msg.text,
              style: TextStyle(
                color: isUser ? Colors.white : _black,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                DateFormat.jm().format(msg.timestamp),
                style: TextStyle(
                  fontSize: 10,
                  color: isUser
                      ? Colors.white.withOpacity(0.7)
                      : _grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
