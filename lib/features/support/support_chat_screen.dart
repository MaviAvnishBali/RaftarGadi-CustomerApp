import 'dart:async';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repositories/repositories.dart';
import 'package:shared_models/shared_models.dart';

class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({this.bookingId, super.key});

  final String? bookingId;

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  SupportTicket? _ticket;
  List<SupportMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  StreamSubscription<Map<String, dynamic>>? _socketSub;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _initSession();
  }

  @override
  void dispose() {
    _socketSub?.cancel();
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initSession() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final repo = ref.read(supportRepositoryProvider);
    final result = await repo.getOrCreateSession(
      bookingId: widget.bookingId,
      subject: widget.bookingId != null
          ? 'Help with Booking #${widget.bookingId!.length > 6 ? widget.bookingId!.substring(0, 6).toUpperCase() : widget.bookingId}'
          : 'General Customer Support',
    );

    if (!mounted) return;

    result.match(
      (err) {
        setState(() {
          _isLoading = false;
          _errorMessage = err.message;
        });
      },
      (ticket) {
        setState(() {
          _ticket = ticket;
          _messages = List.from(ticket.messages);
          _isLoading = false;
        });

        _setupSocketAndPolling(ticket.id);
        _scrollToBottom();
      },
    );
  }

  void _setupSocketAndPolling(String ticketId) {
    final socket = ref.read(socketServiceProvider);
    socket.connect(token: ref.read(apiClientProvider).authToken);
    socket.joinSupportTicket(ticketId);

    _socketSub = socket.watchSupportMessages(ticketId).listen((data) {
      if (!mounted) return;
      try {
        final newMsg = SupportMessage.fromJson(data);
        if (!_messages.any((m) => m.id == newMsg.id)) {
          setState(() {
            _messages.add(newMsg);
          });
          _scrollToBottom();
        }
      } catch (e) {
        debugPrint('[SupportChat] Error parsing incoming socket message: $e');
      }
    });

    // 5-second polling fallback to guarantee message synchronization
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _refreshMessages(ticketId));
  }

  Future<void> _refreshMessages(String ticketId) async {
    final repo = ref.read(supportRepositoryProvider);
    final result = await repo.getMessages(ticketId);
    if (!mounted) return;

    result.match(
      (_) {},
      (msgs) {
        if (msgs.length != _messages.length) {
          setState(() {
            _messages = msgs;
          });
          _scrollToBottom();
        }
      },
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _ticket == null || _isSending) return;

    _messageController.clear();
    setState(() => _isSending = true);

    final repo = ref.read(supportRepositoryProvider);
    final result = await repo.sendMessage(_ticket!.id, text);

    if (!mounted) return;
    setState(() => _isSending = false);

    result.match(
      (err) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: ${err.message}'),
            backgroundColor: RaftarColors.error,
          ),
        );
      },
      (msg) {
        if (!_messages.any((m) => m.id == msg.id)) {
          setState(() {
            _messages.add(msg);
          });
          _scrollToBottom();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RaftarColors.surfaceMuted,
      appBar: AppBar(
        backgroundColor: RaftarColors.navy,
        titleTextStyle: RaftarTheme.navyTitleStyle,
        systemOverlayStyle: RaftarTheme.navyOverlayStyle,
        foregroundColor: RaftarColors.white,
        elevation: 1,
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: RaftarColors.primary.withValues(alpha: 0.3),
                  child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 22),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: RaftarColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: RaftarColors.navy, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: RaftarSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Raftar Support Desk',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    _ticket?.assignedName != null
                        ? '${_ticket!.assignedName} • Support Executive'
                        : 'Live Support • Avg reply < 2m',
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () {
              if (_ticket != null) {
                _refreshMessages(_ticket!.id);
              } else {
                _initSession();
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: RaftarColors.primary),
                  SizedBox(height: RaftarSpacing.md),
                  Text(
                    'Connecting to Raftar Live Support...',
                    style: TextStyle(color: RaftarColors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(RaftarSpacing.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: RaftarColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.support_agent_rounded,
                            color: RaftarColors.primary,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: RaftarSpacing.lg),
                        Text(
                          'Unable to Connect to Support',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: RaftarColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: RaftarSpacing.sm),
                        Text(
                          'Our support team is just a tap away. Please check your internet connection and try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: RaftarColors.textSecondary,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: RaftarSpacing.xl),
                        SizedBox(
                          width: 220,
                          child: ElevatedButton.icon(
                            onPressed: _initSession,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: RaftarColors.primary,
                              foregroundColor: RaftarColors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            label: const Text(
                              'Try Again',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    // Linked Booking Banner (if present)
                    if (_ticket?.bookingId != null || widget.bookingId != null)
                      _buildLinkedBookingPill(_ticket?.bookingId ?? widget.bookingId!),

                    // Chat messages list
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: RaftarSpacing.md,
                          vertical: RaftarSpacing.md,
                        ),
                        itemCount: _messages.length + 1, // +1 for intro banner
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _buildIntroSecurityCard();
                          }
                          final msg = _messages[index - 1];
                          return _buildMessageBubble(msg);
                        },
                      ),
                    ),

                    // Bottom message input area
                    _buildInputBar(),
                  ],
                ),
    );
  }

  Widget _buildLinkedBookingPill(String bookingId) {
    final displayId = bookingId.length > 8 ? bookingId.substring(0, 8).toUpperCase() : bookingId;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: RaftarSpacing.md, vertical: 8),
      decoration: BoxDecoration(
        color: RaftarColors.primary.withValues(alpha: 0.15),
        border: Border(
          bottom: BorderSide(color: RaftarColors.primary.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_shipping_rounded, size: 18, color: RaftarColors.primary),
          const SizedBox(width: RaftarSpacing.sm),
          Expanded(
            child: Text(
              'Linked to Order #$displayId',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: RaftarColors.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: RaftarColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Order Context Active',
              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroSecurityCard() {
    return Padding(
      padding: const EdgeInsets.only(bottom: RaftarSpacing.md),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: RaftarSpacing.md, vertical: RaftarSpacing.sm),
          decoration: BoxDecoration(
            color: RaftarColors.surface,
            borderRadius: BorderRadius.circular(RaftarRadii.md),
            border: Border.all(color: RaftarColors.border),
          ),
          child: Column(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: RaftarColors.textSecondary),
              SizedBox(height: 4),
              Text(
                'This chat is directly connected with Raftar Gaddi Customer Support.\nAll messages are encrypted and reviewed by our human operations team.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: RaftarColors.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(SupportMessage msg) {
    if (msg.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: RaftarColors.border,
              borderRadius: BorderRadius.circular(RaftarRadii.pill),
            ),
            child: Text(
              msg.message,
              style: TextStyle(color: RaftarColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
        ),
      );
    }

    final isCustomer = msg.isCustomer;
    final timeStr =
        '${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isCustomer ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isCustomer) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: RaftarColors.primary,
              child: const Icon(Icons.support_agent_rounded, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isCustomer ? RaftarColors.primary : RaftarColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(RaftarRadii.lg),
                  topRight: const Radius.circular(RaftarRadii.lg),
                  bottomLeft: Radius.circular(isCustomer ? RaftarRadii.lg : 2),
                  bottomRight: Radius.circular(isCustomer ? 2 : RaftarRadii.lg),
                ),
                border: isCustomer ? null : Border.all(color: RaftarColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    isCustomer ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isCustomer)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        msg.senderName ?? 'Support Executive',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: RaftarColors.primary,
                        ),
                      ),
                    ),
                  Text(
                    msg.message,
                    style: TextStyle(
                      fontSize: 14,
                      color: isCustomer ? Colors.white : RaftarColors.white,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: isCustomer ? Colors.white70 : Colors.black45,
                        ),
                      ),
                      if (isCustomer) ...[
                        const SizedBox(width: 4),
                        Icon(
                          msg.isRead ? Icons.done_all_rounded : Icons.check_rounded,
                          size: 13,
                          color: msg.isRead ? RaftarColors.primary : Colors.white70,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isCustomer) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    final isResolved = _ticket?.isResolved ?? false;

    if (isResolved) {
      return Container(
        padding: const EdgeInsets.all(RaftarSpacing.md),
        color: RaftarColors.surface,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline_rounded, color: RaftarColors.primary, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'This support session was marked as resolved.',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: RaftarColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: RaftarSpacing.sm),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    if (_ticket != null) {
                      _ticket = SupportTicket(
                        id: _ticket!.id,
                        userId: _ticket!.userId,
                        bookingId: _ticket!.bookingId,
                        subject: _ticket!.subject,
                        status: 'IN_PROGRESS',
                        priority: _ticket!.priority,
                        createdAt: _ticket!.createdAt,
                        updatedAt: DateTime.now(),
                        messages: _ticket!.messages,
                      );
                    }
                  });
                },
                icon: const Icon(Icons.replay_rounded, size: 16),
                label: const Text('Reopen & Ask Follow-up Question'),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: RaftarSpacing.md, vertical: 8),
      decoration: BoxDecoration(
        color: RaftarColors.surface,
        border: Border(top: BorderSide(color: RaftarColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: RaftarColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(RaftarRadii.pill),
                  border: Border.all(color: RaftarColors.border),
                ),
                padding: const EdgeInsets.symmetric(horizontal: RaftarSpacing.md),
                child: TextField(
                  controller: _messageController,
                  style: TextStyle(fontSize: 14, color: RaftarColors.textPrimary),
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: InputDecoration(
                    hintText: 'Type your message for support...',
                    hintStyle: TextStyle(fontSize: 13, color: RaftarColors.textSecondary),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: RaftarSpacing.sm),
            Container(
              decoration: const BoxDecoration(
                color: RaftarColors.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                onPressed: _isSending ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
