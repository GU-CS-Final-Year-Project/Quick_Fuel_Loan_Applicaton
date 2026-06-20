import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../models/message.dart';

class AdminRiderChat extends StatefulWidget {
  const AdminRiderChat({super.key});

  @override
  State<AdminRiderChat> createState() => _AdminRiderChatState();
}

class _AdminRiderChatState extends State<AdminRiderChat> {
  List<Message> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _pollingTimer;
  int? _riderId;
  String? _riderName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && _riderId == null) {
      _riderId = args['rider_id'];
      _riderName = args['rider_name'];
      _loadCachedMessages();
      _pollingTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _fetchMessages(silent: true),
      );
    }
  }

  void _loadCachedMessages() {
    if (_riderId == null) return;
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    final cached = dataCache.supportMessages;
    if (cached.isNotEmpty) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final List<Message> msgs = cached
          .where((m) =>
              _sameId(m['sender_id'], _riderId) ||
              _sameId(m['receiver_id'], _riderId))
          .map<Message>((m) {
        final isMe = _sameId(m['sender_id'], authProvider.user?.userId);
        return Message(
          id: m['message_id'],
          text: m['message_text'],
          sender: isMe ? 'user' : 'admin',
          timestamp: DateTime.parse(m['created_at']),
          type: 'text',
        );
      }).toList();
      setState(() { _messages = msgs; });
    }
    _fetchMessages();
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

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    if (_riderId == null) return;
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token != null) {
        final data = await ApiService.getAdminSupportMessages(token);
        if (mounted) {
          final List<Message> msgs = data
              .where((m) =>
                  _sameId(m['sender_id'], _riderId) ||
                  _sameId(m['receiver_id'], _riderId))
              .map<Message>((m) {
            final isMe = _sameId(m['sender_id'], authProvider.user?.userId);
            return Message(
              id: m['message_id'],
              text: m['message_text'],
              sender: isMe ? 'user' : 'admin',
              timestamp: DateTime.parse(m['created_at']),
              type: 'text',
            );
          }).toList();

          if (msgs.length != _messages.length) {
            setState(() => _messages = msgs);
            _scrollToBottom();
            for (var m in data) {
              if (m['status'] == 'sent' &&
                  _sameId(m['receiver_id'], authProvider.user?.userId) &&
                  _sameId(m['sender_id'], _riderId)) {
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

  Future<void> _handleSend() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _riderId == null) return;
    _textController.clear();
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) {
        await ApiService.sendSupportMessage(token, {
          'receiver_id': _riderId,
          'message_text': text,
          'message_type': 'Support',
        });
        _fetchMessages(silent: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to send: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = (_riderName ?? 'R')
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0] : '')
        .join()
        .toUpperCase();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      // ── AppBar ──────────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black87),
          onPressed: () => Navigator.pushReplacementNamed(context, '/admin/dashboard'),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _riderName ?? 'Rider',
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Support Chat',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: Colors.grey.shade200),
        ),
      ),

      // ── Body ────────────────────────────────────────────────────────
      body: Column(
        children: [
          // Messages
          Expanded(
            child: _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(LucideIcons.messageCircle,
                                  size: 32, color: Colors.grey.shade400),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No messages yet',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Start the conversation',
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) => _buildBubble(_messages[i]),
                      ),
          ),

          // ── Input bar ──────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 12,
              top: 10,
              bottom: MediaQuery.of(context).padding.bottom + 10,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: TextField(
                      controller: _textController,
                      style: const TextStyle(
                          color: Colors.black87, fontSize: 14),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                            color: Colors.grey.shade400, fontSize: 13),
                      ),
                      onSubmitted: (_) => _handleSend(),
                      textInputAction: TextInputAction.send,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _handleSend,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Colors.black87,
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
    );
  }

  Widget _buildBubble(Message msg) {
    final isMe = msg.sender == 'user';
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? Colors.black87 : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isMe ? 0.12 : 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  _riderName ?? 'Rider',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
            Text(
              msg.text,
              style: TextStyle(
                color: isMe ? Colors.white : Colors.black87,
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
                  color: isMe
                      ? Colors.white.withOpacity(0.6)
                      : Colors.grey.shade400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
