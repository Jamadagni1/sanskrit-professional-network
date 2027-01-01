part of '../../../main.dart';

class NetworkPerson {
  final String name, role, institution, expertise, location;
  final String about;
  final String badgeType;
  final String? userId;
  final String? avatarUrl;
  final String? coverUrl;
  final String connectionsVisibility;
  final String followersVisibility;
  final String allowConnectionRequests;
  final bool allowFollow;
  String? connectionId;
  String connectionStatus; // none, pending_outgoing, pending_incoming, accepted
  bool connected;
  bool following;
  bool followsMe;
  NetworkPerson(
    this.name,
    this.role,
    this.institution,
    this.expertise,
    this.location, {
    String badgeType = '',
    this.connected = false,
    this.following = false,
    this.followsMe = false,
    this.userId,
    this.avatarUrl,
    this.coverUrl,
    this.connectionId,
    this.connectionStatus = 'none',
    this.about = '',
    this.connectionsVisibility = 'public',
    this.followersVisibility = 'public',
    this.allowConnectionRequests = 'everyone',
    this.allowFollow = true,
  }) : badgeType = badgeType;
}

Future<void> _openPublicProfileFromAnywhere(
  BuildContext context, {
  required String name,
  required String role,
  String institution = '',
  String expertise = '',
  String location = '',
  String? userId,
}) async {
  if (userId != null &&
      userId.trim().isNotEmpty &&
      SupabaseConfig.isConfigured) {
    try {
      final row = await Supabase.instance.client
          .from('profiles')
          .select(
            'user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url',
          )
          .eq('user_id', userId.trim())
          .maybeSingle();
      if (row == null) throw Exception('इस सदस्य की प्रोफ़ाइल उपलब्ध नहीं है।');
      final person = NetworkPerson(
        (row['full_name']?.toString().trim().isNotEmpty == true)
            ? row['full_name'].toString().trim()
            : name,
        (row['headline']?.toString().trim().isNotEmpty == true)
            ? row['headline'].toString().trim()
            : (row['role']?.toString().trim().isNotEmpty == true
                ? row['role'].toString()
                : role),
        row['institution']?.toString() ?? institution,
        ((row['research_interests'] as List?) ?? const [])
                .map((e) => e.toString())
                .where((e) => e.trim().isNotEmpty)
                .join(' • ')
                .trim()
                .isNotEmpty
            ? ((row['research_interests'] as List)
                .map((e) => e.toString())
                .where((e) => e.trim().isNotEmpty)
                .join(' • '))
            : (row['expertise'] ?? '').toString(),
        (row['location'] ?? '').toString(),
        userId: row['user_id']?.toString(),
        about: (row['about'] ?? '').toString(),
        badgeType: '',
        avatarUrl: row['avatar_url']?.toString(),
        coverUrl: row['cover_url']?.toString(),
      );
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PublicProfessionalProfileScreen(person: person),
        ),
      );
      return;
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('प्रोफ़ाइल नहीं खुल सकी: $e')),
      );
      return;
    }
  }

  final signedInUser = SupabaseConfig.isConfigured
      ? Supabase.instance.client.auth.currentUser
      : null;
  if (signedInUser != null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('इस सदस्य की वास्तविक Profile ID उपलब्ध नहीं है।'),
      ),
    );
    return;
  }

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('वास्तविक सदस्य की profile देखने के लिए login आवश्यक है।'),
    ),
  );
}

String badgeTypeForDesignation(String designation) {
  return '';
}

class SanskritLoverBadge extends StatelessWidget {
  final bool showLabel;
  const SanskritLoverBadge({super.key, this.showLabel = true});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4D6),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD6A52C), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_rounded,
              size: 15,
              color: Color(0xFF9A6A00),
            ),
            if (showLabel) ...[
              const SizedBox(width: 5),
              const Text(
                'संस्कृत-प्रेमी',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF805800),
                ),
              ),
            ],
          ],
        ),
      );
}

class VerifiedBadgeStyle {
  static const authority = 'authority';
  static const academic = 'academic';
  static const phd = 'phd';
  static const student = 'student';
  static Color color(String type) {
    switch (type) {
      case authority:
        return const Color(0xFFC87918);
      case academic:
        return const Color(0xFFE3B927);
      case phd:
        return const Color(0xFF168C91);
      case student:
        return const Color(0xFF8BCB91);
      default:
        return Colors.grey;
    }
  }

  static IconData icon(String type) {
    switch (type) {
      case authority:
        return Icons.workspace_premium_rounded;
      case academic:
        return Icons.school_rounded;
      case phd:
        return Icons.auto_stories_rounded;
      case student:
        return Icons.menu_book_rounded;
      default:
        return Icons.verified_rounded;
    }
  }

  static String label(String type) {
    switch (type) {
      case authority:
        return 'Academic Leadership';
      case academic:
        return 'Academic Professional';
      case phd:
        return 'Doctoral Researcher';
      case student:
        return 'Student';
      default:
        return 'Verified';
    }
  }
}

class VerifiedBadge extends StatelessWidget {
  final String type;
  final bool showLabel;
  const VerifiedBadge({super.key, required this.type, this.showLabel = false});
  @override
  Widget build(BuildContext context) {
    if (type.isEmpty) return const SizedBox.shrink();
    final c = VerifiedBadgeStyle.color(type);
    return Tooltip(
      message: VerifiedBadgeStyle.label(type),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: showLabel ? 9 : 5,
          vertical: showLabel ? 6 : 4,
        ),
        decoration: BoxDecoration(
          color: c.withOpacity(.16),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: c, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              VerifiedBadgeStyle.icon(type),
              size: showLabel ? 16 : 17,
              color: c,
            ),
            const SizedBox(width: 2),
            Icon(Icons.check_circle, size: showLabel ? 13 : 12, color: c),
            if (showLabel) ...[
              const SizedBox(width: 5),
              Text(
                VerifiedBadgeStyle.label(type),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: c,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ConnectionsScreen extends StatefulWidget {
  final int initialTab;
  const ConnectionsScreen({super.key, this.initialTab = 0});
  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  late int tab = widget.initialTab.clamp(0, 4).toInt();
  String query = '';
  bool _loading = false;
  bool _usingSupabase = false;
  final List<NetworkPerson> people = <NetworkPerson>[];

  @override
  void initState() {
    super.initState();
    final signedIn = SupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null;
    if (signedIn) {
      people.clear();
    }
    _loadSupabaseMembers();
  }

  Future<void> _loadSupabaseMembers() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final client = Supabase.instance.client;
      final current = client.auth.currentUser;
      if (current == null) return;
      if (mounted) setState(() => _loading = true);
      final rows = await client
          .from('profiles')
          .select(
            'user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url',
          )
          .neq('user_id', current.id)
          .order('full_name');
      final connectionRows = await client
          .from('connections')
          .select('id,requester_id,receiver_id,status')
          .or('requester_id.eq.${current.id},receiver_id.eq.${current.id}');
      final followRows = await client
          .from('follows')
          .select('follower_id,following_id')
          .or('follower_id.eq.${current.id},following_id.eq.${current.id}');
      final privacyRows = await client.rpc(
        'get_network_privacy',
        params: {
          'p_user_ids': rows.map((r) => r['user_id'].toString()).toList(),
        },
      );
      final privacyByUser = <String, Map<String, dynamic>>{};
      for (final raw in privacyRows) {
        final privacy = Map<String, dynamic>.from(raw);
        privacyByUser[privacy['user_id'].toString()] = privacy;
      }
      final byUser = <String, Map<String, dynamic>>{};
      for (final raw in connectionRows) {
        final row = Map<String, dynamic>.from(raw);
        final otherId = row['requester_id'] == current.id
            ? row['receiver_id']
            : row['requester_id'];
        byUser[otherId.toString()] = row;
      }
      final loaded = <NetworkPerson>[];
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final id = row['user_id'].toString();
        final relation = byUser[id];
        final status = relation?['status']?.toString() ?? 'none';
        final outgoing =
            relation != null && relation['requester_id'] == current.id;
        String connectionStatus = 'none';
        if (status == 'accepted') {
          connectionStatus = 'accepted';
        } else if (status == 'declined') {
          connectionStatus = 'declined';
        } else if (status == 'pending') {
          connectionStatus =
              outgoing ? 'pending_outgoing' : 'pending_incoming';
        }
        loaded.add(
          NetworkPerson(
            (row['full_name'] ?? 'Sanskrit Member').toString(),
            (row['headline'] ?? row['role'] ?? '').toString(),
            (row['institution'] ?? '').toString(),
            (row['expertise'] ?? '').toString(),
            (row['location'] ?? '').toString(),
            userId: id,
            about: (row['about'] ?? '').toString(),
            badgeType: '',
            avatarUrl: row['avatar_url']?.toString(),
            coverUrl: row['cover_url']?.toString(),
            connectionId: relation?['id']?.toString(),
            connectionStatus: connectionStatus,
            connected: connectionStatus == 'accepted',
            following: followRows.any(
              (f) => f['follower_id'] == current.id && f['following_id'] == id,
            ),
            followsMe: followRows.any(
              (f) => f['follower_id'] == id && f['following_id'] == current.id,
            ),
            connectionsVisibility:
                (privacyByUser[id]?['connections_visibility'] ?? 'public')
                    .toString(),
            followersVisibility:
                (privacyByUser[id]?['followers_visibility'] ?? 'public')
                    .toString(),
            allowConnectionRequests:
                (privacyByUser[id]?['allow_connection_requests'] ?? 'everyone')
                    .toString(),
            allowFollow: privacyByUser[id]?['allow_follow'] != false,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        people
          ..clear()
          ..addAll(loaded);
        _usingSupabase = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Members load nahi ho sake: $e')),
      );
    }
  }

  List<NetworkPerson> get filtered {
    final q = query.trim().toLowerCase();
    return people.where((p) {
      final matches = q.isEmpty ||
          '${p.name} ${p.role} ${p.institution} ${p.expertise} ${p.location}'
              .toLowerCase()
              .contains(q);
      if (!matches) return false;
      final isConnected =
          p.connectionStatus == 'accepted' || (!_usingSupabase && p.connected);
      if (tab == 1) {
        return (p.connectionsVisibility == 'public' ||
                (p.connectionsVisibility == 'connections' && isConnected)) &&
            isConnected;
      }
      if (tab == 2) {
        return (p.followersVisibility == 'public' ||
                (p.followersVisibility == 'connections' && isConnected)) &&
            p.followsMe;
      }
      if (tab == 3) return p.following;
      if (tab == 4) {
        return p.connectionStatus == 'none' ||
            p.connectionStatus == 'declined' ||
            (!_usingSupabase && !p.connected);
      }
      return true;
    }).toList();
  }

  Future<void> _followAction(NetworkPerson p) async {
    if (p.userId == null) {
      _showConnectionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    if (!_usingSupabase && SupabaseConfig.isConfigured) {
      _showConnectionMessage(
        'Members data अभी load नहीं हुआ। कृपया refresh करके दोबारा प्रयास करें।',
      );
      return;
    }
    if (!_usingSupabase) {
      setState(() => p.following = !p.following);
      return;
    }
    if (!p.allowFollow && !p.following) {
      _showConnectionMessage('इस सदस्य ने Follow की अनुमति बंद की हुई है।');
      return;
    }
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      if (p.following) {
        await client
            .from('follows')
            .delete()
            .eq('follower_id', user.id)
            .eq('following_id', p.userId!);
      } else {
        await client
            .from('follows')
            .insert({'follower_id': user.id, 'following_id': p.userId});
      }
      if (mounted) setState(() => p.following = !p.following);
    } catch (e) {
      _showConnectionMessage('Follow status update nahi hua: $e');
    }
  }

  Future<void> _acceptRequest(NetworkPerson p) async {
    if (p.connectionId == null) {
      _showConnectionMessage('Request refresh करें और फिर Accept करें।');
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client
          .from('connections')
          .update({
            'status': 'accepted',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', p.connectionId!)
          .eq('receiver_id', user.id)
          .eq('status', 'pending')
          .select('id,status')
          .maybeSingle();
      if (row == null) throw Exception('Pending request नहीं मिली।');
      if (!mounted) return;
      setState(() {
        p.connectionStatus = 'accepted';
        p.connected = true;
      });
      _showConnectionMessage('Connection request accept हो गई।');
      await _loadSupabaseMembers();
    } catch (e) {
      _showConnectionMessage('Request accept नहीं हुई: $e');
    }
  }

  Future<void> _connectionAction(NetworkPerson p) async {
    if (p.userId == null) {
      _showConnectionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    if (!_usingSupabase && SupabaseConfig.isConfigured) {
      _showConnectionMessage(
        'Members data अभी load नहीं हुआ। कृपया refresh करके दोबारा प्रयास करें।',
      );
      return;
    }
    if (!_usingSupabase) {
      _showConnectionMessage(
        'वास्तविक connection के लिए login और Supabase connection आवश्यक है।',
      );
      return;
    }

    final client = Supabase.instance.client;
    final current = client.auth.currentUser;
    if (current == null || current.id == p.userId) return;

    if (p.allowConnectionRequests != 'everyone' &&
        !(p.allowConnectionRequests == 'connections' && p.connected)) {
      _showConnectionMessage(
        'इस सदस्य ने नए Connection Requests सीमित किए हुए हैं।',
      );
      return;
    }
    try {
      final outgoing = await client
          .from('connections')
          .select('id,status')
          .eq('requester_id', current.id)
          .eq('receiver_id', p.userId!)
          .maybeSingle();

      final incoming = await client
          .from('connections')
          .select('id,status')
          .eq('requester_id', p.userId!)
          .eq('receiver_id', current.id)
          .maybeSingle();

      if (outgoing != null) {
        final status = (outgoing['status'] ?? '').toString();
        final id = outgoing['id'].toString();

        if (status == 'accepted') {
          if (!mounted) return;
          setState(() {
            p.connectionId = id;
            p.connectionStatus = 'accepted';
            p.connected = true;
          });
          _showConnectionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          final cancelled = await client
              .from('connections')
              .delete()
              .eq('id', id)
              .eq('requester_id', current.id)
              .eq('status', 'pending')
              .select('id')
              .maybeSingle();
          if (cancelled == null) {
            throw Exception(
              'Request cancel नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।',
            );
          }
          if (!mounted) return;
          setState(() {
            p.connectionId = null;
            p.connectionStatus = 'none';
            p.connected = false;
          });
          _showConnectionMessage(
            'Connection request cancel कर दी गई। अब आप दोबारा request भेज सकते हैं।',
          );
          return;
        }
        if (status == 'declined') {
          await client
              .from('connections')
              .update({
                'status': 'pending',
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              })
              .eq('id', id)
              .eq('requester_id', current.id);
          if (!mounted) return;
          setState(() {
            p.connectionId = id;
            p.connectionStatus = 'pending_outgoing';
            p.connected = false;
          });
          _showConnectionMessage('Connection request दोबारा भेज दी गई।');
          return;
        }
      }

      if (incoming != null) {
        final status = (incoming['status'] ?? '').toString();
        final id = incoming['id'].toString();
        if (status == 'accepted') {
          if (!mounted) return;
          setState(() {
            p.connectionId = id;
            p.connectionStatus = 'accepted';
            p.connected = true;
          });
          _showConnectionMessage('आप पहले से connected हैं।');
          return;
        }
        if (status == 'pending') {
          _showConnectionMessage(
            'इस सदस्य की request पहले से आई हुई है। उसे Connections में जाकर Accept करें।',
          );
          return;
        }
      }

      final result = await client
          .from('connections')
          .insert({
            'requester_id': current.id,
            'receiver_id': p.userId,
            'status': 'pending',
          })
          .select('id')
          .single();

      if (!mounted) return;
      setState(() {
        p.connectionId = result['id'].toString();
        p.connectionStatus = 'pending_outgoing';
        p.connected = false;
      });
      _showConnectionMessage('Connection request bhej di gayi.');
    } catch (e) {
      _showConnectionMessage('Connection update nahi hua: $e');
    }
  }

  Future<void> _declineRequest(NetworkPerson p) async {
    if (p.connectionId == null) return;
    final current = Supabase.instance.client.auth.currentUser;
    if (current == null) return;
    try {
      await Supabase.instance.client
          .from('connections')
          .update({
            'status': 'declined',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', p.connectionId!)
          .eq('receiver_id', current.id);
      if (!mounted) return;
      setState(() {
        p.connectionStatus = 'none';
        p.connectionId = null;
      });
      _showConnectionMessage('Request decline kar di gayi.');
    } catch (e) {
      _showConnectionMessage('Request decline nahi hui: $e');
    }
  }

  Future<void> _disconnectConnection(NetworkPerson p) async {
    final current = Supabase.instance.client.auth.currentUser;
    if (current == null ||
        p.userId == null ||
        p.connectionStatus != 'accepted') {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect?'),
        content: Text('${p.name} को Connections से हटाना चाहते हैं?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await Supabase.instance.client
          .from('connections')
          .delete()
          .or(
            'and(requester_id.eq.${current.id},receiver_id.eq.${p.userId}),and(requester_id.eq.${p.userId},receiver_id.eq.${current.id})',
          )
          .eq('status', 'accepted');
      if (!mounted) return;
      setState(() {
        p.connectionId = null;
        p.connectionStatus = 'none';
        p.connected = false;
      });
      _showConnectionMessage('Connection हटा दिया गया।');
    } catch (e) {
      _showConnectionMessage('Disconnect नहीं हो सका: $e');
    }
  }

  void _showConnectionMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final counts = [
      people.length,
      people
          .where(
            (p) =>
                p.connectionStatus == 'accepted' ||
                (!_usingSupabase && p.connected),
          )
          .length,
      people.where((p) => p.followsMe).length,
      people.where((p) => p.following).length,
      people
          .where(
            (p) =>
                p.connectionStatus == 'none' ||
                (!_usingSupabase && !p.connected),
          )
          .length,
    ];
    final labels = ['सभी', 'सम्बन्ध', 'Followers', 'Following', 'सुझाव'];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: tr('Back'),
          onPressed: () => handleTabBackNavigation(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const LocalizedText(
          'सम्बन्धाः एवं नेटवर्क',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() {
              tab = 4;
              query = '';
            }),
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 8, 15, 12),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: tr('नाम, संस्था या विशेषज्ञता खोजें...'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: const Icon(Icons.tune),
              ),
            ),
          ),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: List.generate(
                5,
                (i) => GestureDetector(
                  onTap: () => setState(() => tab = i),
                  child: Container(
                    width: 112,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 5,
                    ),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tab == i ? navy : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: tab == i ? gold : Colors.black12,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LocalizedText(
                          '${counts[i]}',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: tab == i ? gold : navy,
                          ),
                        ),
                        LocalizedText(
                          labels[i],
                          style: TextStyle(
                            fontSize: 12,
                            color: tab == i ? Colors.white : navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: LocalizedText(
                    [
                      'संस्कृत समुदाय',
                      'आपके सम्बन्ध',
                      'आपके अनुयायी',
                      'जिन्हें आप Follow करते हैं',
                      'आपके लिए सुझाव',
                    ][tab],
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                LocalizedText(
                  '${filtered.length} परिणाम',
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: LocalizedText(
                          _usingSupabase
                              ? 'अभी कोई सदस्य या सम्बन्ध नहीं मिला।'
                              : 'कोई परिणाम नहीं मिला। खोज बदलकर देखें।',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(13, 0, 13, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) => _personCard(filtered[i]),
                      ),
          ),
        ],
      ),
    );
  }

  void _openMemberProfile(NetworkPerson p) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicProfessionalProfileScreen(person: p),
      ),
    );
  }

  Widget _personCard(NetworkPerson p) => Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => _openMemberProfile(p),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: navy,
                      backgroundImage:
                          p.avatarUrl != null && p.avatarUrl!.isNotEmpty
                              ? CachedNetworkImageProvider(p.avatarUrl!)
                              : null,
                      child: p.avatarUrl == null || p.avatarUrl!.isEmpty
                          ? Text(
                              p.name.isEmpty ? '?' : p.name.substring(0, 1),
                              style: const TextStyle(
                                color: gold,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: InkWell(
                      onTap: () => _openMemberProfile(p),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: navy,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (p.badgeType.isNotEmpty) ...[
                                const SizedBox(width: 5),
                                VerifiedBadge(type: p.badgeType),
                              ],
                            ],
                          ),
                          if (_isRealPublicProfileValue(p.role))
                            Text(
                              p.role.trim(),
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 13,
                              ),
                            ),
                          const SizedBox(height: 3),
                          if (_isRealPublicProfileValue(p.institution))
                            Text(
                              p.institution.trim(),
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          if (_isRealPublicProfileValue(p.location))
                            Text(
                              p.location.trim(),
                              style: const TextStyle(
                                color: Colors.black45,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_usingSupabase &&
                      p.userId != null &&
                      p.connectionStatus == 'accepted')
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'disconnect') _disconnectConnection(p);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'disconnect',
                          child: Text('Disconnect'),
                        ),
                      ],
                      icon: const Icon(Icons.more_horiz, color: Colors.black45),
                    ),
                ],
              ),
              if (_isRealPublicProfileValue(p.expertise))
                const SizedBox(height: 9),
              if (_isRealPublicProfileValue(p.expertise))
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 15,
                      color: blue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        p.expertise.trim(),
                        style: const TextStyle(fontSize: 12, color: blue),
                      ),
                    ),
                  ],
                ),
              const Divider(height: 20),
              if (p.connectionStatus == 'pending_incoming' && _usingSupabase)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _declineRequest(p),
                        child: const LocalizedText('Decline'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _acceptRequest(p),
                        style: FilledButton.styleFrom(backgroundColor: navy),
                        child: const LocalizedText('Accept'),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _followAction(p),
                        icon: Icon(
                          p.following ? Icons.check : Icons.add,
                          size: 17,
                        ),
                        label: LocalizedText(
                          p.following ? 'Following' : 'Follow',
                        ),
                        style: OutlinedButton.styleFrom(foregroundColor: navy),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: p.connectionStatus == 'accepted'
                            ? null
                            : () => _connectionAction(p),
                        icon: Icon(
                          p.connectionStatus == 'accepted'
                              ? Icons.check
                              : Icons.person_add_alt_1,
                          size: 17,
                        ),
                        label: LocalizedText(
                          p.connectionStatus == 'accepted'
                              ? 'Connected'
                              : p.connectionStatus == 'pending_outgoing'
                                  ? 'Request Sent'
                                  : 'Connect',
                        ),
                        style: FilledButton.styleFrom(backgroundColor: navy),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
}

class ProfessionalSearchScreen extends StatefulWidget {
  const ProfessionalSearchScreen({super.key});
  @override
  State<ProfessionalSearchScreen> createState() =>
      _ProfessionalSearchScreenState();
}

class _ProfessionalSearchScreenState extends State<ProfessionalSearchScreen> {
  final TextEditingController searchController = TextEditingController();
  final List<NetworkPerson> _members = [];
  bool _loading = true;
  String _error = '';
  String category = 'सभी';

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      if (!SupabaseConfig.isConfigured ||
          Supabase.instance.client.auth.currentUser == null) {
        throw Exception('वास्तविक सदस्य खोजने के लिए पहले Login करें।');
      }
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final rows = await Supabase.instance.client
          .from('profiles')
          .select(
            'user_id,full_name,role,headline,institution,about,expertise,location,avatar_url,cover_url',
          )
          .neq('user_id', uid)
          .order('full_name')
          .limit(500);
      final loaded = <NetworkPerson>[];
      for (final row in List<Map<String, dynamic>>.from(rows)) {
        final name = (row['full_name'] ?? '').toString().trim();
        final id = (row['user_id'] ?? '').toString();
        if (id.isEmpty || name.isEmpty) continue;
        final role = (row['headline'] ?? row['role'] ?? '').toString();
        loaded.add(
          NetworkPerson(
            name,
            role,
            (row['institution'] ?? '').toString(),
            (row['expertise'] ?? '').toString(),
            (row['location'] ?? '').toString(),
            userId: id,
            about: (row['about'] ?? '').toString(),
            avatarUrl: row['avatar_url']?.toString(),
            coverUrl: row['cover_url']?.toString(),
            badgeType: '',
          ),
        );
      }
      if (mounted) {
        setState(() {
          _members
            ..clear()
            ..addAll(loaded);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
          _members.clear();
        });
      }
    }
  }

  List<NetworkPerson> get results {
    final q = searchController.text.trim().toLowerCase();
    return _members.where((p) {
      final text = '${p.name} ${p.role} ${p.institution}'.toLowerCase();
      final match = q.isEmpty || text.contains(q);
      final r = p.role.toLowerCase();
      final role = category == 'सभी' ||
          (category == 'विद्यार्थी' &&
              (r.contains('student') ||
                  p.role.contains('विद्यार्थी') ||
                  p.role.contains('छात्र'))) ||
          (category == 'शिक्षक' &&
              (p.role.contains('प्राध्यापक') ||
                  p.role.contains('शिक्षक') ||
                  r.contains('teacher') ||
                  r.contains('professor'))) ||
          (category == 'शोधकर्ता' &&
              (p.role.contains('शोध') || r.contains('research'))) ||
          (category == 'आचार्य' && p.role.contains('आचार्य')) ||
          (category == 'लेखक' &&
              (p.role.contains('लेखक') ||
                  r.contains('author') ||
                  r.contains('writer')));
      return match && role;
    }).toList();
  }

  void _openMember(NetworkPerson p) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PublicProfessionalProfileScreen(person: p),
        ),
      );

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final found = results;
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(
          'व्यावसायिक अन्वेषणम्',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            onPressed: _loadMembers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: tr('नाम, पद या संस्था खोजें...'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: ['सभी', 'विद्यार्थी', 'शिक्षक', 'शोधकर्ता', 'आचार्य', 'लेखक']
                  .map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(v),
                        selected: category == v,
                        selectedColor: navy,
                        labelStyle: TextStyle(
                          color: category == v ? gold : navy,
                        ),
                        onSelected: (_) => setState(() => category = v),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'वास्तविक सदस्य',
                    style: TextStyle(fontWeight: FontWeight.bold, color: navy),
                  ),
                ),
                Text('${found.length} परिणाम'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loadMembers,
                                child: const Text('फिर प्रयास करें'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : found.isEmpty
                        ? const Center(
                            child: Text('कोई वास्तविक सदस्य नहीं मिला।'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(13, 0, 13, 18),
                            itemCount: found.length,
                            itemBuilder: (_, i) {
                              final p = found[i];
                              return Card(
                                color: Colors.white,
                                margin: const EdgeInsets.only(bottom: 9),
                                child: ListTile(
                                  onTap: () => _openMember(p),
                                  leading: CircleAvatar(
                                    backgroundColor: navy,
                                    backgroundImage:
                                        p.avatarUrl?.isNotEmpty == true
                                            ? CachedNetworkImageProvider(p.avatarUrl!)
                                            : null,
                                    child: p.avatarUrl?.isNotEmpty == true
                                        ? null
                                        : Text(
                                            p.name.substring(0, 1),
                                            style: const TextStyle(color: gold),
                                          ),
                                  ),
                                  title: Text(
                                    p.name,
                                    style: const TextStyle(
                                      color: navy,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [p.role, p.institution]
                                        .where((v) => v.trim().isNotEmpty)
                                        .join(' • '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right,
                                    color: navy,
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

String postTimeLabel(DateTime? value) {
  if (value == null) return '';
  final local = value.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);
  final hindi = appLanguage.value == 'हिन्दी' || appLanguage.value == 'संस्कृतम्';
  if (difference.isNegative || difference.inSeconds < 60) {
    return hindi ? 'अभी-अभी' : 'Just now';
  }
  if (difference.inMinutes < 60) {
    final n = difference.inMinutes;
    return hindi ? '$n मिनट पहले' : '$n min ago';
  }
  if (difference.inHours < 24 && now.day == local.day) {
    final n = difference.inHours;
    return hindi ? '$n घंटे पहले' : '$n hr ago';
  }
  final yesterday = DateTime(now.year, now.month, now.day)
          .difference(DateTime(local.year, local.month, local.day))
          .inDays ==
      1;
  if (yesterday) return hindi ? 'कल' : 'Yesterday';
  const monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const monthsHi = [
    'जनवरी',
    'फ़रवरी',
    'मार्च',
    'अप्रैल',
    'मई',
    'जून',
    'जुलाई',
    'अगस्त',
    'सितंबर',
    'अक्टूबर',
    'नवंबर',
    'दिसंबर',
  ];
  final month = hindi ? monthsHi[local.month - 1] : monthsEn[local.month - 1];
  return '${local.day} $month ${local.year}';
}
