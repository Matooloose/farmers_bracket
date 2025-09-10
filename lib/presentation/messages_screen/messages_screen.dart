import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_bottom_bar.dart';
import '../../widgets/custom_icon_widget.dart';
import './widgets/conversation_card_widget.dart';
import './widgets/empty_messages_widget.dart';
import './widgets/search_bar_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = false;
  List<Map<String, dynamic>> _conversations = [];
  List<Map<String, dynamic>> _filteredConversations = [];
  String? _errorMessage;
  late AnimationController _errorShakeController;
  late Animation<double> _errorShakeAnimation;

  @override
  void initState() {
    super.initState();
    _errorShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _errorShakeAnimation = Tween<double>(begin: 0, end: 24)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_errorShakeController);
    _loadConversations();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
  _searchController.removeListener(_onSearchChanged);
  _searchController.dispose();
  _scrollController.dispose();
  _errorShakeController.dispose();
  super.dispose();
  }

  void _loadConversations() {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    _fetchConversations();
  }

  Future<void> _fetchConversations() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        setState(() {
          _conversations = [];
          _filteredConversations = [];
          _isLoading = false;
          _errorMessage = 'User not logged in.';
        });
        HapticFeedback.heavyImpact();
        _errorShakeController.forward(from: 0);
        return;
      }
      final response = await Supabase.instance.client
          .from('conversations')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false);

      final conversations = List<Map<String, dynamic>>.from(response);
      setState(() {
        _conversations = conversations;
        _filteredConversations = List.from(conversations);
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _conversations = [];
        _filteredConversations = [];
        _isLoading = false;
        _errorMessage = 'Failed to load conversations.';
      });
      HapticFeedback.heavyImpact();
      _errorShakeController.forward(from: 0);
    }
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    HapticFeedback.selectionClick();
    setState(() {
      if (query.isEmpty) {
        _filteredConversations = List.from(_conversations);
      } else {
        _filteredConversations = _conversations.where((conversation) {
          final name = (conversation["name"] as String).toLowerCase();
          final lastMessage =
              (conversation["lastMessage"] as String).toLowerCase();
          final orderContext =
              (conversation["orderContext"] as String).toLowerCase();
          return name.contains(query) ||
              lastMessage.contains(query) ||
              orderContext.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _onRefresh() async {
    HapticFeedback.lightImpact();
    setState(() {
      _isLoading = true;
    });
    await _fetchConversations();
  }

  void _openConversation(Map<String, dynamic> conversation) async {
    HapticFeedback.selectionClick();
    // Mark as read when opening
    setState(() {
      final index =
          _conversations.indexWhere((conv) => conv["id"] == conversation["id"]);
      if (index != -1) {
        _conversations[index]["unreadCount"] = 0;
        _onSearchChanged();
      }
    });
    // Navigate to chat detail screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          conversation: conversation,
        ),
      ),
    );
  }

  void _composeNewMessage() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: EdgeInsets.all(4.w),
          child: Column(
            children: [
              Container(
                width: 12.w,
                height: 0.5.h,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .outline
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                'Start New Conversation',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                semanticsLabel: 'Start New Conversation',
              ),
              SizedBox(height: 3.h),
              SearchBarWidget(
                hintText: 'Search farmers...',
                isActive: true,
              ),
              SizedBox(height: 2.h),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: 5,
                  itemBuilder: (context, index) {
                    final farmers = [
                      "Valley Fresh Farm",
                      "Organic Harvest Co.",
                      "Meadow Brook Farm",
                      "Countryside Produce",
                      "Farm Fresh Direct"
                    ];

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        child: CustomIconWidget(
                          iconName: 'agriculture',
                          color: Theme.of(context).colorScheme.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(farmers[index]),
                      subtitle: const Text('Tap to start conversation'),
                      onTap: () {
                        Navigator.pop(context);
                        // Navigate to chat detail with new farmer
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatDetailScreen(
                              conversation: {
                                "id": DateTime.now().millisecondsSinceEpoch,
                                "name": farmers[index],
                                "avatar": "",
                                "isOnline": true,
                                "isSupport": false,
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Shimmer loading state for conversations
  Widget _buildLoadingState(ThemeData theme, ColorScheme colorScheme) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 16,
                      color: Colors.grey[300],
                    ),
                    SizedBox(height: 8),
                    Container(
                      width: 120,
                      height: 12,
                      color: Colors.grey[200],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          label: 'Messages',
          header: true,
          child: const Text('Messages'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.create),
            onPressed: _composeNewMessage,
            tooltip: 'Compose',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_errorMessage != null)
              AnimatedBuilder(
                animation: _errorShakeController,
                builder: (context, child) {
                  final offset = _errorShakeAnimation.value;
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                    child: Padding(
                      key: ValueKey(_errorMessage),
                      padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                      child: Transform.translate(
                        offset: Offset(offset * (_errorShakeController.status == AnimationStatus.forward ? 1 : 0), 0),
                        child: Semantics(
                          label: 'Error: ${_errorMessage ?? ''}',
                          child: Material(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            child: ListTile(
                              leading: const Icon(Icons.error_outline, color: Colors.red),
                              title: Text(
                                _errorMessage!,
                                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                                semanticsLabel: 'Error: ',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState(theme, colorScheme)
                  : _filteredConversations.isEmpty
                      ? Semantics(
                          label: 'No conversations found',
                          child: EmptyMessagesWidget(),
                        )
                      : RefreshIndicator(
                          onRefresh: _onRefresh,
                          child: ListView.builder(
                            controller: _scrollController,
                            itemCount: _filteredConversations.length,
                            itemBuilder: (context, index) {
                              final conversation = _filteredConversations[index];
                              return Semantics(
                                label: 'Conversation with ${conversation["name"]}',
                                button: true,
                                child: ConversationCardWidget(
                                  conversation: conversation,
                                  onTap: () => _openConversation(conversation),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: 2,
        variant: CustomBottomBarVariant.standard,
      ),
    );
  }
}

// --- Chat Detail Screen (with real-time Supabase integration) ---

class ChatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> conversation;
  const ChatDetailScreen({super.key, required this.conversation});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  late final String conversationId;
  late final bool isSupport;
  late final String conversationName;
  late final String avatarUrl;

  List<Map<String, dynamic>> messages = [];
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    conversationId = widget.conversation["id"].toString();
    isSupport = widget.conversation["isSupport"] ?? false;
    conversationName = widget.conversation["name"] ?? '';
    avatarUrl = widget.conversation["avatar"] ?? '';
    _fetchMessages();
    _setupRealtime();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _fetchMessages() async {
    final response = await Supabase.instance.client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    setState(() {
      messages = List<Map<String, dynamic>>.from(response);
    });

    _scrollToBottom();
  }

  void _setupRealtime() {
    // Supabase Realtime v2 (supabase_flutter >=1.10.0)
    _realtimeChannel = Supabase.instance.client
        .channel('public:messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            setState(() {
              messages.add(Map<String, dynamic>.from(payload.newRecord));
            });
            _scrollToBottom();
          },
        )
        .subscribe();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    await Supabase.instance.client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': 'user', // Replace with actual user id
      'content': text,
      'created_at': DateTime.now().toIso8601String(),
    });

    _messageController.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            avatarUrl.isNotEmpty
                ? CircleAvatar(
                    backgroundImage: NetworkImage(avatarUrl),
                  )
                : CircleAvatar(
                    backgroundColor: colorScheme.primary.withOpacity(0.1),
                    child: CustomIconWidget(
                      iconName: isSupport ? 'support_agent' : 'agriculture',
                      color: colorScheme.primary,
                      size: 20,
                    ),
                  ),
            SizedBox(width: 2.w),
            Text(conversationName),
          ],
        ),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _chatScrollController,
              padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final isMe = msg['sender_id'] == 'user'; // Replace with user id check

                return Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: EdgeInsets.symmetric(vertical: 0.5.h),
                    padding: EdgeInsets.symmetric(
                        vertical: 1.2.h, horizontal: 3.w),
                    decoration: BoxDecoration(
                      color: isMe
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      msg['content'] ?? '',
                      style: TextStyle(
                        color: isMe
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Divider(height: 1),
          Padding(
            padding: EdgeInsets.only(
                left: 4.w, right: 4.w, bottom: MediaQuery.of(context).viewInsets.bottom + 1.h, top: 1.h),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark
                          ? colorScheme.surfaceContainerHighest
                          : colorScheme.surface,
                      contentPadding: EdgeInsets.symmetric(
                          vertical: 1.5.h, horizontal: 3.w),
                    ),
                  ),
                ),
                SizedBox(width: 2.w),
                IconButton(
                  icon: Icon(Icons.send, color: colorScheme.primary),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}