part of '../../../main.dart';

class DemoChat {
  final String name, role;
  String lastMessage, time;
  int unread;
  final Color avatarColor;
  final bool isOnline;
  final String? conversationId;
  final String? otherUserId;
  final String? avatarUrl;
  DateTime? lastMessageAt;
  final List<ChatMessage> messages = [];
  DemoChat(
    this.name,
    this.role,
    this.lastMessage,
    this.time,
    this.unread,
    this.avatarColor, {
    this.isOnline = false,
    this.conversationId,
    this.otherUserId,
    this.avatarUrl,
    this.lastMessageAt,
  });
}

class ChatMessage {
  String text;
  final String time;
  final bool mine;
  final String? id;
  final DateTime? createdAt;
  bool delivered;
  bool read;
  bool deletedForEveryone;
  String? replyTo;
  final String? attachmentUrl;
  final String? attachmentType;
  final String? attachmentName;
  ChatMessage(
    this.text,
    this.time,
    this.mine, {
    this.delivered = false,
    this.read = false,
    this.deletedForEveryone = false,
    this.replyTo,
    this.id,
    this.createdAt,
    this.attachmentUrl,
    this.attachmentType,
    this.attachmentName,
  });
}

Future<bool> _canMessageUser(String targetUserId) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null || targetUserId.isEmpty || targetUserId == user.id) {
    return false;
  }
  final result = await Supabase.instance.client.rpc(
    'can_message_user',
    params: {'p_target_user_id': targetUserId},
  );
  return result == true;
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  String query = '';
  bool loading = false;
  String? loadError;
  List<DemoChat> liveChats = [];
  final List<DemoChat> demoChats = <DemoChat>[];

  bool get _hasLiveSession =>
      SupabaseConfig.isConfigured &&
      Supabase.instance.client.auth.currentUser != null;
  List<DemoChat> get chats => _hasLiveSession ? liveChats : <DemoChat>[];

  @override
  void initState() {
    super.initState();
    if (_hasLiveSession) _loadLiveChats();
  }

  Future<void> _loadLiveChats() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final memberships = await client
          .from('conversation_members')
          .select('conversation_id')
          .eq('user_id', user.id);
      final loaded = <DemoChat>[];
      for (final membership in memberships) {
        final conversationId = membership['conversation_id'] as String;
        try {
          await client.rpc(
            'mark_conversation_messages_delivered',
            params: {'p_conversation_id': conversationId},
          );
        } catch (e) {
          debugPrint('Delivered receipt update failed: $e');
        }
        final members = await client
            .from('conversation_members')
            .select(
              'user_id, profiles(full_name,headline,institution,last_seen_at,avatar_url)',
            )
            .eq('conversation_id', conversationId);
        final other = members.firstWhere(
          (m) => m['user_id'] != user.id,
          orElse: () => <String, dynamic>{},
        );
        if (other.isEmpty) continue;
        final profile = other['profiles'] as Map<String, dynamic>? ?? {};
        final name = (profile['full_name'] as String?)?.trim();
        final role = [
          (profile['headline'] as String?)?.trim() ?? '',
          (profile['institution'] as String?)?.trim() ?? '',
        ].where((v) => v.isNotEmpty).join(' • ');
        final messageRows = await client
            .from('messages')
            .select('body,created_at,sender_id,attachment_type,attachment_name')
            .eq('conversation_id', conversationId)
            .order('created_at', ascending: false)
            .limit(1);
        final last = messageRows.isEmpty ? null : messageRows.first;
        final lastText = last == null
            ? 'नई बातचीत शुरू करें'
            : (last['attachment_type'] == 'audio'
                ? '🎤 Voice message'
                : (last['attachment_type'] != null
                    ? '📎 ${last['attachment_name'] ?? 'Attachment'}'
                    : (last['body'] as String? ?? '')));
        final lastCreatedAt =
            DateTime.tryParse(last?['created_at']?.toString() ?? '')?.toLocal();
        final time =
            last == null ? '' : _chatTime(last['created_at'] as String?);
        final lastSeen =
            DateTime.tryParse(profile['last_seen_at']?.toString() ?? '')
                ?.toUtc();
        final online = lastSeen != null &&
            DateTime.now().toUtc().difference(lastSeen).inSeconds <= 65;

        int unreadCount = 0;
        try {
          final unreadRows = await client
              .from('messages')
              .select('id')
              .eq('conversation_id', conversationId)
              .neq('sender_id', user.id)
              .isFilter('read_at', null);
          unreadCount = (unreadRows as List).length;
        } catch (_) {}

        loaded.add(
          DemoChat(
            name?.isNotEmpty == true ? name! : 'Sanskrit Network Member',
            role.isEmpty ? 'सदस्य' : role,
            lastText,
            time,
            unreadCount,
            const Color(0xFF315A86),
            isOnline: online,
            conversationId: conversationId,
            otherUserId: other['user_id'] as String?,
            avatarUrl: profile['avatar_url']?.toString(),
            lastMessageAt: lastCreatedAt,
          ),
        );
      }
      loaded.sort(
        (a, b) => (b.lastMessageAt ?? DateTime(1970))
            .compareTo(a.lastMessageAt ?? DateTime(1970)),
      );
      if (mounted) {
        setState(() {
          liveChats = loaded;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          loadError = e.toString();
        });
      }
    }
  }

  String _chatTime(String? value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return TimeOfDay.fromDateTime(date).format(context);
    }
    return '${date.day}/${date.month}';
  }

  Future<void> _startNewChat() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await client
          .from('profiles')
          .select('user_id,full_name,headline,institution,avatar_url')
          .neq('user_id', user.id)
          .order('full_name');
      if (!mounted) return;
      if (rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('अभी कोई अन्य registered member उपलब्ध नहीं है।'),
          ),
        );
        return;
      }
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .7,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'नई बातचीत शुरू करें',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final row = rows[i] as Map<String, dynamic>;
                      final name = (row['full_name'] as String?)?.trim();
                      final subtitle = [
                        (row['headline'] as String?)?.trim() ?? '',
                        (row['institution'] as String?)?.trim() ?? '',
                      ].where((v) => v.isNotEmpty).join(' • ');
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: navy,
                          backgroundImage:
                              (row['avatar_url']?.toString().isNotEmpty == true)
                                  ? CachedNetworkImageProvider(
                                      row['avatar_url'].toString(),
                                    )
                                  : null,
                          child: (row['avatar_url']?.toString().isNotEmpty ==
                                  true)
                              ? null
                              : Text(
                                  (name?.isNotEmpty == true ? name![0] : 'S'),
                                  style: const TextStyle(color: Colors.white),
                                ),
                        ),
                        title: Text(
                            name?.isNotEmpty == true ? name! : 'Member'),
                        subtitle: Text(
                          subtitle.isEmpty
                              ? 'Sanskrit Network member'
                              : subtitle,
                        ),
                        onTap: () => Navigator.pop(sheetContext, row),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      final otherId = selected['user_id'] as String;
      final canMessage = await _canMessageUser(otherId);
      if (!canMessage) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'इस सदस्य की Message Privacy के अनुसार आप अभी संदेश नहीं भेज सकते।',
              ),
            ),
          );
        }
        return;
      }
      for (final chat in liveChats) {
        if (chat.otherUserId == otherId && chat.conversationId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SupabaseChatScreen(chat: chat)),
          ).then((_) => _loadLiveChats());
          return;
        }
      }
      final created = await client
          .from('conversations')
          .insert({'created_by': user.id})
          .select('id')
          .single();
      final conversationId = created['id'] as String;
      await client.from('conversation_members').insert([
        {'conversation_id': conversationId, 'user_id': user.id},
        {'conversation_id': conversationId, 'user_id': otherId},
      ]);
      final profile = selected;
      final name = (profile['full_name'] as String?)?.trim();
      final role = [
        (profile['headline'] as String?)?.trim() ?? '',
        (profile['institution'] as String?)?.trim() ?? '',
      ].where((v) => v.isNotEmpty).join(' • ');
      final chat = DemoChat(
        name?.isNotEmpty == true ? name! : 'Member',
        role.isEmpty ? 'सदस्य' : role,
        'नई बातचीत शुरू करें',
        '',
        0,
        const Color(0xFF315A86),
        conversationId: conversationId,
        otherUserId: otherId,
        avatarUrl: profile['avatar_url']?.toString(),
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SupabaseChatScreen(chat: chat)),
      ).then((_) => _loadLiveChats());
      await _loadLiveChats();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('नई बातचीत शुरू नहीं हो सकी: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = chats
        .where(
          (c) => '${c.name} ${c.role}'
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
    final unreadTotal = chats.fold<int>(0, (sum, c) => sum + c.unread);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: tr('Back'),
          onPressed: () => handleTabBackNavigation(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const LocalizedText(
          'सन्देशाः',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_hasLiveSession)
            IconButton(
              tooltip: 'Refresh',
              onPressed: _loadLiveChats,
              icon: const Icon(Icons.refresh),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: gold.withOpacity(.25),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: LocalizedText(
                  '$unreadTotal unread',
                  style: const TextStyle(
                    color: navy,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _hasLiveSession
          ? FloatingActionButton(
              onPressed: _startNewChat,
              backgroundColor: navy,
              child: const Icon(Icons.edit, color: gold),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 6, 15, 12),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: tr('बातचीत या व्यक्ति खोजें...'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 9),
            child: Row(
              children: [
                const Expanded(
                  child: LocalizedText(
                    'हाल की बातचीत',
                    style: TextStyle(
                      color: navy,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                LocalizedText(
                  '${visible.length} chats',
                  style: const TextStyle(color: Colors.black45, fontSize: 12),
                ),
              ],
            ),
          ),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (loadError != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                'Messages load nahi ho paaye: $loadError',
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: LocalizedText(
                      _hasLiveSession
                          ? (loading
                              ? 'बातचीत लोड हो रही है...'
                              : 'अभी कोई बातचीत नहीं है। नई बातचीत शुरू करें।')
                          : 'कोई बातचीत नहीं मिली।',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 76),
                    itemBuilder: (context, index) {
                      final chat = visible[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 5,
                        ),
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: chat.avatarColor,
                              backgroundImage: chat.avatarUrl != null &&
                                      chat.avatarUrl!.isNotEmpty
                                  ? CachedNetworkImageProvider(chat.avatarUrl!)
                                  : null,
                              child: chat.avatarUrl == null ||
                                      chat.avatarUrl!.isEmpty
                                  ? Text(
                                      chat.name.isEmpty
                                          ? '?'
                                          : chat.name.substring(0, 1),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                            if (chat.isOnline)
                              Positioned(
                                right: -1,
                                bottom: -1,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(
                          chat.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            chat.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              chat.time,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.black45,
                              ),
                            ),
                            if (chat.unread > 0)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: blue,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${chat.unread}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        onTap: () {
                          if (chat.conversationId != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SupabaseChatScreen(chat: chat),
                              ),
                            ).then((_) => _loadLiveChats());
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'यह conversation live database से जुड़ी नहीं है।',
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

Future<bool> _hasAcceptedConnection(
  String firstUserId,
  String secondUserId,
) async {
  if (firstUserId.isEmpty ||
      secondUserId.isEmpty ||
      firstUserId == secondUserId) {
    return false;
  }
  final rows = await Supabase.instance.client
      .from('connections')
      .select('id')
      .eq('status', 'accepted')
      .or(
        'and(requester_id.eq.$firstUserId,receiver_id.eq.$secondUserId),and(requester_id.eq.$secondUserId,receiver_id.eq.$firstUserId)',
      )
      .limit(1);
  return rows.isNotEmpty;
}

class SupabaseChatScreen extends StatefulWidget {
  final DemoChat chat;
  const SupabaseChatScreen({super.key, required this.chat});
  @override
  State<SupabaseChatScreen> createState() => _SupabaseChatScreenState();
}

class _SupabaseChatScreenState extends State<SupabaseChatScreen> {
  static const int _maxVoiceSeconds = 180;
  final controller = TextEditingController();
  final scrollController = ScrollController();
  final List<ChatMessage> messages = [];
  RealtimeChannel? channel;
  bool loading = true;
  bool _connectionAllowed = false;
  bool sending = false;
  bool _otherOnline = false;
  Timer? _presenceTimer;
  Timer? _voiceMaxTimer;
  String? error;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecordingVoice = false;
  String? _recordingPath;
  String? _playingMessageId;
  PlatformFile? _pendingAttachment;
  String? _pendingAttachmentType;

  SupabaseClient get _client => Supabase.instance.client;
  String get _conversationId => widget.chat.conversationId!;

  @override
  void initState() {
    super.initState();
    _authorizeChatAndStart();
  }

  Future<void> _authorizeChatAndStart() async {
    final uid = _client.auth.currentUser?.id;
    final other = widget.chat.otherUserId;
    try {
      if (uid == null || other == null || !await _canMessageUser(other)) {
        if (mounted) {
          setState(() {
            _connectionAllowed = false;
            loading = false;
            error = 'इस सदस्य की Message Privacy के अनुसार Chat उपलब्ध नहीं है।';
          });
        }
        return;
      }
      if (!mounted) return;
      setState(() => _connectionAllowed = true);
      _loadMessages();
      _refreshOtherPresence();
      _presenceTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        _sendPresenceHeartbeat();
        _refreshOtherPresence();
      });
      _sendPresenceHeartbeat();
      channel = _client.channel('chat-$_conversationId')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: _conversationId,
          ),
          callback: (payload) {
            unawaited(_addRow(payload.newRecord));
            if (payload.newRecord['sender_id']?.toString() !=
                _client.auth.currentUser?.id) {
              _markIncomingDeliveredAndRead();
            }
          },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: _conversationId,
          ),
          callback: (payload) => _updateReceipt(payload.newRecord),
        )
        ..subscribe();
    } catch (e) {
      if (mounted) {
        setState(() {
          _connectionAllowed = false;
          loading = false;
          error = 'Connection verify nahi ho saka: $e';
        });
      }
    }
  }

  Future<void> _sendPresenceHeartbeat() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) return;
    try {
      await _client.from('profiles').update({
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', id);
    } catch (_) {}
  }

  Future<void> _refreshOtherPresence() async {
    final id = widget.chat.otherUserId;
    if (id == null || id.isEmpty) return;
    try {
      final row = await _client
          .from('profiles')
          .select('last_seen_at')
          .eq('user_id', id)
          .maybeSingle();
      final seen =
          DateTime.tryParse(row?['last_seen_at']?.toString() ?? '')?.toUtc();
      final online = seen != null &&
          DateTime.now().toUtc().difference(seen).inSeconds <= 65;
      if (mounted && online != _otherOnline) {
        setState(() => _otherOnline = online);
      }
    } catch (_) {}
  }

  Future<void> _addRow(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null) return;
    final index = messages.indexWhere((m) => m.id == id);
    final senderId = row['sender_id']?.toString();
    final currentId = _client.auth.currentUser?.id;
    final created =
        DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal();
    final deliveredAt = row['delivered_at']?.toString();
    final readAt = row['read_at']?.toString();
    final storagePath = row['attachment_url']?.toString();
    String? playableUrl;
    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        playableUrl = await _client.storage
            .from('chat-media')
            .createSignedUrl(storagePath, 3600);
      } catch (e) {
        debugPrint('Chat attachment URL error: $e');
      }
    }
    if (!mounted) return;
    final message = ChatMessage(
      row['body']?.toString() ?? '',
      created == null ? '' : TimeOfDay.fromDateTime(created).format(context),
      senderId == currentId,
      id: id,
      createdAt: created,
      delivered: deliveredAt != null,
      read: readAt != null,
      attachmentUrl: playableUrl,
      attachmentType: row['attachment_type']?.toString(),
      attachmentName: row['attachment_name']?.toString(),
      deletedForEveryone: row['body']?.toString() == 'यह संदेश हटा दिया गया',
    );
    setState(() {
      if (index >= 0) {
        messages[index].delivered = message.delivered;
        messages[index].read = message.read;
      } else {
        messages.add(message);
      }
      messages.sort(
        (a, b) => (a.createdAt ?? DateTime(2000))
            .compareTo(b.createdAt ?? DateTime(2000)),
      );
      if (messages.isNotEmpty) {
        widget.chat.lastMessage = messages.last.attachmentType == 'audio'
            ? '🎤 Voice message'
            : messages.last.attachmentType != null
                ? '📎 ${messages.last.attachmentName ?? 'Attachment'}'
                : messages.last.text;
        widget.chat.time = messages.last.time;
        widget.chat.lastMessageAt = messages.last.createdAt;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _updateReceipt(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null || !mounted) return;
    final index = messages.indexWhere((m) => m.id == id);
    if (index < 0) return;
    setState(() {
      messages[index].delivered = row['delivered_at'] != null;
      messages[index].read = row['read_at'] != null;
      if (row['body'] != null) {
        messages[index].text = row['body'].toString();
        messages[index].deletedForEveryone =
            row['body'].toString() == 'यह संदेश हटा दिया गया';
      }
    });
  }

  Future<void> _loadMessages() async {
    try {
      final rows = await _client
          .from('messages')
          .select(
            'id,body,sender_id,created_at,delivered_at,read_at,attachment_url,attachment_type,attachment_name',
          )
          .eq('conversation_id', _conversationId)
          .order('created_at');
      for (final row in rows) {
        await _addRow(Map<String, dynamic>.from(row));
      }
      if (mounted) {
        setState(() {
          loading = false;
          error = null;
        });
      }
      await _markIncomingDeliveredAndRead();
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = e.toString();
        });
      }
    }
  }

  Future<void> _markIncomingDeliveredAndRead() async {
    try {
      await _client.rpc(
        'mark_conversation_messages_read',
        params: {'p_conversation_id': _conversationId},
      );
    } catch (e) {
      debugPrint('Message receipt update failed: $e');
    }
  }

  Future<void> _editSupabaseMessage(ChatMessage message) async {
    if (!message.mine ||
        message.deletedForEveryone ||
        message.id == null ||
        message.attachmentType != null) {
      return;
    }
    final editController = TextEditingController(text: message.text);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Edit message'),
        content: TextField(
          controller: editController,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, editController.text.trim()),
            child: const LocalizedText('Save'),
          ),
        ],
      ),
    );
    editController.dispose();
    if (updated == null || updated.isEmpty || updated == message.text) return;
    try {
      final saved = await _client
          .from('messages')
          .update({'body': updated, 'delivered_at': null, 'read_at': null})
          .eq('id', message.id!)
          .eq('sender_id', _client.auth.currentUser!.id)
          .select('id')
          .maybeSingle();
      if (saved == null) {
        throw Exception('Database permission denied or message not found.');
      }
      if (mounted) {
        setState(() {
          message.text = updated;
          message.delivered = false;
          message.read = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message edit nahi hua: $e')),
        );
      }
    }
  }

  Future<void> _deleteSupabaseMessage(ChatMessage message) async {
    if (!message.mine || message.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Delete message?'),
        content: const Text('यह संदेश बातचीत से सभी के लिए हट जाएगा।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const LocalizedText('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final saved = await _client
          .from('messages')
          .update({
            'body': 'यह संदेश हटा दिया गया',
            'attachment_url': null,
            'attachment_type': null,
            'attachment_name': null,
          })
          .eq('id', message.id!)
          .eq('sender_id', _client.auth.currentUser!.id)
          .select('id')
          .maybeSingle();
      if (saved == null) {
        throw Exception('Database permission denied or message not found.');
      }
      if (mounted) {
        setState(() {
          message.text = 'यह संदेश हटा दिया गया';
          message.deletedForEveryone = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message delete nahi hua: $e')),
        );
      }
    }
  }

  void _showSupabaseMessageActions(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Wrap(
          children: [
            if (message.mine &&
                !message.deletedForEveryone &&
                message.attachmentType == null)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const LocalizedText('Edit message'),
                onTap: () {
                  Navigator.pop(sheet);
                  _editSupabaseMessage(message);
                },
              ),
            if (message.mine)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const LocalizedText('Delete for everyone'),
                onTap: () {
                  Navigator.pop(sheet);
                  _deleteSupabaseMessage(message);
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const LocalizedText('Cancel'),
              onTap: () => Navigator.pop(sheet),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteTempVoiceFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = io.File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }

  Future<void> _stopAndUploadVoice({bool autoStopped = false}) async {
    _voiceMaxTimer?.cancel();
    _voiceMaxTimer = null;

    final path = await _audioRecorder.stop();
    final filePath = path ?? _recordingPath;
    if (mounted) {
      setState(() {
        _isRecordingVoice = false;
        _recordingPath = null;
      });
    }
    if (filePath == null || filePath.isEmpty) return;

    final file = io.File(filePath);
    if (!await file.exists()) return;

    final user = _client.auth.currentUser;
    if (user == null) {
      await _deleteTempVoiceFile(filePath);
      return;
    }

    setState(() => sending = true);
    try {
      final storagePath =
          '$_conversationId/${user.id}/${DateTime.now().microsecondsSinceEpoch}_voice.m4a';
      await _client.storage.from('chat-media').upload(
            storagePath,
            file,
            fileOptions: const FileOptions(
              contentType: 'audio/mp4',
              upsert: false,
            ),
          );
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': '',
        'attachment_url': storagePath,
        'attachment_type': 'audio',
        'attachment_name': 'voice_message.m4a',
      });
      if (autoStopped && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('3 मिनट की सीमा पूरी होने पर voice note भेज दिया गया।'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice message नहीं भेजा जा सका: $e')),
        );
      }
    } finally {
      await _deleteTempVoiceFile(filePath);
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _toggleVoiceRecording() async {
    if (!_connectionAllowed || sending) return;
    final user = _client.auth.currentUser;
    final otherId = widget.chat.otherUserId;
    if (user == null || otherId == null || !await _canMessageUser(otherId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message Privacy के कारण voice message नहीं भेज सकते।'),
          ),
        );
      }
      return;
    }

    try {
      if (!_isRecordingVoice) {
        final hasPerm = await _audioRecorder.hasPermission();
        if (!hasPerm) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Microphone permission आवश्यक है।')),
            );
          }
          return;
        }
        final dir = await getTemporaryDirectory();
        final path =
            '${dir.path}/voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
        await _audioRecorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 48000,
            sampleRate: 24000,
          ),
          path: path,
        );
        _voiceMaxTimer?.cancel();
        _voiceMaxTimer = Timer(
          const Duration(seconds: _maxVoiceSeconds),
          () {
            if (mounted && _isRecordingVoice && !sending) {
              unawaited(_stopAndUploadVoice(autoStopped: true));
            }
          },
        );
        if (mounted) {
          setState(() {
            _isRecordingVoice = true;
            _recordingPath = path;
          });
        }
      } else {
        await _stopAndUploadVoice();
      }
    } catch (e) {
      _voiceMaxTimer?.cancel();
      _voiceMaxTimer = null;
      final stalePath = _recordingPath;
      if (mounted) {
        setState(() {
          _isRecordingVoice = false;
          _recordingPath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice message नहीं भेजा जा सका: $e')),
        );
      }
      await _deleteTempVoiceFile(stalePath);
    }
  }

  Future<void> _sendMessage() async {
    if (!_connectionAllowed) return;
    if (_pendingAttachment != null) {
      await _uploadPendingAttachment();
      return;
    }
    final text = controller.text.trim();
    final user = _client.auth.currentUser;
    if (text.isEmpty || user == null || sending) return;
    if (widget.chat.otherUserId == null ||
        !await _canMessageUser(widget.chat.otherUserId!)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message Privacy के कारण संदेश नहीं भेजा जा सकता।'),
          ),
        );
      }
      return;
    }
    setState(() => sending = true);
    try {
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': text,
      });
      controller.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('संदेश नहीं भेजा जा सका: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _sendPickedAttachment() async {
    if (!_connectionAllowed || sending) return;
    final otherId = widget.chat.otherUserId;
    if (otherId == null || !await _canMessageUser(otherId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Message Privacy के कारण attachment नहीं भेज सकते।',
            ),
          ),
        );
      }
      return;
    }
    try {
      const imageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
      const documentExtensions = [
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'ppt',
        'pptx',
        'txt',
      ];
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [...imageExtensions, ...documentExtensions],
        allowMultiple: false,
        withData: false,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      if (file.path == null || file.path!.isEmpty) {
        throw Exception('File path nahi mila. Dobara select karein.');
      }
      final ext = (file.extension ?? '').toLowerCase();
      final isImage = imageExtensions.contains(ext);
      final isDocument = documentExtensions.contains(ext);
      if (!isImage && !isDocument) {
        throw Exception(
          'Chat mein sirf image aur chhote documents bhej sakte hain.',
        );
      }
      if (isDocument && file.size > 5 * 1024 * 1024) {
        throw Exception('Document 5 MB ya usse chhota hona chahiye.');
      }
      if (isImage && file.size > 10 * 1024 * 1024) {
        throw Exception('Image 10 MB ya usse chhoti honi chahiye.');
      }
      if (!mounted) return;
      setState(() {
        _pendingAttachment = file;
        _pendingAttachmentType = isImage ? 'image' : 'document';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('File select nahi hui: $e')));
      }
    }
  }

  Future<void> _uploadPendingAttachment() async {
    final file = _pendingAttachment;
    final type = _pendingAttachmentType;
    if (file == null || type == null || sending) return;
    final otherId = widget.chat.otherUserId;
    if (otherId == null || !await _canMessageUser(otherId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Message Privacy के कारण attachment नहीं भेज सकते।',
            ),
          ),
        );
      }
      return;
    }
    if (type != 'image' && type != 'document') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat mein video ya audio bhejna abhi band hai.'),
          ),
        );
      }
      setState(() {
        _pendingAttachment = null;
        _pendingAttachmentType = null;
      });
      return;
    }
    if (type == 'document' && file.size > 5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document 5 MB ya usse chhota hona chahiye.'),
          ),
        );
      }
      return;
    }
    final localPath = file.path;
    final user = _client.auth.currentUser;
    if (localPath == null || user == null) return;
    setState(() => sending = true);
    try {
      final ext = (file.extension ?? '').toLowerCase();
      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final storagePath =
          '$_conversationId/${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await _client.storage.from('chat-media').upload(
            storagePath,
            io.File(localPath),
            fileOptions: FileOptions(
              contentType: _chatMimeType(ext),
              upsert: false,
            ),
          );
      final caption = controller.text.trim();
      await _client.from('messages').insert({
        'conversation_id': _conversationId,
        'sender_id': user.id,
        'body': caption,
        'attachment_url': storagePath,
        'attachment_type': type,
        'attachment_name': file.name,
      });
      controller.clear();
      if (mounted) {
        setState(() {
          _pendingAttachment = null;
          _pendingAttachmentType = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment send nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  String _chatMimeType(String ext) {
    const types = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain',
    };
    return types[ext] ?? 'application/octet-stream';
  }

  Widget _attachmentView(ChatMessage message) {
    if (message.deletedForEveryone) return const SizedBox.shrink();
    final url = message.attachmentUrl;
    final type = message.attachmentType;
    if (url == null || type == null || type == 'video') {
      return const SizedBox.shrink();
    }
    if (type == 'image') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: appCachedNetworkImageProvider(
              url,
              width: 220,
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Text('Image load nahi hui'),
            ),
          ),
        ),
      );
    }
    if (type == 'audio') {
      final isPlaying = _playingMessageId == message.id;
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                try {
                  if (isPlaying) {
                    await _audioPlayer.stop();
                    if (mounted) setState(() => _playingMessageId = null);
                  } else {
                    await _audioPlayer.stop();
                    await _audioPlayer.play(UrlSource(url));
                    if (mounted) setState(() => _playingMessageId = message.id);
                    _audioPlayer.onPlayerComplete.first.then((_) {
                      if (mounted) setState(() => _playingMessageId = null);
                    });
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Audio play nahi hua: $e')),
                    );
                  }
                }
              },
              icon: Icon(
                isPlaying ? Icons.stop_circle : Icons.play_circle_fill,
                size: 34,
                color: message.mine ? gold : navy,
              ),
            ),
            Text(
              'Voice message',
              style: TextStyle(color: message.mine ? Colors.white : navy),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: () async {
          final uri = Uri.tryParse(url);
          if (uri != null) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file,
              color: message.mine ? gold : navy,
              size: 30,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                message.attachmentName ?? 'Document',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: message.mine ? Colors.white : navy),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _receipt(ChatMessage message) {
    if (!message.mine) return const SizedBox.shrink();
    if (message.read) {
      return const Icon(Icons.done_all, size: 15, color: Color(0xFF42A5F5));
    }
    if (message.delivered) {
      return const Icon(Icons.done_all, size: 15, color: Colors.white60);
    }
    return const Icon(Icons.check, size: 15, color: Colors.white60);
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    _voiceMaxTimer?.cancel();
    unawaited(_deleteTempVoiceFile(_recordingPath));
    if (channel != null) _client.removeChannel(channel!);
    controller.dispose();
    scrollController.dispose();
    _audioPlayer.dispose();
    unawaited(_audioRecorder.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_connectionAllowed && !loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.chat.name)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 54, color: navy),
                const SizedBox(height: 12),
                Text(
                  error ?? 'Chat केवल accepted connections के बीच उपलब्ध है।',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('वापस जाएँ'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: widget.chat.otherUserId == null
              ? null
              : () => _openPublicProfileFromAnywhere(
                    context,
                    name: widget.chat.name,
                    role: widget.chat.role,
                    userId: widget.chat.otherUserId,
                  ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: widget.chat.avatarColor,
                backgroundImage: widget.chat.avatarUrl != null &&
                        widget.chat.avatarUrl!.isNotEmpty
                    ? CachedNetworkImageProvider(widget.chat.avatarUrl!)
                    : null,
                child: widget.chat.avatarUrl == null ||
                        widget.chat.avatarUrl!.isEmpty
                    ? Text(
                        widget.chat.name.isEmpty
                            ? '?'
                            : widget.chat.name.substring(0, 1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chat.name,
                      style: const TextStyle(
                        fontSize: 16,
                        color: navy,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    _otherOnline
                        ? const LocalizedText(
                            'Online',
                            style: TextStyle(fontSize: 10, color: Colors.green),
                          )
                        : Text(
                            widget.chat.role,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black54,
                            ),
                          ),
                  ],
                ),
              ),
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: _otherOnline ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: gold.withOpacity(.15),
            child: const Text(
              'संदेश आपके खाते में सुरक्षित हैं',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: navy),
            ),
          ),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Messages load error: $error',
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      loading ? 'संदेश लोड हो रहे हैं...' : 'बातचीत शुरू करें।',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  )
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final m = messages[index];
                      final ytUrl = m.deletedForEveryone
                          ? null
                          : extractYouTubeUrl(m.text);
                      return Align(
                        alignment: m.mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => _showSupabaseMessageActions(m),
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * .78,
                            ),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
                            decoration: BoxDecoration(
                              color: m.mine ? navy : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: m.mine
                                  ? null
                                  : Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _attachmentView(m),
                                if (m.text.isNotEmpty)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      m.text,
                                      style: TextStyle(
                                        color: m.mine ? Colors.white : navy,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                if (ytUrl != null)
                                  YouTubeLinkPreviewCard(
                                    url: ytUrl,
                                    compact: true,
                                  ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      m.time,
                                      style: TextStyle(
                                        color: m.mine
                                            ? Colors.white60
                                            : Colors.black38,
                                        fontSize: 9,
                                      ),
                                    ),
                                    if (m.mine) const SizedBox(width: 4),
                                    if (m.mine) _receipt(m),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_pendingAttachment != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: gold.withOpacity(.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    _pendingAttachmentType == 'image'
                        ? Icons.image
                        : Icons.insert_drive_file,
                    color: navy,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _pendingAttachment!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove attachment',
                    onPressed: sending
                        ? null
                        : () => setState(() {
                              _pendingAttachment = null;
                              _pendingAttachmentType = null;
                            }),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Image ya document attach karein',
                    onPressed: (sending || _isRecordingVoice)
                        ? null
                        : _sendPickedAttachment,
                    icon: const Icon(Icons.attach_file_rounded, color: navy),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      enabled: !_isRecordingVoice,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: _isRecordingVoice
                            ? 'Voice recording chal rahi hai...'
                            : 'सन्देश या YouTube link लिखें...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _isRecordingVoice
                        ? 'Stop & send voice'
                        : 'Voice message',
                    onPressed: sending ? null : _toggleVoiceRecording,
                    icon: Icon(
                      _isRecordingVoice
                          ? Icons.stop_circle_rounded
                          : Icons.mic_none_rounded,
                      color: _isRecordingVoice ? Colors.red : navy,
                    ),
                  ),
                  const SizedBox(width: 3),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: navy,
                    child: IconButton(
                      onPressed: (sending || _isRecordingVoice)
                          ? null
                          : _sendMessage,
                      icon: sending
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: gold,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              color: gold,
                              size: 19,
                            ),
                    ),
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

class DemoChatScreen extends StatefulWidget {
  final DemoChat chat;
  const DemoChatScreen({super.key, required this.chat});
  @override
  State<DemoChatScreen> createState() => _DemoChatScreenState();
}

class _DemoChatScreenState extends State<DemoChatScreen> {
  final controller = TextEditingController();
  final scrollController = ScrollController();
  late final List<ChatMessage> messages;
  ChatMessage? replyingTo;
  ChatMessage? editingMessage;

  @override
  void initState() {
    super.initState();
    messages = widget.chat.messages;
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    final sentAt = TimeOfDay.now().format(context);
    final outgoing =
        ChatMessage(text, sentAt, true, replyTo: replyingTo?.text);
    setState(() {
      if (editingMessage != null) {
        editingMessage!.text = text;
        editingMessage!.delivered = false;
        editingMessage!.read = false;
        editingMessage = null;
      } else {
        messages.add(outgoing);
      }
      replyingTo = null;
      widget.chat.lastMessage = text;
      widget.chat.time = sentAt;
      _recordDemoNotification(
        'नया संदेश',
        '${widget.chat.name} के साथ बातचीत में संदेश भेजा।',
        'message',
      );
      controller.clear();
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted || !messages.contains(outgoing)) return;
      setState(() => outgoing.delivered = true);
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted || !messages.contains(outgoing)) return;
      setState(() {
        outgoing.delivered = true;
        outgoing.read = true;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showMessageActions(ChatMessage message) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            if (message.mine && !message.deletedForEveryone)
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: navy),
                title: const LocalizedText('Edit message'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() {
                    editingMessage = message;
                    replyingTo = null;
                    controller.text = message.text;
                  });
                },
              ),
            if (!message.deletedForEveryone)
              ListTile(
                leading: const Icon(Icons.reply, color: navy),
                title: const LocalizedText('Reply'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() {
                    replyingTo = message;
                    editingMessage = null;
                  });
                },
              ),
            ListTile(
              leading:
                  const Icon(Icons.delete_outline, color: Colors.deepOrange),
              title: const LocalizedText('Delete for me'),
              onTap: () {
                Navigator.pop(sheetContext);
                setState(() {
                  messages.remove(message);
                  if (messages.isEmpty) {
                    widget.chat.lastMessage = '';
                  } else {
                    widget.chat.lastMessage = messages.last.text;
                  }
                });
              },
            ),
            if (message.mine && !message.deletedForEveryone)
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined,
                    color: Colors.red),
                title: const LocalizedText('Delete for everyone'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(() {
                    message.text = 'यह संदेश हटा दिया गया';
                    message.deletedForEveryone = true;
                    message.replyTo = null;
                  });
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const LocalizedText('Cancel'),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmojiPicker() {
    const emojiGroups = <String, List<String>>{
      'हास्य / Funny': ['😂', '🤣', '😄', '😜', '🤭', '😎', '🙃', '🤓'],
      'प्रेम / Love': ['❤️', '😍', '🥰', '😘', '💕', '💐', '🌹', '💖'],
      'प्रसन्नता / Happy': ['😊', '😁', '😇', '🎉', '✨', '🌞', '🙌', '🥳'],
      'दुःख / Sad': ['😢', '😭', '🥺', '😔', '💔', '🫂'],
      'भक्ति / Devotion': ['🙏', '🕉️', '🔱', '🪔', '📿', '🌺', 'ॐ'],
      'ज्ञान / Study': ['📚', '📖', '🧠', '✍️', '🎓', '🔍', '🪷'],
      'आश्चर्य / Surprise': ['😮', '🤔', '😲', '🤯', '🙄', '😱'],
    };
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .55,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: emojiGroups.entries
                .map(
                  (group) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          group.key,
                          style: const TextStyle(
                            color: navy,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: group.value
                            .map(
                              (emoji) => InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  controller.text += emoji;
                                  controller.selection =
                                      TextSelection.collapsed(
                                    offset: controller.text.length,
                                  );
                                  Navigator.pop(sheetContext);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 27),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openPublicProfileFromAnywhere(
              context,
              name: widget.chat.name,
              role: widget.chat.role,
              userId: widget.chat.otherUserId,
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      backgroundColor: widget.chat.avatarColor,
                      backgroundImage: widget.chat.avatarUrl != null &&
                              widget.chat.avatarUrl!.isNotEmpty
                          ? CachedNetworkImageProvider(widget.chat.avatarUrl!)
                          : null,
                      child: widget.chat.avatarUrl == null ||
                              widget.chat.avatarUrl!.isEmpty
                          ? Text(
                              widget.chat.name.isEmpty
                                  ? '?'
                                  : widget.chat.name.substring(0, 1),
                              style: const TextStyle(color: Colors.white),
                            )
                          : null,
                    ),
                    if (widget.chat.isOnline)
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.chat.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      Row(
                        children: [
                          if (widget.chat.isOnline)
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (widget.chat.isOnline) const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.chat.role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              tooltip: tr('View Profile'),
              onPressed: () => _openPublicProfileFromAnywhere(
                context,
                name: widget.chat.name,
                role: widget.chat.role,
                userId: widget.chat.otherUserId,
              ),
              icon: const Icon(Icons.person_outline),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              color: gold.withOpacity(.15),
              child: const LocalizedText(
                'इस बातचीत के लिए live Supabase conversation उपलब्ध नहीं है।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: navy),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(14),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final m = messages[index];
                  return GestureDetector(
                    onLongPress: () => _showMessageActions(m),
                    child: Align(
                      alignment:
                          m.mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * .78,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.fromLTRB(13, 10, 13, 7),
                        decoration: BoxDecoration(
                          color: m.mine ? navy : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(15),
                            topRight: const Radius.circular(15),
                            bottomLeft: Radius.circular(m.mine ? 15 : 3),
                            bottomRight: Radius.circular(m.mine ? 3 : 15),
                          ),
                          border:
                              m.mine ? null : Border.all(color: Colors.black12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (m.replyTo != null && !m.deletedForEveryone)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: m.mine
                                      ? Colors.white.withOpacity(.12)
                                      : gold.withOpacity(.18),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: LocalizedText(
                                  '↪ ${m.replyTo}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: m.mine ? Colors.white70 : navy,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                m.text,
                                style: TextStyle(
                                  color: m.mine
                                      ? (m.deletedForEveryone
                                          ? Colors.white60
                                          : Colors.white)
                                      : (m.deletedForEveryone
                                          ? Colors.black38
                                          : navy),
                                  fontSize: 14,
                                  fontStyle: m.deletedForEveryone
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (m.mine && !m.deletedForEveryone)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 4),
                                    child: LocalizedText(
                                      'Long press for options',
                                      style: TextStyle(
                                        color: Colors.white38,
                                        fontSize: 8,
                                      ),
                                    ),
                                  ),
                                Text(
                                  m.time,
                                  style: TextStyle(
                                    color: m.mine
                                        ? Colors.white60
                                        : Colors.black38,
                                    fontSize: 9,
                                  ),
                                ),
                                if (m.mine && !m.deletedForEveryone) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    m.read || m.delivered
                                        ? Icons.done_all_rounded
                                        : Icons.done_rounded,
                                    size: 14,
                                    color: m.read
                                        ? const Color(0xFF69D5FF)
                                        : (m.delivered
                                            ? Colors.white70
                                            : Colors.white54),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (replyingTo != null || editingMessage != null)
              Container(
                color: gold.withOpacity(.18),
                padding: const EdgeInsets.fromLTRB(14, 7, 6, 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        editingMessage != null
                            ? 'Editing: ${editingMessage!.text}'
                            : 'Replying: ${replyingTo!.text}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() {
                        replyingTo = null;
                        editingMessage = null;
                        controller.clear();
                      }),
                      icon: const Icon(Icons.close, size: 18, color: navy),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 9),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: tr('Demo attachment'),
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (sheetContext) => SafeArea(
                            child: Wrap(
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.image, color: blue),
                                  title:
                                      const LocalizedText('Photo भेजें (Demo)'),
                                  onTap: () {
                                    Navigator.pop(sheetContext);
                                    setState(
                                      () => messages.add(
                                        ChatMessage(
                                          '🖼️ Photo attachment (Demo)',
                                          TimeOfDay.now().format(context),
                                          true,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(
                                    Icons.insert_drive_file,
                                    color: blue,
                                  ),
                                  title: const LocalizedText(
                                      'Document भेजें (Demo)'),
                                  onTap: () {
                                    Navigator.pop(sheetContext);
                                    setState(
                                      () => messages.add(
                                        ChatMessage(
                                          '📎 Document attachment (Demo)',
                                          TimeOfDay.now().format(context),
                                          true,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline, color: navy),
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => sendMessage(),
                        decoration: InputDecoration(
                          hintText: tr('सन्देश लिखें...'),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 12,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.emoji_emotions_outlined),
                            onPressed: _showEmojiPicker,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: navy,
                      child: IconButton(
                        onPressed: sendMessage,
                        icon: const Icon(
                          Icons.send_rounded,
                          color: gold,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
