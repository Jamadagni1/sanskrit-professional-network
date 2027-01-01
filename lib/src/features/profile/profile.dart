part of '../../../main.dart';

class PublicProfessionalProfileScreen extends StatefulWidget {
  final NetworkPerson person;
  const PublicProfessionalProfileScreen({super.key, required this.person});
  @override
  State<PublicProfessionalProfileScreen> createState() =>
      _PublicProfessionalProfileScreenState();
}

class _PublicProfessionalProfileScreenState
    extends State<PublicProfessionalProfileScreen> {
  late NetworkPerson _profilePerson;
  bool _startingChat = false;
  bool _postsLoading = false;
  bool _followUpdating = false;
  bool _connectionUpdating = false;
  bool _blockUpdating = false;
  bool _ownProfileSaving = false;
  final ScrollController _profileScrollController = ScrollController();
  final GlobalKey _postsSectionKey = GlobalKey();
  bool _isBlockedByMe = false;
  bool _isBlockedByThem = false;
  int _followersCount = 0, _connectionsCount = 0, _postsCount = 0;
  String _followersVisibility = 'everyone';
  String _profileDetailsVisibility = 'everyone';
  String _languages = '';
  List<String> _education = [];
  List<String> _experience = [];
  List<String> _skills = [];
  List<String> _publications = [];
  List<String> _certificates = [];
  List<String> _videoPortfolio = [];
  List<String> _researchInterests = [];
  List<String> _achievements = [];
  List<Map<String, dynamic>> _memberPosts = [];

  @override
  void initState() {
    super.initState();
    _profilePerson = widget.person;
    _loadMemberPosts();
    _refreshBlockStatus();
  }

  @override
  void dispose() {
    _profileScrollController.dispose();
    super.dispose();
  }

  void _showProfileActionMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sharePublicProfile() async {
    final p = _profilePerson;
    await SharePlus.instance.share(
      ShareParams(
        text: 'Sanskrit Professional Network\n'
            '${p.name}\n'
            '${_isRealPublicProfileValue(p.role) ? '${p.role.trim()}\n' : ''}'
            '${_isRealPublicProfileValue(p.institution) ? '${p.institution.trim()}\n' : ''}'
            'Find this profile in the app by searching the name: ${p.name}',
      ),
    );
  }

  Future<void> _openProfileFollowers() async {
    final targetId = _profilePerson.userId;
    final viewerId = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser?.id
        : null;
    if (targetId == null || targetId.isEmpty || viewerId == null) return;
    try {
      final raw = await Supabase.instance.client.rpc(
        'get_visible_profile_followers',
        params: {'p_profile_id': targetId},
      );
      final result =
          raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      if (result['allowed'] != true) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Followers निजी हैं'),
            content: const Text(
              'Followers देखने के लिए कृपया इस व्यक्ति को Follow करें या Connection Request भेजें। सूची देखने की अनुमति Connection स्वीकार होने पर मिलेगी।',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _togglePublicFollow();
                },
                child: Text(_profilePerson.following ? 'Following' : 'Follow'),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _togglePublicConnection();
                },
                style: FilledButton.styleFrom(backgroundColor: navy),
                child: Text(
                  _profilePerson.connectionStatus == 'pending_outgoing'
                      ? 'Request Sent'
                      : 'Connect',
                ),
              ),
            ],
          ),
        );
        return;
      }
      final rows = List<Map<String, dynamic>>.from(
        result['followers'] as List? ?? const [],
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProfileFollowersListScreen(rows: rows),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Followers list नहीं खुल सकी: $e')),
        );
      }
    }
  }

  Future<void> _openOwnConnections() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ConnectionsScreen(initialTab: 1),
      ),
    );
  }

  Future<void> _openProfileConnections() async {
    final targetId = _profilePerson.userId;
    if (targetId == null || targetId.isEmpty || !SupabaseConfig.isConfigured) {
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileConnectionsListScreen(
          profileId: targetId,
          profileName: _profilePerson.name,
        ),
      ),
    );
  }

  Future<void> _scrollToOwnPosts() async {
    final targetContext = _postsSectionKey.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
      alignment: 0.04,
    );
  }

  void _showOwnProfileEdit() {
    final nameController = TextEditingController(text: _profilePerson.name);
    final headlineController = TextEditingController(text: _profilePerson.role);
    final institutionController =
        TextEditingController(text: _profilePerson.institution);
    final locationController =
        TextEditingController(text: _profilePerson.location);
    final expertiseController =
        TextEditingController(text: _profilePerson.expertise);
    final aboutController = TextEditingController(text: _profilePerson.about);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: headlineController,
                  decoration:
                      const InputDecoration(labelText: 'Professional Headline'),
                ),
                TextField(
                  controller: institutionController,
                  decoration: const InputDecoration(labelText: 'Institution'),
                ),
                TextField(
                  controller: expertiseController,
                  decoration: const InputDecoration(
                    labelText: 'Specialization / विशेषज्ञता',
                  ),
                ),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                TextField(
                  controller: aboutController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'About / परिचय',
                    hintText:
                        'अपने बारे में, संस्कृत के क्षेत्र में रुचि, उद्देश्य और विशेषज्ञता यहाँ लिखें।',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _ownProfileSaving
                        ? null
                        : () async {
                            final client = SupabaseConfig.isConfigured
                                ? Supabase.instance.client
                                : null;
                            final uid = client?.auth.currentUser?.id;
                            if (client == null ||
                                uid == null ||
                                _profilePerson.userId != uid) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Profile edit करने के लिए अपने account में login करें।',
                                  ),
                                ),
                              );
                              return;
                            }
                            if (mounted) setState(() => _ownProfileSaving = true);
                            setSheetState(() {});
                            try {
                              final updated = await client
                                  .from('profiles')
                                  .update({
                                    'full_name': nameController.text.trim(),
                                    'headline': headlineController.text.trim(),
                                    'institution':
                                        institutionController.text.trim(),
                                    'expertise':
                                        expertiseController.text.trim(),
                                    'location': locationController.text.trim(),
                                    'about': aboutController.text.trim(),
                                    'updated_at':
                                        DateTime.now().toUtc().toIso8601String(),
                                  })
                                  .eq('user_id', uid)
                                  .select('user_id')
                                  .maybeSingle();
                              if (updated == null) {
                                throw Exception('Profile row नहीं मिली।');
                              }
                              if (!mounted) return;
                              setState(() {
                                _profilePerson = NetworkPerson(
                                  nameController.text.trim(),
                                  headlineController.text.trim(),
                                  institutionController.text.trim(),
                                  expertiseController.text.trim(),
                                  locationController.text.trim(),
                                  userId: uid,
                                  about: aboutController.text.trim(),
                                  badgeType: _profilePerson.badgeType,
                                  avatarUrl: _profilePerson.avatarUrl,
                                  coverUrl: _profilePerson.coverUrl,
                                  connectionId: _profilePerson.connectionId,
                                  connectionStatus:
                                      _profilePerson.connectionStatus,
                                  connected: _profilePerson.connected,
                                  following: _profilePerson.following,
                                  followsMe: _profilePerson.followsMe,
                                );
                              });
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Profile successfully updated.'),
                                ),
                              );
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Profile update नहीं हुई: $e'),
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _ownProfileSaving = false);
                              }
                            }
                          },
                    icon: _ownProfileSaving
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_ownProfileSaving ? 'Saving…' : 'Save Changes'),
                    style: FilledButton.styleFrom(backgroundColor: navy),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameController.dispose();
      headlineController.dispose();
      institutionController.dispose();
      locationController.dispose();
      expertiseController.dispose();
      aboutController.dispose();
    });
  }

  List<String> _cleanStringList(dynamic raw) => ((raw as List?) ?? const [])
      .map((e) => e.toString().trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _loadMemberPosts() async {
    final id = _profilePerson.userId;
    if (id == null || id.isEmpty || !SupabaseConfig.isConfigured) return;
    setState(() => _postsLoading = true);
    try {
      final client = Supabase.instance.client;
      final viewerId = client.auth.currentUser?.id;
      Future<dynamic> safeStats() async {
        try {
          return await client
              .rpc('get_profile_network_stats', params: {'p_profile_id': id});
        } catch (e) {
          debugPrint('Profile stats RPC not available: $e');
          return <Map<String, dynamic>>[];
        }
      }

      final results = await Future.wait([
        client
            .from('profiles')
            .select(
              'user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url,followers_visibility,profile_details_visibility,skills,education,experience,publications,languages,certificates,video_portfolio,achievements',
            )
            .eq('user_id', id)
            .maybeSingle(),
        client
            .from('posts')
            .select('id,author_id,body,post_type,media_urls,created_at')
            .eq('author_id', id)
            .order('created_at', ascending: false)
            .limit(30),
        safeStats(),
        viewerId == null
            ? Future.value(null)
            : client
                .from('follows')
                .select('id')
                .eq('follower_id', viewerId)
                .eq('following_id', id)
                .maybeSingle(),
        viewerId == null
            ? Future.value(null)
            : client
                .from('connections')
                .select('id,status,requester_id,receiver_id')
                .or(
                  'and(requester_id.eq.$viewerId,receiver_id.eq.$id),and(requester_id.eq.$id,receiver_id.eq.$viewerId)',
                )
                .limit(1)
                .maybeSingle(),
      ]);
      final profile = results[0] as Map<String, dynamic>?;
      final statsRows = List<Map<String, dynamic>>.from(results[2] as List);
      final stats = statsRows.isNotEmpty ? statsRows.first : <String, dynamic>{};
      if (mounted) {
        setState(() {
          if (profile != null) {
            final name = profile['full_name']?.toString().trim();
            final headline = profile['headline']?.toString().trim();
            final role = profile['role']?.toString().trim();
            _researchInterests = _cleanStringList(profile['research_interests']);
            _education = _cleanStringList(profile['education']);
            _experience = _cleanStringList(profile['experience']);
            _skills = _cleanStringList(profile['skills']);
            _publications = _cleanStringList(profile['publications']);
            _certificates = _cleanStringList(profile['certificates']);
            _videoPortfolio = _cleanStringList(profile['video_portfolio']);
            _achievements = _cleanStringList(profile['achievements']);
            _languages = (profile['languages'] ?? '').toString().trim();
            _profileDetailsVisibility =
                (profile['profile_details_visibility'] ?? 'everyone')
                    .toString();

            _profilePerson = NetworkPerson(
              name != null && name.isNotEmpty ? name : _profilePerson.name,
              headline != null && headline.isNotEmpty
                  ? headline
                  : (role != null && role.isNotEmpty
                      ? role
                      : _profilePerson.role),
              profile['institution']?.toString() ?? _profilePerson.institution,
              _researchInterests.isNotEmpty
                  ? _researchInterests.join(' • ')
                  : (profile['expertise'] ?? '').toString(),
              (profile['location'] ?? '').toString(),
              userId: _profilePerson.userId,
              about: (profile['about'] ?? '').toString(),
              badgeType: _profilePerson.badgeType,
              avatarUrl: profile['avatar_url']?.toString(),
              coverUrl: profile['cover_url']?.toString(),
              connectionId: _profilePerson.connectionId,
              connectionStatus: _profilePerson.connectionStatus,
              connected: _profilePerson.connected,
              following: _profilePerson.following,
              followsMe: _profilePerson.followsMe,
            );
          }
          _memberPosts = List<Map<String, dynamic>>.from(results[1]);
          _followersCount = (stats['followers_count'] as num?)?.toInt() ?? 0;
          _followersVisibility =
              (profile?['followers_visibility'] ?? 'everyone').toString();
          _connectionsCount =
              (stats['connections_count'] as num?)?.toInt() ?? 0;
          _postsCount =
              (stats['posts_count'] as num?)?.toInt() ?? _memberPosts.length;
          _profilePerson.following = results[3] != null;
          final relation = results[4] as Map<String, dynamic>?;
          final rawStatus = relation?['status']?.toString() ?? 'none';
          final outgoing =
              relation != null && relation['requester_id'] == viewerId;
          _profilePerson.connectionId = relation?['id']?.toString();
          _profilePerson.connectionStatus = rawStatus == 'pending'
              ? (outgoing ? 'pending_outgoing' : 'pending_incoming')
              : rawStatus;
          _profilePerson.connected = rawStatus == 'accepted';
        });
      }
    } catch (e) {
      debugPrint('Public profile posts load error: $e');
    } finally {
      if (mounted) setState(() => _postsLoading = false);
    }
  }

  bool _canViewFullDetails({required bool isOwnProfile}) {
    if (isOwnProfile) return true;
    switch (_profileDetailsVisibility) {
      case 'only_me':
        return false;
      case 'connections':
        return _profilePerson.connected;
      case 'everyone':
      default:
        return true;
    }
  }

  void _openFullProfileDetailsSheet({required bool isOwnProfile}) {
    final canView = _canViewFullDetails(isOwnProfile: isOwnProfile);
    final p = _profilePerson;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: cream,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
          children: [
            Text(
              '${p.name} • ${tr('View Full Profile Details')}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 14),
            if (!canView)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: Text(
                  _profileDetailsVisibility == 'connections'
                      ? 'यह सदस्य अपनी विस्तृत प्रोफ़ाइल जानकारी केवल Connections को दिखाता है।'
                      : 'यह सदस्य अपनी विस्तृत प्रोफ़ाइल जानकारी निजी रखता है।',
                  style: const TextStyle(color: Colors.black54),
                ),
              )
            else ...[
              if (_isRealPublicProfileValue(p.about))
                _publicSection('प्रोफ़ाइल परिचय', p.about.trim()),
              if (_languages.isNotEmpty)
                _publicSection('भाषाएँ | Languages', _languages),
              _publicListSection(
                'Education | शिक्षा',
                Icons.school_outlined,
                _education,
              ),
              _publicListSection(
                'Experience | अनुभव',
                Icons.work_outline,
                _experience,
              ),
              _publicListSection(
                'Skills | कौशल',
                Icons.auto_awesome_outlined,
                _skills,
              ),
              _publicListSection(
                'Publications | प्रकाशन',
                Icons.menu_book_outlined,
                _publications,
              ),
              _publicListSection(
                'Certificates | प्रमाणपत्र',
                Icons.workspace_premium_outlined,
                _certificates,
              ),
              _publicListSection(
                'Research Interests | शोध रुचियाँ',
                Icons.lightbulb_outline,
                _researchInterests,
              ),
              _publicListSection(
                'Achievements | उपलब्धियाँ',
                Icons.emoji_events_outlined,
                _achievements,
              ),
              if (_videoPortfolio.isNotEmpty)
                _publicVideoPortfolioSection(_videoPortfolio),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fullProfileDetailsBox({required bool isOwnProfile}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () =>
                _openFullProfileDetailsSheet(isOwnProfile: isOwnProfile),
            icon: const Icon(Icons.assignment_ind_outlined),
            label: const LocalizedText('View Full Profile Details'),
          ),
        ),
      );

  Future<void> _openExternalLink(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme)) {
      _showProfileActionMessage('लिंक सही नहीं है।');
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showProfileActionMessage('लिंक नहीं खुल सका: $e');
    }
  }

  Future<void> _togglePublicFollow() async {
    if (_followUpdating) return;
    final p = _profilePerson;
    final client =
        SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || p.userId == null || p.userId == uid) {
      _showProfileActionMessage('Follow करने के लिए अपने account में login करें।');
      return;
    }
    setState(() => _followUpdating = true);
    try {
      final existing = await client
          .from('follows')
          .select('id')
          .eq('follower_id', uid)
          .eq('following_id', p.userId!)
          .maybeSingle();
      if (existing != null) {
        await client
            .from('follows')
            .delete()
            .eq('follower_id', uid)
            .eq('following_id', p.userId!);
        p.following = false;
      } else {
        await client.from('follows').upsert(
          {'follower_id': uid, 'following_id': p.userId},
          onConflict: 'follower_id,following_id',
          ignoreDuplicates: true,
        );
        p.following = true;
      }
      if (mounted) setState(() {});
      await _loadMemberPosts();
    } catch (e) {
      _showProfileActionMessage('Follow update nahi hua: $e');
    } finally {
      if (mounted) setState(() => _followUpdating = false);
    }
  }

  Future<void> _togglePublicConnection() async {
    final p = _profilePerson;
    if (_connectionUpdating || p.connected) return;
    final client =
        SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null || p.userId == null || p.userId == uid) {
      _showProfileActionMessage(
        'Connection के लिए अपने account में login करें।',
      );
      return;
    }
    setState(() => _connectionUpdating = true);
    try {
      final outgoing = await client
          .from('connections')
          .select('id,status')
          .eq('requester_id', uid)
          .eq('receiver_id', p.userId!)
          .maybeSingle();
      final incoming = await client
          .from('connections')
          .select('id,status')
          .eq('requester_id', p.userId!)
          .eq('receiver_id', uid)
          .maybeSingle();

      if (outgoing != null) {
        final id = outgoing['id'].toString();
        final status = outgoing['status']?.toString();
        if (status == 'accepted') {
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else if (status == 'pending') {
          final cancelled = await client
              .from('connections')
              .delete()
              .eq('id', id)
              .eq('requester_id', uid)
              .eq('status', 'pending')
              .select('id')
              .maybeSingle();
          if (cancelled == null) {
            throw Exception(
              'Request cancel नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।',
            );
          }
          p.connectionId = null;
          p.connectionStatus = 'none';
          p.connected = false;
        } else {
          final updated = await client
              .from('connections')
              .update({
                'status': 'pending',
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              })
              .eq('id', id)
              .eq('requester_id', uid)
              .select('id,status')
              .maybeSingle();
          if (updated == null) {
            throw Exception('Request दोबारा नहीं भेजी जा सकी।');
          }
          p.connectionId = id;
          p.connectionStatus = 'pending_outgoing';
          p.connected = false;
        }
      } else if (incoming != null) {
        final id = incoming['id'].toString();
        final status = incoming['status']?.toString();
        if (status == 'pending') {
          final accepted = await client
              .from('connections')
              .update({
                'status': 'accepted',
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              })
              .eq('id', id)
              .eq('receiver_id', uid)
              .eq('status', 'pending')
              .select('id,status')
              .maybeSingle();
          if (accepted == null || accepted['status'] != 'accepted') {
            throw Exception(
              'Request accept नहीं हुई। कृपया refresh करके दोबारा प्रयास करें।',
            );
          }
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else if (status == 'accepted') {
          p.connectionId = id;
          p.connectionStatus = 'accepted';
          p.connected = true;
        } else {
          await client
              .from('connections')
              .delete()
              .eq('id', id)
              .eq('receiver_id', uid)
              .eq('status', 'declined');
          final row = await client
              .from('connections')
              .insert({
                'requester_id': uid,
                'receiver_id': p.userId,
                'status': 'pending',
              })
              .select('id')
              .single();
          p.connectionId = row['id'].toString();
          p.connectionStatus = 'pending_outgoing';
          p.connected = false;
        }
      } else {
        final row = await client
            .from('connections')
            .insert({
              'requester_id': uid,
              'receiver_id': p.userId,
              'status': 'pending',
            })
            .select('id')
            .single();
        p.connectionId = row['id'].toString();
        p.connectionStatus = 'pending_outgoing';
        p.connected = false;
      }
      if (mounted) setState(() {});
      await _loadMemberPosts();
    } catch (e) {
      _showProfileActionMessage('Connection update nahi hua: $e');
    } finally {
      if (mounted) setState(() => _connectionUpdating = false);
    }
  }

  Future<void> _refreshBlockStatus() async {
    final client =
        SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null || uid == null || otherId == null || uid == otherId) {
      return;
    }
    try {
      final mine = await client
          .from('user_blocks')
          .select('blocker_id')
          .eq('blocker_id', uid)
          .eq('blocked_id', otherId)
          .maybeSingle();
      final theirs = await client
          .from('user_blocks')
          .select('blocker_id')
          .eq('blocker_id', otherId)
          .eq('blocked_id', uid)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _isBlockedByMe = mine != null;
        _isBlockedByThem = theirs != null;
      });
    } catch (e) {
      debugPrint('Block status load failed: $e');
    }
  }

  Future<void> _setPublicBlock(bool shouldBlock) async {
    if (_blockUpdating) return;
    final client =
        SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null || uid == null || otherId == null || uid == otherId) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(shouldBlock ? 'Block this user?' : 'Unblock this user?'),
        content: Text(
          shouldBlock
              ? 'यह सदस्य आपको connection request या message नहीं भेज पाएगा। आप दोनों के बीच नया connection भी नहीं बनेगा।'
              : 'यह सदस्य फिर से आपसे संपर्क कर सकेगा।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(shouldBlock ? 'Block' : 'Unblock'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _blockUpdating = true);
    try {
      if (shouldBlock) {
        final existingBlock = await client
            .from('user_blocks')
            .select('blocker_id')
            .eq('blocker_id', uid)
            .eq('blocked_id', otherId)
            .maybeSingle();
        if (existingBlock == null) {
          await client
              .from('user_blocks')
              .insert({'blocker_id': uid, 'blocked_id': otherId});
        }
        await client.from('connections').delete().or(
              'and(requester_id.eq.$uid,receiver_id.eq.$otherId),and(requester_id.eq.$otherId,receiver_id.eq.$uid)',
            );
        await client
            .from('follows')
            .delete()
            .eq('follower_id', uid)
            .eq('following_id', otherId);
      } else {
        await client
            .from('user_blocks')
            .delete()
            .eq('blocker_id', uid)
            .eq('blocked_id', otherId);
      }
      if (!mounted) return;
      setState(() {
        _isBlockedByMe = shouldBlock;
        if (shouldBlock) {
          _profilePerson.connected = false;
          _profilePerson.connectionId = null;
          _profilePerson.connectionStatus = 'none';
          _profilePerson.following = false;
        }
      });
      _showProfileActionMessage(
        shouldBlock ? 'यूज़र ब्लॉक कर दिया गया।' : 'यूज़र अनब्लॉक कर दिया गया।',
      );
      if (!shouldBlock) await _refreshBlockStatus();
    } catch (e) {
      _showProfileActionMessage('Block setting update नहीं हुई: $e');
    } finally {
      if (mounted) setState(() => _blockUpdating = false);
    }
  }

  Future<void> _disconnectPublicConnection() async {
    final client =
        SupabaseConfig.isConfigured ? Supabase.instance.client : null;
    final uid = client?.auth.currentUser?.id;
    final otherId = _profilePerson.userId;
    if (client == null ||
        uid == null ||
        otherId == null ||
        !_profilePerson.connected) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Disconnect?'),
        content: Text(
          '${_profilePerson.name} को अपनी Connections list से हटाना चाहते हैं?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _connectionUpdating = true);
    try {
      await client
          .from('connections')
          .delete()
          .or(
            'and(requester_id.eq.$uid,receiver_id.eq.$otherId),and(requester_id.eq.$otherId,receiver_id.eq.$uid)',
          )
          .eq('status', 'accepted');
      if (!mounted) return;
      setState(() {
        _profilePerson.connected = false;
        _profilePerson.connectionId = null;
        _profilePerson.connectionStatus = 'none';
      });
      _showProfileActionMessage('Connection हटा दिया गया।');
    } catch (e) {
      _showProfileActionMessage('Disconnect नहीं हो सका: $e');
    } finally {
      if (mounted) setState(() => _connectionUpdating = false);
    }
  }

  Future<void> _startChat() async {
    final person = _profilePerson;
    final client = Supabase.instance.client;
    final currentUser = client.auth.currentUser;

    if (currentUser == null) {
      _showProfileActionMessage('Chat शुरू करने के लिए पहले Login करें।');
      return;
    }
    if (person.userId == null || person.userId!.isEmpty) {
      _showProfileActionMessage('इस सदस्य की वास्तविक प्रोफ़ाइल उपलब्ध नहीं है।');
      return;
    }
    if (person.userId == currentUser.id) {
      _showProfileActionMessage('आप अपनी ही Profile से Chat शुरू नहीं कर सकते।');
      return;
    }

    setState(() => _startingChat = true);
    try {
      if (!await _hasAcceptedConnection(currentUser.id, person.userId!)) {
        _showProfileActionMessage('पहले Connection request स्वीकार होनी चाहिए।');
        return;
      }
      String? conversationId;

      final myMemberships = await client
          .from('conversation_members')
          .select('conversation_id')
          .eq('user_id', currentUser.id);

      final myConversationIds = myMemberships
          .map((row) => row['conversation_id'].toString())
          .toSet()
          .toList();

      if (myConversationIds.isNotEmpty) {
        final matchingMemberships = await client
            .from('conversation_members')
            .select('conversation_id')
            .eq('user_id', person.userId!)
            .inFilter('conversation_id', myConversationIds)
            .limit(1);
        if (matchingMemberships.isNotEmpty) {
          conversationId =
              matchingMemberships.first['conversation_id'].toString();
        }
      }

      if (conversationId == null) {
        final created = await client
            .from('conversations')
            .insert({'created_by': currentUser.id})
            .select('id')
            .single();
        conversationId = created['id'].toString();

        await client.from('conversation_members').insert([
          {'conversation_id': conversationId, 'user_id': currentUser.id},
          {'conversation_id': conversationId, 'user_id': person.userId},
        ]);
      }

      if (!mounted) return;
      final chat = DemoChat(
        person.name,
        person.role,
        '',
        'अब',
        0,
        navy,
        conversationId: conversationId,
        otherUserId: person.userId,
        avatarUrl: person.avatarUrl,
      );
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SupabaseChatScreen(chat: chat)),
      );
    } catch (e) {
      _showProfileActionMessage('Chat शुरू नहीं हो पाई: $e');
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  void _showAvatarPreview() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(18),
        child: Stack(
          children: [
            InteractiveViewer(
              child: _profilePerson.avatarUrl != null &&
                      _profilePerson.avatarUrl!.isNotEmpty
                  ? appCachedNetworkImageProvider(
                      _profilePerson.avatarUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person, color: gold, size: 100),
                    )
                  : Center(
                      child: Text(
                        _profilePerson.name.isEmpty
                            ? '?'
                            : _profilePerson.name.substring(0, 1),
                        style: const TextStyle(fontSize: 90, color: gold),
                      ),
                    ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _profilePerson;
    final currentUid = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser?.id
        : null;
    final isOwnProfile = currentUid != null && p.userId == currentUid;
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText('Professional Profile'),
        actions: [
          IconButton(
            tooltip: tr('Share profile'),
            onPressed: _sharePublicProfile,
            icon: const Icon(Icons.share_outlined),
          ),
          if (p.userId != null &&
              p.userId != Supabase.instance.client.auth.currentUser?.id)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'block') _setPublicBlock(true);
                if (value == 'unblock') _setPublicBlock(false);
                if (value == 'disconnect') _disconnectPublicConnection();
              },
              itemBuilder: (_) => [
                if (_profilePerson.connected)
                  const PopupMenuItem(
                    value: 'disconnect',
                    child: Text('Disconnect'),
                  ),
                PopupMenuItem(
                  value: _isBlockedByMe ? 'unblock' : 'block',
                  child: Text(_isBlockedByMe ? 'Unblock User' : 'Block User'),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        controller: _profileScrollController,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: p.coverUrl == null || p.coverUrl!.isEmpty
                    ? null
                    : () => showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            backgroundColor: Colors.black,
                            child: InteractiveViewer(
                              child: appCachedNetworkImageProvider(
                                p.coverUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.white,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                child: Container(
                  height: 138,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [navy, blue]),
                    image: p.coverUrl == null || p.coverUrl!.isEmpty
                        ? null
                        : DecorationImage(
                            image: CachedNetworkImageProvider(p.coverUrl!),
                            fit: BoxFit.cover,
                          ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(22),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                bottom: -43,
                child: GestureDetector(
                  onTap: _showAvatarPreview,
                  child: CircleAvatar(
                    radius: 49,
                    backgroundColor: gold,
                    child: CircleAvatar(
                      radius: 45,
                      backgroundColor: navy,
                      backgroundImage:
                          p.avatarUrl == null || p.avatarUrl!.isEmpty
                              ? null
                              : CachedNetworkImageProvider(p.avatarUrl!),
                      child: p.avatarUrl == null || p.avatarUrl!.isEmpty
                          ? Text(
                              p.name.isEmpty ? '?' : p.name.substring(0, 1),
                              style: const TextStyle(
                                fontSize: 38,
                                color: gold,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: 18,
                bottom: 12,
                child: Icon(Icons.public, color: gold, size: 25),
              ),
            ],
          ),
          const SizedBox(height: 54),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                    ),
                    if (p.badgeType.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      VerifiedBadge(type: p.badgeType),
                    ],
                  ],
                ),
                const SizedBox(height: 7),
                const SanskritLoverBadge(),
                if (p.badgeType.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  VerifiedBadge(type: p.badgeType, showLabel: true),
                  const SizedBox(height: 5),
                  const LocalizedText(
                    'पद-आधारित परिचय बैज',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
                const SizedBox(height: 4),
                if (_isRealPublicProfileValue(p.role))
                  Text(
                    p.role.trim(),
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                  ),
                if (_isRealPublicProfileValue(p.expertise))
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.interests_outlined,
                          size: 15,
                          color: Colors.black54,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            p.expertise.trim(),
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_isRealPublicProfileValue(p.location))
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: Colors.black54,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            p.location.trim(),
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _publicStat(
                      '$_connectionsCount',
                      'Connections',
                      onTap: isOwnProfile
                          ? _openOwnConnections
                          : _openProfileConnections,
                    ),
                    const SizedBox(width: 22),
                    _publicStat(
                      '$_followersCount',
                      'Followers',
                      onTap: _openProfileFollowers,
                    ),
                    const SizedBox(width: 22),
                    _publicStat(
                      '$_postsCount',
                      'Posts',
                      onTap: _scrollToOwnPosts,
                    ),
                  ],
                ),
                if (isOwnProfile) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _ownProfileSaving ? null : _showOwnProfileEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profile'),
                    ),
                  ),
                ],
                const SizedBox(height: 21),
                if (_isBlockedByThem)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'इस सदस्य ने आपको ब्लॉक किया है।',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (_isBlockedByMe)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'आपने इस सदस्य को ब्लॉक किया है। ऊपर ⋮ से Unblock कर सकते हैं।',
                      style: TextStyle(color: navy, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (p.userId != null &&
                    p.userId != Supabase.instance.client.auth.currentUser?.id &&
                    !_isBlockedByMe &&
                    !_isBlockedByThem) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: navy,
                      ),
                      onPressed: _startingChat ? null : _startChat,
                      icon: _startingChat
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chat_bubble_outline_rounded),
                      label: Text(_startingChat ? 'Opening Chat…' : 'Chat'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _followUpdating ? null : _togglePublicFollow,
                          icon: Icon(p.following ? Icons.check : Icons.add),
                          label: Text(p.following ? 'Following' : 'Follow'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: navy),
                          onPressed: _connectionUpdating || p.connected
                              ? null
                              : _togglePublicConnection,
                          icon: Icon(
                            p.connected
                                ? Icons.check
                                : p.connectionStatus == 'pending_outgoing'
                                    ? Icons.hourglass_top_rounded
                                    : Icons.person_add_alt_1,
                          ),
                          label: Text(
                            _connectionUpdating
                                ? 'Please wait…'
                                : p.connected
                                    ? 'Connected'
                                    : p.connectionStatus == 'pending_outgoing'
                                        ? 'Request Sent'
                                        : p.connectionStatus ==
                                                'pending_incoming'
                                            ? 'Accept Request'
                                            : 'Connect',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                _fullProfileDetailsBox(isOwnProfile: isOwnProfile),
                const SizedBox(height: 4),
                Container(
                  key: _postsSectionKey,
                  alignment: Alignment.centerLeft,
                  child: const LocalizedText(
                    'Posts & Updates',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                if (_postsLoading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (!_postsLoading && _memberPosts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'इस सदस्य की अभी कोई सार्वजनिक पोस्ट नहीं है।',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                ..._memberPosts.map(
                  (post) => _OwnProfilePostCard(
                    post: post,
                    authorName: p.name,
                    avatarUrl: p.avatarUrl,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _publicStat(String value, String label, {VoidCallback? onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              Text(
                tr(label),
                style: TextStyle(
                  fontSize: 11,
                  color: onTap == null ? Colors.black54 : blue,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _publicSection(String title, String value) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: navy),
            ),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(height: 1.4)),
          ],
        ),
      );

  Widget _publicListSection(String title, IconData icon, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: blue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, color: navy),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('• $item', style: const TextStyle(height: 1.35)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _publicVideoPortfolioSection(List<String> urls) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.ondemand_video_outlined, size: 18, color: blue),
                SizedBox(width: 8),
                Text(
                  'Video Portfolio (YouTube Links)',
                  style: TextStyle(fontWeight: FontWeight.bold, color: navy),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...urls.map((url) {
              if (extractYouTubeUrl(url) != null) {
                return YouTubeLinkPreviewCard(url: url, compact: true);
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: InkWell(
                  onTap: () => _openExternalLink(url),
                  child: Row(
                    children: [
                      const Icon(Icons.link, size: 18, color: navy),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          url,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: blue),
                        ),
                      ),
                      const Icon(Icons.open_in_new, size: 16, color: blue),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      );
}

class ProfileConnectionsListScreen extends StatefulWidget {
  final String profileId;
  final String profileName;
  const ProfileConnectionsListScreen({
    super.key,
    required this.profileId,
    required this.profileName,
  });

  @override
  State<ProfileConnectionsListScreen> createState() =>
      _ProfileConnectionsListScreenState();
}

class _ProfileConnectionsListScreenState
    extends State<ProfileConnectionsListScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _members = [];

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    try {
      final client = Supabase.instance.client;
      final profiles = await client.rpc(
        'get_visible_profile_connections',
        params: {'p_profile_id': widget.profileId},
      );
      if (!mounted) return;
      setState(() {
        _members = List<Map<String, dynamic>>.from(profiles as List);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${widget.profileName} • Connections')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Connections list नहीं खुल सकी: $_error',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : _members.isEmpty
                    ? const Center(
                        child: Text('अभी कोई accepted connection नहीं है।'),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _members.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final row = _members[index];
                          final name =
                              (row['full_name'] ?? 'Sanskrit Member').toString();
                          final role =
                              (row['headline'] ?? row['role'] ?? '').toString();
                          final uid = (row['user_id'] ?? '').toString();
                          final avatar = (row['avatar_url'] ?? '').toString();
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: navy,
                              foregroundColor: gold,
                              backgroundImage: avatar.isNotEmpty
                                  ? CachedNetworkImageProvider(avatar)
                                  : null,
                              child: avatar.isEmpty
                                  ? Text(
                                      name.isEmpty ? '?' : name.characters.first,
                                    )
                                  : null,
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: navy,
                              ),
                            ),
                            subtitle: Text(role),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: uid.isEmpty
                                ? null
                                : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PublicProfessionalProfileScreen(
                                          person: NetworkPerson(
                                            name,
                                            role,
                                            (row['institution'] ?? '')
                                                .toString(),
                                            (row['expertise'] ?? '').toString(),
                                            (row['location'] ?? '').toString(),
                                            userId: uid,
                                            avatarUrl:
                                                avatar.isEmpty ? null : avatar,
                                            badgeType: '',
                                          ),
                                        ),
                                      ),
                                    ),
                          );
                        },
                      ),
      );
}

class ProfileFollowersListScreen extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  const ProfileFollowersListScreen({super.key, required this.rows});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Followers')),
        body: rows.isEmpty
            ? const Center(child: Text('अभी कोई follower नहीं है।'))
            : ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final name =
                      (row['full_name'] ?? 'Sanskrit Member').toString();
                  final role =
                      (row['headline'] ?? row['role'] ?? '').toString();
                  final uid = (row['user_id'] ?? '').toString();
                  final avatar = (row['avatar_url'] ?? '').toString();
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: navy,
                      foregroundColor: gold,
                      backgroundImage: avatar.isNotEmpty
                          ? CachedNetworkImageProvider(avatar)
                          : null,
                      child: avatar.isEmpty
                          ? Text(name.isEmpty ? '?' : name.characters.first)
                          : null,
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: navy,
                      ),
                    ),
                    subtitle: Text(role),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: uid.isEmpty
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PublicProfessionalProfileScreen(
                                  person: NetworkPerson(
                                    name,
                                    role,
                                    (row['institution'] ?? '').toString(),
                                    (row['about'] ?? '').toString(),
                                    (row['location'] ?? '').toString(),
                                    userId: uid,
                                    avatarUrl: avatar.isEmpty ? null : avatar,
                                    badgeType: '',
                                  ),
                                ),
                              ),
                            ),
                  );
                },
              ),
      );
}

class ProfessionalProfileScreen extends StatefulWidget {
  const ProfessionalProfileScreen({super.key});
  @override
  State<ProfessionalProfileScreen> createState() =>
      _ProfessionalProfileScreenState();
}

class _ProfessionalProfileScreenState extends State<ProfessionalProfileScreen> {
  String? _profileEmail;
  bool _profileLoading = false;
  bool _profileSaving = false;
  String? _avatarUrl;
  String? _coverUrl;
  String _designationBadge = '';
  String _followersVisibility = 'everyone';
  String _connectionsVisibility = 'everyone';
  String _profileDetailsVisibility = 'everyone';
  int _followersCount = 0;
  int _connectionsCount = 0;
  int _postsCount = 0;
  bool _mediaUploading = false;
  bool _ownPostsLoading = false;
  List<Map<String, dynamic>> _ownPosts = [];

  Future<void> _loadOwnPosts() async {
    final user = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;
    if (user == null) return;
    if (mounted) setState(() => _ownPostsLoading = true);
    try {
      final rows = await Supabase.instance.client
          .from('posts')
          .select('id,body,post_type,media_urls,created_at,author_id')
          .eq('author_id', user.id)
          .order('created_at', ascending: false)
          .limit(30);
      if (mounted) {
        setState(() => _ownPosts = List<Map<String, dynamic>>.from(rows));
      }
    } catch (e) {
      debugPrint('Own posts load failed: $e');
    } finally {
      if (mounted) setState(() => _ownPostsLoading = false);
    }
  }

  Future<void> _refreshProfileStats() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final client = Supabase.instance.client;
      final stats = await client.rpc(
        'get_profile_network_stats',
        params: {'p_profile_id': user.id},
      );
      final row = stats is List && stats.isNotEmpty
          ? Map<String, dynamic>.from(stats.first as Map)
          : <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _followersCount = (row['followers_count'] as num?)?.toInt() ?? 0;
        _connectionsCount = (row['connections_count'] as num?)?.toInt() ?? 0;
        _postsCount = (row['posts_count'] as num?)?.toInt() ?? 0;
      });
    } catch (e) {
      debugPrint('Profile stats load error: $e');
    }
  }

  Future<void> _pickProfileImage({required bool cover}) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo upload ke liye pehle login karein.')),
      );
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined, color: navy),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: navy),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: cover ? 1280 : 720,
    );
    if (file == null) return;
    setState(() => _mediaUploading = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last.toLowerCase();
      final safeExt = ['jpg', 'jpeg', 'png', 'webp'].contains(ext) ? ext : 'jpg';
      final path =
          '${user.id}/${cover ? 'cover' : 'avatar'}_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
      final client = Supabase.instance.client;
      await client.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: safeExt == 'png'
                  ? 'image/png'
                  : (safeExt == 'webp' ? 'image/webp' : 'image/jpeg'),
            ),
          );
      final url = client.storage.from('avatars').getPublicUrl(path);
      await client.from('profiles').update({
        (cover ? 'cover_url' : 'avatar_url'): url,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
      if (!mounted) return;
      setState(() {
        if (cover) {
          _coverUrl = url;
        } else {
          _avatarUrl = url;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cover ? 'Cover photo save ho gayi.' : 'Profile photo save ho gayi.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload nahi hui: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _mediaUploading = false);
    }
  }

  Future<void> _shareMyProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile share karne ke liye login karein.')),
      );
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        text: 'Sanskrit Professional Network\n'
            '$name\n'
            '${headline.trim().isEmpty ? '' : '$headline\n'}'
            '${institution.trim().isEmpty ? '' : '$institution\n'}'
            'Profile ID: ${user.id}\n'
            'Find this profile in the app by searching the name: $name',
      ),
    );
  }

  Future<void> _saveProfilePrivacy(String kind, String value) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final column = kind == 'followers'
        ? 'followers_visibility'
        : (kind == 'connections'
            ? 'connections_visibility'
            : 'profile_details_visibility');
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({column: value})
          .eq('user_id', user.id);
      if (!mounted) return;
      setState(() {
        if (kind == 'followers') {
          _followersVisibility = value;
        } else if (kind == 'connections') {
          _connectionsVisibility = value;
        } else {
          _profileDetailsVisibility = value;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Privacy setting save nahi hui: $e')),
        );
      }
    }
  }

  void _showProfilePrivacy() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LocalizedText(
                'Profile Count Privacy',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 12),
              _privacyDropdown('Followers count', _followersVisibility, (v) async {
                await _saveProfilePrivacy('followers', v);
                setSheet(() {});
              }),
              _privacyDropdown('Connections count', _connectionsVisibility,
                  (v) async {
                await _saveProfilePrivacy('connections', v);
                setSheet(() {});
              }),
              _privacyDropdown(
                'Profile details visibility',
                _profileDetailsVisibility,
                (v) async {
                  await _saveProfilePrivacy('details', v);
                  setSheet(() {});
                },
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _privacyDropdown(
    String title,
    String value,
    ValueChanged<String> onChanged,
  ) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(title)),
            DropdownButton<String>(
              value: value,
              items: const [
                DropdownMenuItem(
                  value: 'everyone',
                  child: LocalizedText('Everyone'),
                ),
                DropdownMenuItem(
                  value: 'connections',
                  child: LocalizedText('Connections'),
                ),
                DropdownMenuItem(
                  value: 'only_me',
                  child: LocalizedText('Only me'),
                ),
              ],
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ],
        ),
      );

  @override
  void initState() {
    super.initState();
    _loadSupabaseProfile();
    _loadOwnPosts();
  }

  Future<void> _loadSupabaseProfile() async {
    if (!SupabaseConfig.isConfigured) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      if (mounted) setState(() => _profileLoading = true);

      final row = await Supabase.instance.client
          .from('profiles')
          .select(
            'full_name,role,headline,institution,location,expertise,about,avatar_url,cover_url,followers_visibility,connections_visibility,profile_details_visibility,skills,education,experience,publications,languages,certificates,video_portfolio,research_interests,achievements',
          )
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      final metadataName = user.userMetadata?['full_name']?.toString() ?? '';
      final emailName = user.email?.split('@').first ?? '';
      final savedName = (row?['full_name'] ?? '').toString().trim();

      setState(() {
        _profileEmail = user.email;
        _avatarUrl = row?['avatar_url']?.toString();
        _coverUrl = row?['cover_url']?.toString();
        _designationBadge = '';
        _followersVisibility =
            (row?['followers_visibility'] ?? 'everyone').toString();
        _connectionsVisibility =
            (row?['connections_visibility'] ?? 'everyone').toString();
        _profileDetailsVisibility =
            (row?['profile_details_visibility'] ?? 'everyone').toString();
        if (savedName.isNotEmpty) {
          name = savedName;
        } else if (metadataName.trim().isNotEmpty) {
          name = metadataName.trim();
        } else if (emailName.isNotEmpty && name == 'आपका नाम') {
          name = emailName;
        }

        final savedHeadline = (row?['headline'] ?? '').toString();
        final savedInstitution = (row?['institution'] ?? '').toString();
        final savedLocation = (row?['location'] ?? '').toString();
        final savedAbout = (row?['about'] ?? '').toString();
        final savedExpertise = (row?['expertise'] ?? '').toString();

        if (_isRealPublicProfileValue(savedHeadline)) headline = savedHeadline;
        if (_isRealPublicProfileValue(savedInstitution)) {
          institution = savedInstitution;
        }
        if (_isRealPublicProfileValue(savedLocation)) location = savedLocation;
        if (_isRealPublicProfileValue(savedAbout)) about = savedAbout;
        specialization =
            _isRealPublicProfileValue(savedExpertise) ? savedExpertise : '';
        education
          ..clear()
          ..addAll(
            (row?['education'] as List? ?? const []).map((e) => e.toString()),
          );
        experience
          ..clear()
          ..addAll(
            (row?['experience'] as List? ?? const []).map((e) => e.toString()),
          );
        skills
          ..clear()
          ..addAll(
            (row?['skills'] as List? ?? const []).map((e) => e.toString()),
          );
        publications
          ..clear()
          ..addAll(
            (row?['publications'] as List? ?? const [])
                .map((e) => e.toString()),
          );
        languages = (row?['languages'] ?? '').toString();
        certificates
          ..clear()
          ..addAll(
            (row?['certificates'] as List? ?? const [])
                .map((e) => e.toString()),
          );
        videoPortfolio
          ..clear()
          ..addAll(
            (row?['video_portfolio'] as List? ?? const [])
                .map((e) => e.toString()),
          );
        interests
          ..clear()
          ..addAll(
            (row?['research_interests'] as List? ?? const [])
                .map((e) => e.toString()),
          );
        achievements
          ..clear()
          ..addAll(
            (row?['achievements'] as List? ?? const [])
                .map((e) => e.toString()),
          );

        profileData.name = name;
        profileData.headline = headline;
        _designationBadge = '';
        profileData.institution = institution;
        profileData.location = location;
        profileData.about = about;
      });
      await _refreshProfileStats();
    } catch (e) {
      debugPrint('Profile load error: $e');
    } finally {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<bool> _saveSupabaseProfile({
    required String newName,
    required String newHeadline,
    required String newInstitution,
    required String newLocation,
    required String newAbout,
    required String newExpertise,
    required String newLanguages,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile save करने के लिए Supabase connection आवश्यक है। कोई बदलाव save नहीं हुआ।',
          ),
        ),
      );
      return false;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile save करने के लिए login आवश्यक है। कोई बदलाव save नहीं हुआ।',
          ),
        ),
      );
      return false;
    }

    setState(() => _profileSaving = true);
    try {
      final updated = await Supabase.instance.client
          .from('profiles')
          .update({
            'full_name': newName,
            'headline':
                _isRealPublicProfileValue(newHeadline) ? newHeadline : '',
            'institution':
                _isRealPublicProfileValue(newInstitution) ? newInstitution : '',
            'location':
                _isRealPublicProfileValue(newLocation) ? newLocation : '',
            'expertise':
                _isRealPublicProfileValue(newExpertise) ? newExpertise : '',
            'about': _isRealPublicProfileValue(newAbout) ? newAbout : '',
            'languages': newLanguages,
            'skills': skills,
            'education': education,
            'experience': experience,
            'publications': publications,
            'certificates': certificates,
            'video_portfolio': videoPortfolio,
            'research_interests': interests,
            'achievements': achievements,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', user.id)
          .select('user_id')
          .maybeSingle();

      if (updated == null) {
        throw Exception(
          'Profile row nahi mili. Supabase profile trigger / RLS check karein.',
        );
      }

      if (!mounted) return false;
      setState(() {
        name = newName;
        headline = _isRealPublicProfileValue(newHeadline) ? newHeadline : '';
        institution =
            _isRealPublicProfileValue(newInstitution) ? newInstitution : '';
        location = _isRealPublicProfileValue(newLocation) ? newLocation : '';
        about = _isRealPublicProfileValue(newAbout) ? newAbout : '';
        specialization =
            _isRealPublicProfileValue(newExpertise) ? newExpertise : '';
        profileData.name = name;
        profileData.headline = headline;
        _designationBadge = '';
        profileData.institution = institution;
        profileData.location = location;
        profileData.about = about;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: LocalizedText('Profile Supabase mein save ho gayi.'),
        ),
      );
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile save nahi hui: $e')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _profileSaving = false);
    }
  }

  late final ProfessionalProfileData profileData =
      _repositoryList<ProfessionalProfileData>(
    AppRepositories.instance.profiles,
    [
      ProfessionalProfileData(
        id: 'current-user-profile',
        name: '',
        headline: '',
        institution: '',
        location: '',
        about: '',
        skills: const [],
        education: const [],
        experience: const [],
        publications: const [],
      ),
    ],
  ).first;

  late String name = profileData.name;
  late String headline = profileData.headline;
  late String institution = profileData.institution;
  late String about = profileData.about;
  String specialization = '';
  late String location = profileData.location;
  String languages = '';
  late final education = profileData.education;
  late final experience = profileData.experience;
  late final skills = profileData.skills;
  late final publications = profileData.publications;
  final achievements = <String>[];
  final certificates = <String>[];
  final videoPortfolio = <String>[];
  final interests = <String>[];

  int get profileCompletion {
    final checks = [
      name.trim().isNotEmpty,
      headline.trim().isNotEmpty,
      institution.trim().isNotEmpty,
      about.trim().isNotEmpty,
      specialization.trim().isNotEmpty,
      location.trim().isNotEmpty,
      education.isNotEmpty,
      experience.isNotEmpty,
      skills.isNotEmpty,
      publications.isNotEmpty,
      certificates.isNotEmpty,
      videoPortfolio.isNotEmpty,
    ];
    return ((checks.where((v) => v).length / checks.length) * 100).round();
  }

  void _showEdit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ProfessionalProfileEditor(
          name: name,
          headline: headline,
          institution: institution,
          about: about,
          specialization: specialization,
          location: location,
          languages: languages,
          education: education,
          experience: experience,
          skills: skills,
          publications: publications,
          certificates: certificates,
          videoPortfolio: videoPortfolio,
          interests: interests,
          achievements: achievements,
          saving: _profileSaving,
          onSave: (values) async {
            final saved = await _saveSupabaseProfile(
              newName: values['name']!,
              newHeadline: values['headline']!,
              newInstitution: values['institution']!,
              newLocation: values['location']!,
              newAbout: values['about']!,
              newExpertise: values['specialization']!,
              newLanguages: values['languages']!,
            );
            if (saved && mounted) {
              setState(() {
                specialization =
                    _isRealPublicProfileValue(values['specialization'])
                        ? values['specialization']!
                        : '';
                languages = values['languages']!;
              });
            }
            return saved;
          },
          onPortfolioChanged: _persistPortfolio,
        ),
      ),
    );
  }

  Future<void> _persistPortfolio() async {
    final user = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('profiles').update({
        'education': education,
        'experience': experience,
        'skills': skills,
        'publications': publications,
        'certificates': certificates,
        'video_portfolio': videoPortfolio,
        'research_interests': interests,
        'achievements': achievements,
        'languages': languages,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('user_id', user.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Portfolio save nahi hua: $e')),
        );
      }
    }
  }

  Future<void> _openExternalVideoLink(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasScheme ||
        !['http', 'https'].contains(uri.scheme)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('वीडियो लिंक सही नहीं है।')),
      );
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Link open nahi hua: $e')),
        );
      }
    }
  }

  void _showAvatarPreview(String displayName) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(18),
        child: Stack(
          children: [
            InteractiveViewer(
              child: _avatarUrl != null && _avatarUrl!.isNotEmpty
                  ? appCachedNetworkImageProvider(
                      _avatarUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person, color: gold, size: 100),
                    )
                  : Center(
                      child: Text(
                        displayName.isEmpty ? '?' : displayName.substring(0, 1),
                        style: const TextStyle(fontSize: 90, color: gold),
                      ),
                    ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCoverPreview() {
    if (_coverUrl == null || _coverUrl!.isEmpty) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              child: appCachedNetworkImageProvider(
                _coverUrl!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text(
                    'Cover photo load nahi hui',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: tr('Back'),
            onPressed: () => handleTabBackNavigation(context),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const LocalizedText(
            'My Profile',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: tr('Share Profile'),
              onPressed: _shareMyProfile,
              icon: const Icon(Icons.share_outlined),
            ),
          ],
        ),
        body: ListView(
          children: [
            if (_mediaUploading)
              const LinearProgressIndicator(color: gold, minHeight: 3),
            SizedBox(
              height: 187,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: _showCoverPreview,
                    child: Container(
                      height: 145,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [navy, blue]),
                        image: _coverUrl == null
                            ? null
                            : DecorationImage(
                                image: CachedNetworkImageProvider(_coverUrl!),
                                fit: BoxFit.cover,
                              ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(22),
                        ),
                      ),
                      alignment: Alignment.topRight,
                      padding: const EdgeInsets.all(12),
                      child: IconButton(
                        onPressed: _mediaUploading
                            ? null
                            : () => _pickProfileImage(cover: true),
                        icon: const Icon(
                          Icons.photo_camera_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: () => _showAvatarPreview(name),
                      onLongPress: _mediaUploading
                          ? null
                          : () => _pickProfileImage(cover: false),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: gold,
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: Colors.white,
                              backgroundImage:
                                  _avatarUrl == null || _avatarUrl!.isEmpty
                                      ? null
                                      : CachedNetworkImageProvider(_avatarUrl!),
                              child: _avatarUrl == null || _avatarUrl!.isEmpty
                                  ? const Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 34,
                                      color: navy,
                                    )
                                  : null,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Material(
                              color: gold,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _mediaUploading
                                    ? null
                                    : () => _pickProfileImage(cover: false),
                                child: const Padding(
                                  padding: EdgeInsets.all(7),
                                  child: Icon(
                                    Icons.camera_alt,
                                    size: 16,
                                    color: navy,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                      ),
                      if (_designationBadge.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        VerifiedBadge(type: _designationBadge),
                      ],
                    ],
                  ),
                  const SizedBox(height: 7),
                  const SanskritLoverBadge(),
                  if (headline.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      headline.trim(),
                      style:
                          const TextStyle(fontSize: 14, color: Colors.black87),
                    ),
                  ],
                  if (interests.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.interests_outlined,
                          size: 15,
                          color: Colors.black54,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            interests.join(' • '),
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (location.trim().isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: Colors.black54,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          location.trim(),
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_profileEmail != null && _profileEmail!.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 14,
                          color: Colors.black54,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _profileEmail!,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_profileLoading) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      minHeight: 2,
                      color: gold,
                      backgroundColor: gold.withOpacity(.15),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: navy),
                          onPressed: _showEdit,
                          icon: const Icon(Icons.edit, size: 17),
                          label: const LocalizedText('Edit Profile'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _shareMyProfile,
                        child: const LocalizedText('Share'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final uid = SupabaseConfig.isConfigured
                            ? Supabase.instance.client.auth.currentUser?.id
                            : null;
                        if (uid == null) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PublicProfessionalProfileScreen(
                              person: NetworkPerson(
                                name,
                                headline,
                                institution,
                                about,
                                location,
                                userId: uid,
                                avatarUrl: _avatarUrl,
                                coverUrl: _coverUrl,
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_ind_outlined),
                      label: const LocalizedText('View Full Profile Details'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: LocalizedText(
                                'Profile Strength',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: navy,
                                ),
                              ),
                            ),
                            LocalizedText(
                              '$profileCompletion%',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: blue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: profileCompletion / 100,
                            minHeight: 8,
                            backgroundColor: gold.withOpacity(.18),
                            color: blue,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const LocalizedText(
                          'अपनी शिक्षा, कौशल, प्रमाणपत्र और portfolio जोड़कर profile पूरी करें।',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      _stat(
                        '$_connectionsCount',
                        'Connections',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const ConnectionsScreen(initialTab: 1),
                          ),
                        ),
                      ),
                      const SizedBox(width: 28),
                      _stat(
                        '$_followersCount',
                        'Followers',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const ConnectionsScreen(initialTab: 2),
                          ),
                        ),
                      ),
                      const SizedBox(width: 28),
                      _stat(
                        '$_postsCount',
                        'Posts',
                        onTap: () {
                          final uid = SupabaseConfig.isConfigured
                              ? Supabase.instance.client.auth.currentUser?.id
                              : null;
                          if (uid == null) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PublicProfessionalProfileScreen(
                                person: NetworkPerson(
                                  name,
                                  headline,
                                  institution,
                                  about,
                                  location,
                                  userId: uid,
                                  avatarUrl: _avatarUrl,
                                  coverUrl: _coverUrl,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Count privacy',
                        onPressed: _showProfilePrivacy,
                        icon: const Icon(Icons.lock_outline, color: navy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const LocalizedText(
                    'My Posts & Updates',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  if (_ownPostsLoading)
                    const LinearProgressIndicator(minHeight: 2),
                  if (!_ownPostsLoading && _ownPosts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: LocalizedText(
                        'आपकी प्रकाशित पोस्ट यहाँ दिखाई देंगी।',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                  ..._ownPosts.map(
                    (post) => _OwnProfilePostCard(
                      post: post,
                      authorName: name,
                      avatarUrl: _avatarUrl,
                    ),
                  ),
                  if (videoPortfolio.isNotEmpty) ...[
                    _section(
                      tr('Video Portfolio (YouTube Links)'),
                      Icons.ondemand_video_outlined,
                      Column(
                        children: videoPortfolio
                            .where((url) => url.trim().isNotEmpty)
                            .map((url) {
                          if (extractYouTubeUrl(url) != null) {
                            return YouTubeLinkPreviewCard(
                              url: url,
                              compact: true,
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: InkWell(
                              onTap: () => _openExternalVideoLink(url),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: cream,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: gold.withOpacity(.55),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.link,
                                      color: navy,
                                      size: 26,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        url,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.open_in_new,
                                      color: blue,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  if (about.trim().isNotEmpty &&
                      !about.trim().startsWith(
                          'अपने बारे में, संस्कृत के क्षेत्र में रुचि')) ...[
                    const SizedBox(height: 12),
                    _section(
                      tr('परिचय | About'),
                      Icons.info_outline,
                      Text(about, style: const TextStyle(height: 1.45)),
                    ),
                  ],
                  if (specialization.trim().isNotEmpty) ...[
                    _section(
                      tr('विशेषज्ञता | Specialization'),
                      Icons.workspace_premium_outlined,
                      Text(specialization, style: const TextStyle(height: 1.4)),
                    ),
                  ],
                  const SizedBox(height: 36),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _stat(String value, String label, {VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              Text(
                tr(label),
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      );

  Widget _section(
    String title,
    IconData icon,
    Widget content, {
    VoidCallback? onAdd,
  }) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 13),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                if (onAdd != null)
                  IconButton(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_circle_outline, color: blue),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 5),
            content,
          ],
        ),
      );
}

class _ProfessionalProfileEditor extends StatefulWidget {
  final String name,
      headline,
      institution,
      about,
      specialization,
      location,
      languages;
  final List<String> education,
      experience,
      skills,
      publications,
      certificates,
      videoPortfolio,
      interests,
      achievements;
  final bool saving;
  final Future<bool> Function(Map<String, String>) onSave;
  final Future<void> Function() onPortfolioChanged;
  const _ProfessionalProfileEditor({
    required this.name,
    required this.headline,
    required this.institution,
    required this.about,
    required this.specialization,
    required this.location,
    required this.languages,
    required this.education,
    required this.experience,
    required this.skills,
    required this.publications,
    required this.certificates,
    required this.videoPortfolio,
    required this.interests,
    required this.achievements,
    required this.saving,
    required this.onSave,
    required this.onPortfolioChanged,
  });
  @override
  State<_ProfessionalProfileEditor> createState() =>
      _ProfessionalProfileEditorState();
}

class _ProfessionalProfileEditorState
    extends State<_ProfessionalProfileEditor> {
  late final n = TextEditingController(text: widget.name),
      h = TextEditingController(text: widget.headline),
      i = TextEditingController(text: widget.institution),
      a = TextEditingController(text: widget.about),
      sp = TextEditingController(text: widget.specialization),
      loc = TextEditingController(text: widget.location),
      lang = TextEditingController(text: widget.languages);
  late final Map<String, List<String>> lists = {
    'Education | शिक्षा': List<String>.from(widget.education),
    'Experience | अनुभव': List<String>.from(widget.experience),
    'Skills | कौशल': List<String>.from(widget.skills),
    'Publications | प्रकाशन': List<String>.from(widget.publications),
    'Certificates | प्रमाणपत्र': List<String>.from(widget.certificates),
    'Video Portfolio (YouTube Links)': List<String>.from(widget.videoPortfolio),
    'Research Interests | शोध रुचियाँ': List<String>.from(widget.interests),
    'Achievements | उपलब्धियाँ': List<String>.from(widget.achievements),
  };
  bool saving = false;

  @override
  void dispose() {
    n.dispose();
    h.dispose();
    i.dispose();
    a.dispose();
    sp.dispose();
    loc.dispose();
    lang.dispose();
    super.dispose();
  }

  Future<void> _add(String title) async {
    final c = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: LocalizedText(title),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'विवरण लिखें...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = c.text.trim();
              if (v.isNotEmpty) setState(() => lists[title]!.add(v));
              Navigator.pop(ctx);
            },
            child: const LocalizedText('Add'),
          ),
        ],
      ),
    );
    c.dispose();
  }

  Widget _listEditor(String title, IconData icon) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: blue),
                const SizedBox(width: 8),
                Expanded(
                  child: LocalizedText(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Add',
                  onPressed: () => _add(title),
                  icon: const Icon(Icons.add_circle_outline, color: blue),
                ),
              ],
            ),
            if (lists[title]!.isEmpty)
              const Padding(
                padding: EdgeInsets.only(left: 32, bottom: 5),
                child: Text(
                  'अभी कोई विवरण नहीं जोड़ा गया।',
                  style: TextStyle(color: Colors.black45, fontSize: 12),
                ),
              ),
            ...List.generate(
              lists[title]!.length,
              (index) => ListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 28),
                title: Text(lists[title]![index]),
                trailing: IconButton(
                  icon:
                      const Icon(Icons.close, size: 18, color: Colors.black45),
                  onPressed: () =>
                      setState(() => lists[title]!.removeAt(index)),
                ),
              ),
            ),
          ],
        ),
      );

  Future<void> _save() async {
    setState(() => saving = true);
    widget.education
      ..clear()
      ..addAll(lists['Education | शिक्षा']!);
    widget.experience
      ..clear()
      ..addAll(lists['Experience | अनुभव']!);
    widget.skills
      ..clear()
      ..addAll(lists['Skills | कौशल']!);
    widget.publications
      ..clear()
      ..addAll(lists['Publications | प्रकाशन']!);
    widget.certificates
      ..clear()
      ..addAll(lists['Certificates | प्रमाणपत्र']!);
    widget.videoPortfolio
      ..clear()
      ..addAll(lists['Video Portfolio (YouTube Links)']!);
    widget.interests
      ..clear()
      ..addAll(lists['Research Interests | शोध रुचियाँ']!);
    widget.achievements
      ..clear()
      ..addAll(lists['Achievements | उपलब्धियाँ']!);
    final saved = await widget.onSave({
      'name': n.text.trim(),
      'headline': h.text.trim(),
      'institution': i.text.trim(),
      'about': a.text.trim(),
      'specialization': sp.text.trim(),
      'location': loc.text.trim(),
      'languages': lang.text.trim(),
    });
    if (saved) {
      await widget.onPortfolioChanged();
      if (mounted) Navigator.pop(context);
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          backgroundColor: cream,
          foregroundColor: navy,
          title: const LocalizedText(
            'Edit Professional Profile',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const LocalizedText(
                'Basic Profile Information',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: n,
                decoration: InputDecoration(labelText: tr('पूरा नाम')),
              ),
              TextField(
                controller: h,
                decoration:
                    InputDecoration(labelText: tr('Professional Headline')),
              ),
              TextField(
                controller: i,
                decoration:
                    InputDecoration(labelText: tr('University / Institution')),
              ),
              TextField(
                controller: loc,
                decoration: InputDecoration(labelText: tr('City / Location')),
              ),
              TextField(
                controller: a,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: tr('About / परिचय'),
                  alignLabelWithHint: true,
                  hintText:
                      tr('अपने बारे में, रुचि, उद्देश्य और विशेषज्ञता लिखें।'),
                ),
              ),
              TextField(
                controller: sp,
                decoration: InputDecoration(
                  labelText: tr('Sanskrit Specialization / विशेषज्ञता'),
                ),
              ),
              TextField(
                controller: lang,
                decoration: InputDecoration(labelText: tr('Languages')),
              ),
              const SizedBox(height: 20),
              const LocalizedText(
                'Professional & Academic Details',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              const LocalizedText(
                'सभी विवरण वैकल्पिक हैं। + दबाकर एक से अधिक रिकॉर्ड जोड़ सकते हैं।',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 10),
              _listEditor('Education | शिक्षा', Icons.school_outlined),
              _listEditor('Experience | अनुभव', Icons.work_outline),
              _listEditor('Skills | कौशल', Icons.auto_awesome_outlined),
              _listEditor('Publications | प्रकाशन', Icons.menu_book_outlined),
              _listEditor(
                'Certificates | प्रमाणपत्र',
                Icons.workspace_premium_outlined,
              ),
              _listEditor(
                'Video Portfolio (YouTube Links)',
                Icons.ondemand_video_outlined,
              ),
              _listEditor(
                'Research Interests | शोध रुचियाँ',
                Icons.lightbulb_outline,
              ),
              _listEditor(
                'Achievements | उपलब्धियाँ',
                Icons.emoji_events_outlined,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: navy),
                  onPressed: saving ? null : _save,
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: LocalizedText(
                    saving ? 'Saving...' : 'Save Profile & Details',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
