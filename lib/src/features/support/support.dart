part of '../../../main.dart';

class SupportMessage {
  final String id;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? attachmentPath;
  final String? attachmentName;
  SupportMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.attachmentPath,
    this.attachmentName,
  });
  bool isMine(String uid) => senderId == uid;
}

class OfficialMessagesScreen extends StatefulWidget {
  const OfficialMessagesScreen({super.key});
  @override
  State<OfficialMessagesScreen> createState() => _OfficialMessagesScreenState();
}

class _OfficialMessagesScreenState extends State<OfficialMessagesScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> items = [];
  bool promoOptIn = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!SupabaseConfig.isConfigured ||
        Supabase.instance.client.auth.currentUser == null) {
      setState(() {
        loading = false;
        error = 'कृपया लॉगिन करें और Supabase कनेक्शन जाँचें।';
      });
      return;
    }
    try {
      final client = Supabase.instance.client;
      final rows = await client.rpc('get_my_official_messages');
      final optIn = await client.rpc('get_my_promotional_opt_in');
      if (!mounted) return;
      setState(() {
        items = List<Map<String, dynamic>>.from(rows as List);
        promoOptIn = optIn == true;
        loading = false;
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'Official messages लोड नहीं हुए: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText('Official Messages'),
          backgroundColor: navy,
          foregroundColor: gold,
          actions: [
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        backgroundColor: cream,
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(error!, textAlign: TextAlign.center),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      children: [
                        SwitchListTile(
                          value: promoOptIn,
                          title: const Text('Promotional messages'),
                          subtitle: const Text(
                            'Sponsored offers पाने या बंद करने का विकल्प',
                          ),
                          activeColor: navy,
                          onChanged: (v) async {
                            try {
                              await Supabase.instance.client.rpc(
                                'set_my_promotional_opt_in',
                                params: {'p_opt_in': v},
                              );
                              if (mounted) setState(() => promoOptIn = v);
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content:
                                        Text('Preference update failed: $e'),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                        if (items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(28),
                            child: Center(
                              child: LocalizedText(
                                'अभी कोई Official Message नहीं है।',
                              ),
                            ),
                          ),
                        ...List.generate(items.length, (i) {
                          final m = items[i];
                          final category =
                              (m['category'] ?? 'official').toString();
                          final sponsored = category == 'promotion';
                          final read = m['read_at'] != null;
                          final stamp =
                              DateTime.tryParse('${m['created_at'] ?? ''}')
                                  ?.toLocal();
                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.fromLTRB(14, 5, 14, 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: sponsored
                                              ? Colors.orange.shade100
                                              : gold.withOpacity(.22),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          sponsored ? 'SPONSORED' : 'OFFICIAL',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: sponsored
                                                ? Colors.deepOrange
                                                : navy,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (!read)
                                        const Icon(
                                          Icons.circle,
                                          size: 9,
                                          color: Colors.green,
                                        ),
                                      const SizedBox(width: 5),
                                      Text(
                                        read ? 'पढ़ा गया' : 'नया',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    '${m['title'] ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: navy,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    '${m['body'] ?? ''}',
                                    style: const TextStyle(height: 1.45),
                                  ),
                                  if ((m['cta_label'] ?? '')
                                          .toString()
                                          .isNotEmpty &&
                                      (m['cta_url'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton.icon(
                                        onPressed: () async {
                                          final u = Uri.tryParse(
                                            m['cta_url'].toString(),
                                          );
                                          if (u != null) {
                                            await launchUrl(
                                              u,
                                              mode: LaunchMode
                                                  .externalApplication,
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.open_in_new),
                                        label: Text(m['cta_label'].toString()),
                                      ),
                                    ),
                                  const SizedBox(height: 5),
                                  Text(
                                    postTimeLabel(stamp),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
      );
}

class OfficialCommunicationAdminScreen extends StatefulWidget {
  const OfficialCommunicationAdminScreen({super.key});
  @override
  State<OfficialCommunicationAdminScreen> createState() =>
      _OfficialCommunicationAdminScreenState();
}

class _OfficialCommunicationAdminScreenState
    extends State<OfficialCommunicationAdminScreen> {
  final title = TextEditingController();
  final body = TextEditingController();
  final ctaLabel = TextEditingController();
  final ctaUrl = TextEditingController();
  String category = 'official', audience = 'all';
  bool busy = false, loading = true;
  List<Map<String, dynamic>> people = [];
  List<Map<String, dynamic>> history = [];
  final Set<String> selected = {};
  String? error;

  @override
  void initState() {
    super.initState();
    _loadPeople();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final rows = await Supabase.instance.client
          .rpc('admin_get_official_message_history');
      if (mounted) {
        setState(() => history = List<Map<String, dynamic>>.from(rows as List));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    ctaLabel.dispose();
    ctaUrl.dispose();
    super.dispose();
  }

  Future<void> _loadPeople() async {
    try {
      final rows = await Supabase.instance.client
          .from('profiles')
          .select('user_id,full_name,headline')
          .order('full_name')
          .limit(1000);
      if (mounted) {
        setState(() {
          people = List<Map<String, dynamic>>.from(rows);
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = '$e';
        });
      }
    }
  }

  Future<void> _send() async {
    if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
      setState(() => error = 'Title और message दोनों भरें।');
      return;
    }
    if ((audience == 'selected' || audience == 'individual') &&
        selected.isEmpty) {
      setState(() => error = 'कम-से-कम एक recipient चुनें।');
      return;
    }
    if (audience == 'individual' && selected.length != 1) {
      setState(() => error = 'Individual message के लिए केवल एक user चुनें।');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final id = await Supabase.instance.client.rpc(
        'admin_send_official_message',
        params: {
          'p_title': title.text.trim(),
          'p_body': body.text.trim(),
          'p_category': category,
          'p_audience': audience == 'all' ? 'all' : 'selected',
          'p_user_ids': audience == 'all' ? <String>[] : selected.toList(),
          'p_cta_label':
              ctaLabel.text.trim().isEmpty ? null : ctaLabel.text.trim(),
          'p_cta_url': ctaUrl.text.trim().isEmpty ? null : ctaUrl.text.trim(),
        },
      );
      if (!mounted) return;
      title.clear();
      body.clear();
      ctaLabel.clear();
      ctaUrl.clear();
      selected.clear();
      await _loadHistory();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message सफलतापूर्वक भेजा गया। ID: $id')),
      );
    } catch (e) {
      if (mounted) setState(() => error = 'भेजा नहीं जा सका: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText('Official Communication Admin'),
          backgroundColor: navy,
          foregroundColor: gold,
        ),
        backgroundColor: cream,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'यह सुविधा केवल अधिकृत Admin के लिए है। Server पर is_app_admin() से अनुमति जाँची जाती है।',
              style: TextStyle(color: navy, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: title,
              decoration: const InputDecoration(
                labelText: 'Message title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: body,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Message details',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'official',
                  child: Text('Official Notice'),
                ),
                DropdownMenuItem(
                  value: 'guidance',
                  child: Text('App Usage Guidance'),
                ),
                DropdownMenuItem(
                  value: 'engagement',
                  child: Text('Engagement Campaign'),
                ),
                DropdownMenuItem(
                  value: 'promotion',
                  child: Text('Sponsored / Promotion'),
                ),
              ],
              onChanged: (v) => setState(() => category = v ?? 'official'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: audience,
              decoration: const InputDecoration(
                labelText: 'Audience',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All users')),
                DropdownMenuItem(
                  value: 'selected',
                  child: Text('Selected users'),
                ),
                DropdownMenuItem(
                  value: 'individual',
                  child: Text('One individual user'),
                ),
              ],
              onChanged: (v) => setState(() => audience = v ?? 'all'),
            ),
            if (audience == 'selected' || audience == 'individual') ...[
              const SizedBox(height: 10),
              Text(
                'Users चुनें (${selected.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (loading)
                const Center(child: CircularProgressIndicator())
              else
                SizedBox(
                  height: 240,
                  child: ListView.builder(
                    itemCount: people.length,
                    itemBuilder: (context, i) {
                      final p = people[i];
                      final id = p['user_id'].toString();
                      return CheckboxListTile(
                        dense: true,
                        value: selected.contains(id),
                        title: Text((p['full_name'] ?? 'Unnamed').toString()),
                        subtitle: Text((p['headline'] ?? '').toString()),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            selected.add(id);
                          } else {
                            selected.remove(id);
                          }
                        }),
                      );
                    },
                  ),
                ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: ctaLabel,
              decoration: const InputDecoration(
                labelText: 'Optional button label',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctaUrl,
              decoration: const InputDecoration(
                labelText: 'Optional HTTPS link',
                border: OutlineInputBorder(),
              ),
            ),
            if (category == 'promotion')
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Sponsored messages पर SPONSORED label दिखेगा। केवल opt-in recipients को भेजा जाएगा।',
                  style: TextStyle(color: Colors.deepOrange, fontSize: 12),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: busy ? null : _send,
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: const Text('Send Official Message'),
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: gold,
                padding: const EdgeInsets.all(15),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Recent message history',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            ...history.map(
              (h) => Card(
                child: ListTile(
                  title: Text((h['title'] ?? '').toString()),
                  subtitle: Text(
                    '${h['category']} • ${h['read_count']}/${h['recipient_count']} read',
                  ),
                  trailing:
                      Text((h['created_at'] ?? '').toString().split('T').first),
                ),
              ),
            ),
          ],
        ),
      );
}

class HelpCenterScreen extends StatefulWidget {
  final String? initialCategory;
  const HelpCenterScreen({super.key, this.initialCategory});
  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  static const categories = [
    'Account / Login',
    'Profile',
    'Jobs & Career',
    'Messages / Chat',
    'Report / Safety',
    'Technical Issue',
  ];
  List<Map<String, dynamic>> tickets = [];
  bool loading = true;
  String? loadError;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    final user = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final rows = await Supabase.instance.client
          .from('support_tickets')
          .select('id,subject,status,created_at,updated_at')
          .eq('user_id', user.id)
          .order('updated_at', ascending: false)
          .limit(30);
      if (mounted) {
        setState(() {
          tickets = List<Map<String, dynamic>>.from(rows);
          loading = false;
          loadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          loadError = '$e';
        });
      }
    }
  }

  void _openTicket({String? id, String? category}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SupportChatScreen(ticketId: id, initialCategory: category),
      ),
    ).then((_) => _loadTickets());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText('Help Center | सहायता केंद्र'),
          actions: [
            IconButton(
              onPressed: _loadTickets,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, blue]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.support_agent, color: gold, size: 38),
                  SizedBox(height: 10),
                  LocalizedText(
                    'How can we help you?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  LocalizedText(
                    'हमारी सहायता टीम से सीधे संपर्क करें।',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: navy,
                  child: Icon(Icons.admin_panel_settings, color: gold),
                ),
                title: const LocalizedText(
                  'Chat with Our Support Team',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const LocalizedText('नई सहायता रिक्वेस्ट या शिकायत भेजें'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () => _openTicket(
                  category: widget.initialCategory ?? 'General Help',
                ),
              ),
            ),
            const SizedBox(height: 18),
            const LocalizedText(
              'My Support Tickets',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            if (loading) const LinearProgressIndicator(minHeight: 2),
            if (loadError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Tickets load nahi hue: $loadError',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            if (!loading && tickets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LocalizedText(
                  'अभी कोई सहायता टिकट नहीं है। हमारी सहायता टीम से चैट करके नया टिकट बनाएँ।',
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            ...tickets.map(
              (ticket) => Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.confirmation_number_outlined,
                    color: navy,
                  ),
                  title: Text(ticket['subject']?.toString() ?? 'Support request'),
                  subtitle: Text(
                    'Ticket ${ticket['id']}\nStatus: ${ticket['status']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openTicket(id: ticket['id'].toString()),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const LocalizedText(
              'Choose a support category',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 8),
            ...categories.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 7),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.help_outline, color: blue),
                  title: LocalizedText(c),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openTicket(category: c),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const LocalizedText(
              'Frequently Asked Questions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const ExpansionTile(
              title: LocalizedText('How can I update my profile?'),
              children: [
                Padding(
                  padding: EdgeInsets.all(14),
                  child: LocalizedText(
                    'Profile section खोलें, Edit Profile चुनें और बदलाव Save करें।',
                  ),
                ),
              ],
            ),
            const ExpansionTile(
              title: LocalizedText('How do I apply for a job?'),
              children: [
                Padding(
                  padding: EdgeInsets.all(14),
                  child: LocalizedText(
                    'Jobs section में नौकरी खोलें और Apply विकल्प चुनें।',
                  ),
                ),
              ],
            ),
            const ExpansionTile(
              title: LocalizedText('How do I report a member or post?'),
              children: [
                Padding(
                  padding: EdgeInsets.all(14),
                  child: LocalizedText(
                    'संबंधित पोस्ट या प्रोफ़ाइल से Report विकल्प चुनें अथवा Help Center में Report / Safety टिकट बनाएँ।',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class SupportChatScreen extends StatefulWidget {
  final String? initialCategory;
  final String? ticketId;
  const SupportChatScreen({super.key, this.initialCategory, this.ticketId});
  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <SupportMessage>[];
  RealtimeChannel? _channel;
  String? _ticketId;
  String _category = 'General Help';
  String _status = 'open';
  bool _loading = true;
  bool _sending = false;
  String? _error;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory ?? 'General Help';
    _initializeTicket();
  }

  @override
  void dispose() {
    if (_channel != null) _client.removeChannel(_channel!);
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _initializeTicket() async {
    if (!SupabaseConfig.isConfigured) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Support chat के लिए backend connection आवश्यक है।';
        });
      }
      return;
    }
    final uid = _uid;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'कृपया पहले Login करें।';
        });
      }
      return;
    }
    try {
      Map<String, dynamic>? ticket;
      if (widget.ticketId != null) {
        ticket = await _client
            .from('support_tickets')
            .select('id,subject,status,user_id')
            .eq('id', widget.ticketId!)
            .eq('user_id', uid)
            .maybeSingle();
      } else {
        final rows = await _client
            .from('support_tickets')
            .select('id,subject,status,user_id')
            .eq('user_id', uid)
            .eq('subject', _category)
            .inFilter('status', ['open', 'in_progress'])
            .order('updated_at', ascending: false)
            .limit(1);
        if (rows.isNotEmpty) ticket = Map<String, dynamic>.from(rows.first);
      }
      if (ticket == null) {
        final created = await _client
            .from('support_tickets')
            .insert({
              'user_id': uid,
              'subject': _category,
              'message':
                  'Support request created from Sanskrit Professional Network.',
            })
            .select('id,subject,status,user_id')
            .single();
        ticket = Map<String, dynamic>.from(created);
      }
      _ticketId = ticket['id'].toString();
      _category = ticket['subject']?.toString() ?? _category;
      _status = ticket['status']?.toString() ?? 'open';
      await _loadMessages();
      _channel = _client.channel('support-ticket-$_ticketId')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'support_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'ticket_id',
            value: _ticketId,
          ),
          callback: (payload) =>
              _addMessage(Map<String, dynamic>.from(payload.newRecord)),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'support_tickets',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: _ticketId,
          ),
          callback: (payload) {
            if (mounted) {
              setState(
                () => _status =
                    payload.newRecord['status']?.toString() ?? _status,
              );
            }
          },
        )
        ..subscribe();
      if (mounted) {
        setState(() {
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _loadMessages() async {
    if (_ticketId == null) return;
    final rows = await _client
        .from('support_messages')
        .select('id,sender_id,body,created_at,attachment_path,attachment_name')
        .eq('ticket_id', _ticketId!)
        .order('created_at');
    _messages.clear();
    for (final row in rows) {
      _appendMessage(Map<String, dynamic>.from(row));
    }
  }

  void _appendMessage(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    if (id == null || _messages.any((m) => m.id == id)) return;
    _messages.add(
      SupportMessage(
        id: id,
        senderId: row['sender_id'].toString(),
        body: row['body']?.toString() ?? '',
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')
                ?.toLocal() ??
            DateTime.now(),
        attachmentPath: row['attachment_path']?.toString(),
        attachmentName: row['attachment_name']?.toString(),
      ),
    );
  }

  void _addMessage(Map<String, dynamic> row) {
    if (!mounted) return;
    setState(() => _appendMessage(row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send({String? attachmentPath, String? attachmentName}) async {
    final body = _controller.text.trim();
    final uid = _uid;
    if (_ticketId == null ||
        uid == null ||
        (body.isEmpty && attachmentPath == null) ||
        _sending) {
      return;
    }
    setState(() => _sending = true);
    try {
      await _client.from('support_messages').insert({
        'ticket_id': _ticketId,
        'sender_id': uid,
        'body': body,
        'attachment_path': attachmentPath,
        'attachment_name': attachmentName,
      });
      await _client
          .from('support_tickets')
          .update({
            'status': 'open',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', _ticketId!)
          .eq('user_id', uid);
      _controller.clear();
      if (mounted) setState(() => _status = 'open');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message send nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAttachment() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf', 'doc', 'docx'],
        allowMultiple: false,
        withData: false,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      if (file.path == null) throw Exception('File path nahi mila.');
      if (file.size > 20 * 1024 * 1024) {
        throw Exception('Attachment 20 MB se chhota hona chahiye.');
      }
      final uid = _uid;
      if (uid == null || _ticketId == null) return;
      setState(() => _sending = true);
      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path =
          '$uid/$_ticketId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await _client.storage
          .from('support-media')
          .upload(path, io.File(file.path!), fileOptions: const FileOptions(upsert: false));
      await _client.from('support_messages').insert({
        'ticket_id': _ticketId,
        'sender_id': uid,
        'body': _controller.text.trim(),
        'attachment_path': path,
        'attachment_name': file.name,
      });
      await _client
          .from('support_tickets')
          .update({
            'status': 'open',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', _ticketId!)
          .eq('user_id', uid);
      _controller.clear();
      if (mounted) setState(() => _status = 'open');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment upload nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openAttachment(SupportMessage message) async {
    if (message.attachmentPath == null) return;
    try {
      final url = await _client.storage
          .from('support-media')
          .createSignedUrl(message.attachmentPath!, 900);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment open nahi hua: $e')),
        );
      }
    }
  }

  Future<void> _changeStatus(String status) async {
    if (_ticketId == null || _uid == null) return;
    try {
      await _client
          .from('support_tickets')
          .update({
            'status': status,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', _ticketId!)
          .eq('user_id', _uid!);
      if (mounted) setState(() => _status = status);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ticket status update nahi hua: $e')),
        );
      }
    }
  }

  String get _statusLabel {
    if (_status.isEmpty) return 'Open';
    if (_status == 'in_progress') return 'In Progress';
    return _status[0].toUpperCase() + _status.substring(1);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText('Help Center Support'),
          actions: [
            PopupMenuButton<String>(
              onSelected: _changeStatus,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'closed', child: Text('Close ticket')),
                PopupMenuItem(
                  value: 'open',
                  child: LocalizedText('Reopen ticket'),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: cream,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                children: [
                  const Icon(Icons.confirmation_number_outlined, color: navy),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Ticket: ${_ticketId ?? 'Creating...'} • $_category',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(tr(_statusLabel)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(13),
                  itemCount: _messages.length,
                  itemBuilder: (context, i) {
                    final m = _messages[i];
                    final mine = m.isMine(_uid ?? '');
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 310),
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine ? navy : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border:
                              mine ? null : Border.all(color: Colors.black12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!mine)
                              const LocalizedText(
                                'Admin Support',
                                style: TextStyle(
                                  color: gold,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            if (m.body.isNotEmpty)
                              Text(
                                m.body,
                                style: TextStyle(
                                  color: mine ? Colors.white : navy,
                                ),
                              ),
                            if (m.attachmentName != null)
                              InkWell(
                                onTap: () => _openAttachment(m),
                                child: Text(
                                  '📎 ${m.attachmentName} • Open',
                                  style: TextStyle(
                                    color: mine ? Colors.white70 : blue,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '${m.createdAt.hour.toString().padLeft(2, '0')}:${m.createdAt.minute.toString().padLeft(2, '0')}',
                              style: TextStyle(
                                color: mine ? Colors.white60 : Colors.black45,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Image ya PDF/DOC attach karein',
                      onPressed: _sending || _loading ? null : _pickAttachment,
                      icon: const Icon(Icons.attach_file, color: blue),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: tr('Admin ko message likhein...'),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      backgroundColor: navy,
                      child: IconButton(
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: gold,
                                ),
                              )
                            : const Icon(Icons.send, color: gold, size: 19),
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

class AdminSupportDashboardScreen extends StatefulWidget {
  const AdminSupportDashboardScreen({super.key});
  @override
  State<AdminSupportDashboardScreen> createState() =>
      _AdminSupportDashboardScreenState();
}

class _AdminSupportDashboardScreenState
    extends State<AdminSupportDashboardScreen> {
  final _reply = TextEditingController();
  RealtimeChannel? _adminChannel;
  List<Map<String, dynamic>> _tickets = [];
  List<SupportMessage> _messages = [];
  Map<String, dynamic>? _selected;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  SupabaseClient get _client => Supabase.instance.client;
  String? get _uid => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    if (_adminChannel != null) _client.removeChannel(_adminChannel!);
    _reply.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    try {
      if (!SupabaseConfig.isConfigured) {
        throw Exception('Supabase backend configured nahi hai.');
      }
      if (_uid == null) throw Exception('Login required.');
      final result = await _client.rpc('is_app_admin');
      if (result != true) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = 'यह स्क्रीन केवल अधिकृत Admin के लिए है।';
          });
        }
        return;
      }
      final rows = await _client
          .from('support_tickets')
          .select('id,user_id,subject,message,status,created_at,updated_at')
          .order('updated_at', ascending: false)
          .limit(100);
      final list = List<Map<String, dynamic>>.from(rows);
      final ids = list.map((r) => r['user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _client
                  .from('profiles')
                  .select('user_id,full_name,avatar_url')
                  .inFilter('user_id', ids),
            );
      final byId = {for (final p in profiles) p['user_id'].toString(): p};
      for (final ticket in list) {
        ticket['display_name'] =
            byId[ticket['user_id'].toString()]?['full_name'] ?? 'Member';
        ticket['avatar_url'] =
            byId[ticket['user_id'].toString()]?['avatar_url'];
      }
      if (mounted) {
        setState(() {
          _tickets = list;
          _loading = false;
          _error = null;
        });
      }
      if (_selected != null) {
        final fresh = list.where((t) => t['id'] == _selected!['id']).toList();
        if (fresh.isNotEmpty) await _selectTicket(fresh.first);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _selectTicket(Map<String, dynamic> ticket) async {
    setState(() {
      _selected = ticket;
      _messages = [];
    });
    try {
      final rows = await _client
          .from('support_messages')
          .select('id,sender_id,body,created_at,attachment_path,attachment_name')
          .eq('ticket_id', ticket['id'])
          .order('created_at');
      if (!mounted) return;
      setState(() {
        _messages = rows
            .map(
              (r) => SupportMessage(
                id: r['id'].toString(),
                senderId: r['sender_id'].toString(),
                body: r['body']?.toString() ?? '',
                createdAt:
                    DateTime.tryParse(r['created_at']?.toString() ?? '')
                            ?.toLocal() ??
                        DateTime.now(),
                attachmentPath: r['attachment_path']?.toString(),
                attachmentName: r['attachment_name']?.toString(),
              ),
            )
            .toList();
      });
      if (_adminChannel != null) await _client.removeChannel(_adminChannel!);
      _adminChannel = _client.channel('admin-support-${ticket['id']}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'support_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'ticket_id',
            value: ticket['id'].toString(),
          ),
          callback: (payload) {
            final row = Map<String, dynamic>.from(payload.newRecord);
            final id = row['id']?.toString();
            if (id == null || _messages.any((m) => m.id == id) || !mounted) {
              return;
            }
            setState(
              () => _messages.add(
                SupportMessage(
                  id: id,
                  senderId: row['sender_id'].toString(),
                  body: row['body']?.toString() ?? '',
                  createdAt:
                      DateTime.tryParse(row['created_at']?.toString() ?? '')
                              ?.toLocal() ??
                          DateTime.now(),
                  attachmentPath: row['attachment_path']?.toString(),
                  attachmentName: row['attachment_name']?.toString(),
                ),
              ),
            );
          },
        )
        ..subscribe();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ticket messages load nahi hue: $e')),
        );
      }
    }
  }

  Future<void> _openAdminAttachment(SupportMessage message) async {
    if (message.attachmentPath == null) return;
    try {
      final url = await _client.storage
          .from('support-media')
          .createSignedUrl(message.attachmentPath!, 900);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment open nahi hua: $e')),
        );
      }
    }
  }

  Future<void> _sendReply() async {
    final ticket = _selected;
    final body = _reply.text.trim();
    if (ticket == null || body.isEmpty || _uid == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('support_messages').insert({
        'ticket_id': ticket['id'],
        'sender_id': _uid,
        'body': body,
      });
      await _client
          .from('support_tickets')
          .update({
            'status': 'in_progress',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', ticket['id']);
      _reply.clear();
      await _selectTicket(ticket);
      await _loadTickets();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reply send nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _setTicketStatus(String status) async {
    final ticket = _selected;
    if (ticket == null) return;
    try {
      await _client
          .from('support_tickets')
          .update({
            'status': status,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', ticket['id']);
      await _loadTickets();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status update nahi hua: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText('Admin Support Dashboard'),
          actions: [
            IconButton(
              onPressed: _loadTickets,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final ticketList = ListView.separated(
                        padding: const EdgeInsets.all(8),
                        itemCount: _tickets.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final t = _tickets[i];
                          final selected = _selected?['id'] == t['id'];
                          return ListTile(
                            selected: selected,
                            leading: CircleAvatar(
                              backgroundColor: navy,
                              backgroundImage: t['avatar_url'] != null
                                  ? CachedNetworkImageProvider(t['avatar_url'])
                                  : null,
                              child: t['avatar_url'] == null
                                  ? const Icon(Icons.person, color: gold)
                                  : null,
                            ),
                            title: Text('${t['display_name']}'),
                            subtitle: Text('${t['subject']} • ${t['status']}'),
                            onTap: () => _selectTicket(t),
                          );
                        },
                      );
                      final detail = _selected == null
                          ? const Center(
                              child: Text('बातचीत देखने के लिए कोई टिकट चुनें।'),
                            )
                          : Column(
                              children: [
                                ListTile(
                                  leading: constraints.maxWidth < 650
                                      ? IconButton(
                                          onPressed: () =>
                                              setState(() => _selected = null),
                                          icon: const Icon(Icons.arrow_back),
                                        )
                                      : null,
                                  title: Text('${_selected!['subject']}'),
                                  subtitle: Text(
                                    'Ticket ${_selected!['id']} • ${_selected!['display_name']}',
                                  ),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: _setTicketStatus,
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'open',
                                        child: LocalizedText('Open'),
                                      ),
                                      PopupMenuItem(
                                        value: 'in_progress',
                                        child: LocalizedText('In Progress'),
                                      ),
                                      PopupMenuItem(
                                        value: 'resolved',
                                        child: LocalizedText('Resolved'),
                                      ),
                                      PopupMenuItem(
                                        value: 'closed',
                                        child: LocalizedText('Closed'),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                Expanded(
                                  child: ListView(
                                    padding: const EdgeInsets.all(12),
                                    children: _messages
                                        .map(
                                          (m) => Align(
                                            alignment: m.isMine(_uid ?? '')
                                                ? Alignment.centerRight
                                                : Alignment.centerLeft,
                                            child: Container(
                                              margin: const EdgeInsets.only(
                                                bottom: 8,
                                              ),
                                              padding: const EdgeInsets.all(11),
                                              constraints: const BoxConstraints(
                                                maxWidth: 330,
                                              ),
                                              decoration: BoxDecoration(
                                                color: m.isMine(_uid ?? '')
                                                    ? navy
                                                    : Colors.white,
                                                border: Border.all(
                                                  color: Colors.black12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  if (m.body.isNotEmpty)
                                                    Text(
                                                      m.body,
                                                      style: TextStyle(
                                                        color:
                                                            m.isMine(_uid ?? '')
                                                                ? Colors.white
                                                                : navy,
                                                      ),
                                                    ),
                                                  if (m.attachmentName != null)
                                                    InkWell(
                                                      onTap: () =>
                                                          _openAdminAttachment(
                                                        m,
                                                      ),
                                                      child: Text(
                                                        '📎 ${m.attachmentName} • Open',
                                                        style: TextStyle(
                                                          color:
                                                              m.isMine(_uid ?? '')
                                                                  ? Colors
                                                                      .white70
                                                                  : blue,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                                SafeArea(
                                  top: false,
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _reply,
                                            minLines: 1,
                                            maxLines: 4,
                                            decoration: const InputDecoration(
                                              hintText: 'Admin reply...',
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed:
                                              _sending ? null : _sendReply,
                                          icon: const Icon(
                                            Icons.send,
                                            color: navy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                      if (constraints.maxWidth < 650) {
                        return _selected == null ? ticketList : detail;
                      }
                      return Row(
                        children: [
                          SizedBox(width: 300, child: ticketList),
                          const VerticalDivider(width: 1),
                          Expanded(child: detail),
                        ],
                      );
                    },
                  ),
      );
}
