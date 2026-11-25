import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../core/demo/demo_data.dart';
import '../../core/demo/demo_session.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/message.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/message_repository.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/user_avatar.dart';

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({
    super.key,
    required this.conversationId,
    this.otherUserId,
  });

  final String conversationId;
  final String? otherUserId;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  List<ChatMessage> _messages = [];
  bool _loading = true;
  RealtimeChannel? _channel;

  String get _myId {
    final supabase = ref.read(currentUserProvider)?.id;
    if (supabase != null) return supabase;
    return ref.read(demoSessionProvider).profile.id;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      if (!SupabaseConfig.isConfigured) {
        final list = ref
            .read(demoStoreProvider.notifier)
            .messagesFor(widget.conversationId);
        if (mounted) {
          setState(() {
            _messages = list;
            _loading = false;
          });
          _scrollToEnd();
        }
        return;
      }
      final list = await ref
          .read(messageRepositoryProvider)
          .getMessages(widget.conversationId);
      if (mounted) {
        setState(() {
          _messages = list;
          _loading = false;
        });
        _subscribe();
        _scrollToEnd();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _subscribe() {
    _channel = ref.read(messageRepositoryProvider).subscribeMessages(
      conversationId: widget.conversationId,
      onInsert: (msg) {
        if (!mounted) return;
        if (_messages.any((m) => m.id == msg.id)) return;
        setState(() => _messages = [..._messages, msg]);
        _scrollToEnd();
      },
    );
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    if (!SupabaseConfig.isConfigured) {
      final msg = ref.read(demoStoreProvider.notifier).sendMessage(
            conversationId: widget.conversationId,
            senderId: _myId,
            content: text,
          );
      setState(() => _messages = [..._messages, msg]);
      _scrollToEnd();
      return;
    }

    final me = ref.read(currentUserProvider);
    final other = widget.otherUserId;
    if (me == null || other == null || other.isEmpty) return;
    try {
      final msg = await ref.read(messageRepositoryProvider).sendMessage(
            conversationId: widget.conversationId,
            senderId: me.id,
            content: text,
            recipientId: other,
          );
      if (!_messages.any((m) => m.id == msg.id)) {
        setState(() => _messages = [..._messages, msg]);
        _scrollToEnd();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final other = widget.otherUserId == null || widget.otherUserId!.isEmpty
        ? null
        : DemoData.profileById(widget.otherUserId!);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (other != null) ...[
              UserAvatar(url: other.avatarUrl, size: 32),
              const SizedBox(width: 10),
              Text(other.username),
            ] else
              const Text('Chat'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const LoadingView()
                : _messages.isEmpty
                    ? const EmptyState(
                        icon: Icons.chat_bubble_outline,
                        title: 'Say hello',
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(12),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final m = _messages[i];
                          final mine = m.senderId == _myId;
                          return Align(
                            alignment: mine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75,
                              ),
                              decoration: BoxDecoration(
                                color: mine
                                    ? AppColors.accent
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: mine
                                    ? null
                                    : Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    m.content,
                                    style: TextStyle(
                                      color: mine
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    formatChatTime(m.createdAt),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: mine
                                          ? Colors.white70
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          const Divider(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'Message...',
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send, color: AppColors.accent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
