part of '../../../main.dart';

const List<String> _eventCategories = [
  'सम्मेलन',
  'संगोष्ठी',
  'प्रतियोगिता',
  'कार्यशाला',
  'व्याख्यान',
  'वेबिनार',
  'सांस्कृतिक कार्यक्रम',
  'अन्य',
];

const List<String> _eventModes = ['Online', 'Offline', 'Hybrid', 'अन्य'];

(String mode, String detail) _parseEventLocation(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return ('Online', '');
  for (final mode in _eventModes) {
    if (value == mode) return (mode, '');
    if (value.startsWith('$mode • ')) {
      return (mode, value.substring(mode.length + 3).trim());
    }
  }
  return ('अन्य', value);
}

class CommunityEvent {
  final String id, title, organizer, category, date, location, description;
  final String organizerId;
  final String? bannerUrl, rawDate;
  final int interestCount, commentCount, likeCount;
  CommunityEvent({
    required this.id,
    required this.title,
    required this.organizer,
    required this.category,
    required this.date,
    required this.location,
    required this.description,
    required this.organizerId,
    this.bannerUrl,
    this.rawDate,
    this.interestCount = 0,
    this.commentCount = 0,
    this.likeCount = 0,
  });
}

class EventsCompetitionsScreen extends StatefulWidget {
  const EventsCompetitionsScreen({super.key});
  @override
  State<EventsCompetitionsScreen> createState() =>
      _EventsCompetitionsScreenState();
}

class _EventsCompetitionsScreenState extends State<EventsCompetitionsScreen> {
  String filter = 'सभी';
  bool loading = true;
  String? loadError;
  List<CommunityEvent> events = [];

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    if (!SupabaseConfig.isConfigured ||
        Supabase.instance.client.auth.currentUser == null) {
      if (mounted) {
        setState(() {
          loading = false;
          events = [];
          loadError =
              'Events देखने के लिए login और Supabase connection आवश्यक है।';
        });
      }
      return;
    }
    try {
      final c = Supabase.instance.client;
      final rows = List<Map<String, dynamic>>.from(
        await c
            .from('community_events_v289')
            .select()
            .eq('status', 'published')
            .order('created_at', ascending: false),
      );
      final ids = rows.map((r) => r['id'].toString()).toList();
      final organizers =
          rows.map((r) => r['organizer_id'].toString()).toSet().toList();
      final profiles = organizers.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('profiles')
                  .select('user_id,full_name,headline,institution')
                  .inFilter('user_id', organizers),
            );
      final pm = {for (final p in profiles) p['user_id'].toString(): p};
      final interests = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('community_event_interests_v289')
                  .select('event_id')
                  .inFilter('event_id', ids),
            );
      final comments = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('community_event_comments_v289')
                  .select('event_id')
                  .inFilter('event_id', ids),
            );
      final likes = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('community_event_likes_v289')
                  .select('event_id')
                  .inFilter('event_id', ids),
            );
      final result = rows.map((r) {
        final p = pm[r['organizer_id'].toString()] ?? {};
        final d = DateTime.tryParse('${r['event_date']}');
        return CommunityEvent(
          id: '${r['id']}',
          title: '${r['title']}',
          organizer: '${p['full_name'] ?? 'Sanskrit Member'}',
          organizerId: '${r['organizer_id']}',
          category: '${r['category'] ?? 'सम्मेलन'}',
          date: d == null
              ? '${r['event_date']}'
              : MaterialLocalizations.of(context).formatMediumDate(d),
          rawDate: r['event_date']?.toString(),
          location: '${r['location'] ?? 'Online'}',
          description: '${r['description'] ?? ''}',
          bannerUrl: r['banner_url']?.toString(),
          interestCount:
              interests.where((x) => '${x['event_id']}' == '${r['id']}').length,
          commentCount:
              comments.where((x) => '${x['event_id']}' == '${r['id']}').length,
          likeCount:
              likes.where((x) => '${x['event_id']}' == '${r['id']}').length,
        );
      }).toList();
      if (mounted) {
        setState(() {
          events = result;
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

  Future<void> _eventForm({CommunityEvent? event}) async {
    if (!SupabaseConfig.isConfigured) {
      _notice('Event publish करने के लिए Supabase connection आवश्यक है।');
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _notice('Event publish karne ke liye login karein.');
      return;
    }
    final (parsedMode, parsedDetail) = _parseEventLocation(event?.location);
    final title = TextEditingController(text: event?.title ?? '');
    final initialDate = DateTime.tryParse(event?.rawDate ?? event?.date ?? '') ??
        DateTime.now().add(const Duration(days: 1));
    DateTime selectedDate = initialDate;
    final date = TextEditingController(
      text:
          '${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
    );
    final location = TextEditingController(text: parsedDetail);
    final description = TextEditingController(text: event?.description ?? '');
    String selectedCategory = _eventCategories.contains(event?.category)
        ? (event?.category ?? 'सम्मेलन')
        : 'अन्य';
    String selectedLocation = parsedMode;
    String? banner = event?.bannerUrl;
    bool busy = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(event == null ? 'नया Event / Competition' : 'Edit Event'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    decoration:
                        const InputDecoration(labelText: 'कार्यक्रम का नाम *'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'कार्यक्रम का प्रकार *',
                    ),
                    items: _eventCategories
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialog(() => selectedCategory = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: date,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'कार्यक्रम की तिथि *',
                      hintText: 'तिथि चुनें',
                      suffixIcon: Icon(Icons.calendar_month),
                    ),
                    onTap: busy
                        ? null
                        : () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate.isBefore(now)
                                  ? now
                                  : selectedDate,
                              firstDate: DateTime(now.year - 1),
                              lastDate: now.add(const Duration(days: 3650)),
                            );
                            if (picked != null) {
                              setDialog(() {
                                selectedDate = picked;
                                date.text =
                                    '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                              });
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedLocation,
                    decoration:
                        const InputDecoration(labelText: 'कार्यक्रम का माध्यम'),
                    items: _eventModes
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialog(() => selectedLocation = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: location,
                    decoration: const InputDecoration(
                      labelText: 'स्थान / शहर / Meeting Link',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'विवरण (वैकल्पिक — YouTube link भी लिख सकते हैं)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (banner != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: appCachedNetworkImageProvider(
                        banner!,
                        height: 100,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 70,
                              maxWidth: 1080,
                            );
                            if (picked == null) return;
                            setDialog(() => busy = true);
                            try {
                              final bytes = await picked.readAsBytes();
                              final ext =
                                  picked.name.split('.').last.toLowerCase();
                              final safe = ['jpg', 'jpeg', 'png', 'webp']
                                      .contains(ext)
                                  ? ext
                                  : 'jpg';
                              final path =
                                  '${user.id}/events/${DateTime.now().microsecondsSinceEpoch}_banner.$safe';
                              await Supabase.instance.client.storage
                                  .from('post-media')
                                  .uploadBinary(
                                    path,
                                    bytes,
                                    fileOptions: FileOptions(
                                      contentType: safe == 'png'
                                          ? 'image/png'
                                          : safe == 'webp'
                                              ? 'image/webp'
                                              : 'image/jpeg',
                                      upsert: false,
                                    ),
                                  );
                              banner = Supabase.instance.client.storage
                                  .from('post-media')
                                  .getPublicUrl(path);
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Banner upload failed: $e'),
                                  ),
                                );
                              }
                            }
                            if (ctx.mounted) setDialog(() => busy = false);
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Upload / Change Banner'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx),
              child: const LocalizedText('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: navy),
              onPressed: busy
                  ? null
                  : () async {
                      final parsed = DateTime.tryParse(date.text.trim());
                      if (title.text.trim().isEmpty || parsed == null) {
                        _notice('कार्यक्रम का नाम भरें और Calendar से तिथि चुनें।');
                        return;
                      }
                      setDialog(() => busy = true);
                      try {
                        final locText = location.text.trim();
                        final formattedLocation = locText.isEmpty
                            ? selectedLocation
                            : '$selectedLocation • $locText';
                        final payload = {
                          'title': title.text.trim(),
                          'category': selectedCategory,
                          'event_date': date.text.trim(),
                          'location': formattedLocation,
                          'description': description.text.trim(),
                          'banner_url': banner,
                          'updated_at': DateTime.now().toUtc().toIso8601String(),
                        };
                        final c = Supabase.instance.client;
                        if (event == null) {
                          await c.from('community_events_v289').insert({
                            ...payload,
                            'organizer_id': user.id,
                            'status': 'published',
                          });
                        } else {
                          await c
                              .from('community_events_v289')
                              .update(payload)
                              .eq('id', event.id)
                              .eq('organizer_id', user.id);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        await _loadEvents();
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialog(() => busy = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Save nahi hua: $e')),
                          );
                        }
                      }
                    },
              child: Text(event == null ? 'Publish' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    date.dispose();
    location.dispose();
    description.dispose();
  }

  void _notice(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        events.where((e) => filter == 'सभी' || e.category == filter).toList();
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText(
          'Events & Competitions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(onPressed: _loadEvents, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => _eventForm(),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('Events load nahi hue: $loadError'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadEvents,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [navy, blue]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'संस्कृत जगत के कार्यक्रमों से जुड़ें',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'सम्मेलन, संगोष्ठी, कार्यशालाएँ और प्रतियोगिताएँ।',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 42,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: ['सभी', ..._eventCategories]
                              .map(
                                (v) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(v),
                                    selected: filter == v,
                                    selectedColor: gold.withOpacity(.35),
                                    onSelected: (_) =>
                                        setState(() => filter = v),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (visible.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'अभी कोई प्रकाशित कार्यक्रम नहीं है। + दबाकर नया कार्यक्रम जोड़ें।',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ...visible.map(
                        (e) => Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CommunityEventDetailScreen(event: e),
                              ),
                            ).then((_) => _loadEvents()),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (e.bannerUrl != null)
                                  appCachedNetworkImageProvider(
                                    e.bannerUrl!,
                                    height: 145,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox.shrink(),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(15),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Chip(
                                            label: Text(e.category),
                                            backgroundColor:
                                                gold.withOpacity(.2),
                                          ),
                                          const Spacer(),
                                          const Icon(
                                            Icons.event,
                                            color: navy,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            e.date,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: navy,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        e.title,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: navy,
                                        ),
                                      ),
                                      Text(
                                        e.organizer,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        e.description,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 16,
                                            color: blue,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              e.location,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${e.interestCount} interested • ${e.commentCount} comments',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: blue,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(10, 0, 10, 6),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.favorite_border,
                                        size: 17,
                                        color: Colors.red.shade400,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${e.likeCount}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton.icon(
                                        onPressed: () => SharePlus.instance.share(
                                          ShareParams(
                                            text:
                                                '${e.title}\n${e.description}\n${e.date} • ${e.location}\nSanskrit Professional Network',
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 17,
                                        ),
                                        label: const LocalizedText('Share'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                CommunityEventDetailScreen(
                                              event: e,
                                            ),
                                          ),
                                        ).then((_) => _loadEvents()),
                                        child: const LocalizedText(
                                          'Like / Comment',
                                        ),
                                      ),
                                      if (Supabase.instance.client.auth
                                              .currentUser?.id ==
                                          e.organizerId)
                                        PopupMenuButton<String>(
                                          tooltip: tr('Manage my event'),
                                          onSelected: (action) async {
                                            if (action == 'edit') {
                                              await _eventForm(event: e);
                                            } else if (action == 'delete') {
                                              final confirmed =
                                                  await showDialog<bool>(
                                                context: context,
                                                builder: (dialogContext) =>
                                                    AlertDialog(
                                                  title: const LocalizedText(
                                                    'Delete Event?',
                                                  ),
                                                  content: const LocalizedText(
                                                    'Are you sure you want to delete this event?',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                        dialogContext,
                                                        false,
                                                      ),
                                                      child: const LocalizedText(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    FilledButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                        dialogContext,
                                                        true,
                                                      ),
                                                      child: const LocalizedText(
                                                        'Delete',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirmed == true) {
                                                try {
                                                  final uid = Supabase.instance
                                                      .client.auth.currentUser?.id;
                                                  if (uid == null ||
                                                      uid != e.organizerId) {
                                                    return;
                                                  }
                                                  await Supabase.instance.client
                                                      .from(
                                                        'community_events_v289',
                                                      )
                                                      .delete()
                                                      .eq('id', e.id)
                                                      .eq('organizer_id', uid);
                                                } catch (error) {
                                                  _notice(
                                                    'Event delete nahi hua: $error',
                                                  );
                                                }
                                              }
                                            }
                                            if (mounted) await _loadEvents();
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: LocalizedText('Edit Event'),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child:
                                                  LocalizedText('Delete Event'),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class CommunityEventDetailScreen extends StatefulWidget {
  final CommunityEvent event;
  const CommunityEventDetailScreen({super.key, required this.event});
  @override
  State<CommunityEventDetailScreen> createState() =>
      _CommunityEventDetailScreenState();
}

class _CommunityEventDetailScreenState
    extends State<CommunityEventDetailScreen> {
  final commentController = TextEditingController();
  List<Map<String, dynamic>> comments = [], interestedMembers = [];
  bool loading = true,
      sending = false,
      interested = false,
      saved = false,
      liked = false,
      registered = false;
  int likeCount = 0, registrationCount = 0;
  String organizerHeadline = '';
  String? get _uid => Supabase.instance.client.auth.currentUser?.id;
  bool get _demo => widget.event.id.startsWith('demo-');
  bool get _owner => _uid != null && _uid == widget.event.organizerId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  void _notice(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> _load() async {
    if (_demo) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final c = Supabase.instance.client;
      final uid = _uid;
      final rows = List<Map<String, dynamic>>.from(
        await c
            .from('community_event_comments_v289')
            .select('id,author_id,body,created_at')
            .eq('event_id', widget.event.id)
            .order('created_at'),
      );
      final ids = rows.map((r) => r['author_id'].toString()).toSet().toList();
      final ps = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('profiles')
                  .select('user_id,full_name,headline,institution')
                  .inFilter('user_id', ids),
            );
      final pm = {for (final p in ps) p['user_id'].toString(): p};
      final organizer = await c
          .from('profiles')
          .select('full_name,headline,institution')
          .eq('user_id', widget.event.organizerId)
          .maybeSingle();
      final ir = List<Map<String, dynamic>>.from(
        await c
            .from('community_event_interests_v289')
            .select('user_id,message,created_at')
            .eq('event_id', widget.event.id),
      );
      final likeRows = List<Map<String, dynamic>>.from(
        await c
            .from('community_event_likes_v289')
            .select('user_id')
            .eq('event_id', widget.event.id),
      );
      final memberIds =
          ir.map((r) => r['user_id'].toString()).toSet().toList();
      final memberProfiles = memberIds.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await c
                  .from('profiles')
                  .select('user_id,full_name,headline,institution')
                  .inFilter('user_id', memberIds),
            );
      final mp = {for (final p in memberProfiles) p['user_id'].toString(): p};
      final isSaved = uid == null
          ? false
          : (await c
                  .from('saved_community_events_v289')
                  .select('event_id')
                  .eq('event_id', widget.event.id)
                  .eq('user_id', uid)
                  .maybeSingle()) !=
              null;
      final registrations = List<Map<String, dynamic>>.from(
        await c
            .from('community_event_registrations_v289')
            .select('user_id')
            .eq('event_id', widget.event.id),
      );
      if (!mounted) return;
      setState(() {
        comments = rows.map((r) {
          final p = pm[r['author_id'].toString()] ?? {};
          return {
            ...r,
            'display_name': p['full_name'] ?? 'Member',
            'display_headline': p['headline'] ?? p['institution'] ?? '',
          };
        }).toList();
        interestedMembers = ir.map((r) {
          final p = mp[r['user_id'].toString()] ?? {};
          return {
            ...r,
            'display_name': p['full_name'] ?? 'Member',
            'display_headline': p['headline'] ?? p['institution'] ?? '',
          };
        }).toList();
        organizerHeadline =
            '${organizer?['headline'] ?? organizer?['institution'] ?? ''}';
        interested = uid != null && ir.any((r) => r['user_id'] == uid);
        saved = isSaved;
        registered =
            uid != null && registrations.any((r) => r['user_id'] == uid);
        registrationCount = registrations.length;
        liked = uid != null && likeRows.any((r) => r['user_id'] == uid);
        likeCount = likeRows.length;
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => loading = false);
      debugPrint('Event detail load: $e');
    }
  }

  Future<void> _postComment() async {
    final body = commentController.text.trim();
    if (body.isEmpty) return;
    final uid = _uid;
    if (uid == null) {
      _notice('Comment karne ke liye login karein.');
      return;
    }
    setState(() => sending = true);
    try {
      await Supabase.instance.client
          .from('community_event_comments_v289')
          .insert({
        'event_id': widget.event.id,
        'author_id': uid,
        'body': body,
      });
      commentController.clear();
      await _load();
    } catch (e) {
      _notice('Comment post nahi hua: $e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _editComment(Map<String, dynamic> item) async {
    final ctl = TextEditingController(text: '${item['body']}');
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Edit Comment'),
        content: TextField(controller: ctl, minLines: 2, maxLines: 5),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (value == null || value.isEmpty) return;
    try {
      final saved = await Supabase.instance.client
          .from('community_event_comments_v289')
          .update({
            'body': value,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', item['id'])
          .eq('author_id', _uid!)
          .select('id')
          .maybeSingle();
      if (saved == null) {
        throw Exception('Permission denied or comment not found.');
      }
      await _load();
    } catch (e) {
      _notice('Comment update nahi hua: $e');
    }
  }

  Future<void> _deleteComment(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Delete comment?'),
        content: const Text('Yeh comment permanently delete ho jayega.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client
          .from('community_event_comments_v289')
          .delete()
          .eq('id', item['id'])
          .eq('author_id', _uid!);
      await _load();
    } catch (e) {
      _notice('Comment delete nahi hua: $e');
    }
  }

  Future<void> _toggleInterest() async {
    final uid = _uid;
    if (uid == null) {
      _notice('Interested hone ke liye login karein.');
      return;
    }
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(interested ? 'Interest update karein' : 'Aap interested kyun hain?'),
        content: TextField(
          controller: ctl,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Apna message likhein...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const LocalizedText('Submit'),
          ),
        ],
      ),
    );
    final msg = ctl.text.trim();
    ctl.dispose();
    if (ok != true) return;
    if (msg.isEmpty) {
      _notice('Message likhna zaroori hai.');
      return;
    }
    try {
      await Supabase.instance.client
          .from('community_event_interests_v289')
          .upsert(
        {'event_id': widget.event.id, 'user_id': uid, 'message': msg},
        onConflict: 'event_id,user_id',
      );
      await _load();
    } catch (e) {
      _notice('Interest save nahi hua: $e');
    }
  }

  Future<void> _toggleRegistration() async {
    final uid = _uid;
    if (uid == null) {
      _notice('Register करने के लिए login करें।');
      return;
    }
    try {
      final c = Supabase.instance.client;
      if (registered) {
        await c
            .from('community_event_registrations_v289')
            .delete()
            .eq('event_id', widget.event.id)
            .eq('user_id', uid);
        if (mounted) setState(() => registered = false);
        _notice('Registration cancel कर दी गई।');
      } else {
        await c.from('community_event_registrations_v289').insert({
          'event_id': widget.event.id,
          'user_id': uid,
        });
        if (mounted) setState(() => registered = true);
        _notice('आपका registration सफल रहा।');
      }
      await _load();
    } catch (e) {
      _notice('Registration नहीं हो पाया: $e');
    }
  }

  Future<void> _toggleLike() async {
    final uid = _uid;
    if (uid == null) {
      _notice('Like karne ke liye login karein.');
      return;
    }
    try {
      final c = Supabase.instance.client;
      if (liked) {
        await c
            .from('community_event_likes_v289')
            .delete()
            .eq('event_id', widget.event.id)
            .eq('user_id', uid);
        if (mounted) {
          setState(() {
            liked = false;
            likeCount = likeCount > 0 ? likeCount - 1 : 0;
          });
        }
      } else {
        await c
            .from('community_event_likes_v289')
            .insert({'event_id': widget.event.id, 'user_id': uid});
        if (mounted) {
          setState(() {
            liked = true;
            likeCount += 1;
          });
        }
      }
    } catch (e) {
      _notice('Like update nahi hua: $e');
    }
  }

  Future<void> _toggleSaved() async {
    final uid = _uid;
    if (uid == null) {
      _notice('Event save karne ke liye login karein.');
      return;
    }
    try {
      final c = Supabase.instance.client;
      if (saved) {
        await c
            .from('saved_community_events_v289')
            .delete()
            .eq('event_id', widget.event.id)
            .eq('user_id', uid);
      } else {
        await c
            .from('saved_community_events_v289')
            .insert({'event_id': widget.event.id, 'user_id': uid});
      }
      if (mounted) setState(() => saved = !saved);
    } catch (e) {
      _notice('Save status update nahi hua: $e');
    }
  }

  Future<void> _showInterested() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * .65,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Interested Members',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),
            Expanded(
              child: interestedMembers.isEmpty
                  ? const Center(child: Text('Abhi koi interested member nahi.'))
                  : ListView.builder(
                      itemCount: interestedMembers.length,
                      itemBuilder: (_, i) {
                        final m = interestedMembers[i];
                        return ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.person)),
                          title: Text('${m['display_name']}'),
                          subtitle: Text(
                            '${m['display_headline']}\n${m['message']}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _openPublicProfileFromAnywhere(
                            context,
                            name: '${m['display_name']}',
                            role: '${m['display_headline']}',
                            userId: m['user_id'].toString(),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.chat_bubble_outline),
                            onPressed: () =>
                                _startChat(m['user_id'].toString()),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startChat(String otherId) async {
    final uid = _uid;
    if (uid == null) {
      _notice('Message karne ke liye login karein.');
      return;
    }
    if (uid == otherId) {
      _notice('Yeh aapki hi profile hai.');
      return;
    }
    try {
      if (!await _hasAcceptedConnection(uid, otherId)) {
        _notice('Chat केवल accepted connection के बाद शुरू हो सकती है।');
        return;
      }
      final c = Supabase.instance.client;
      final mine = List<Map<String, dynamic>>.from(
        await c
            .from('conversation_members')
            .select('conversation_id')
            .eq('user_id', uid),
      );
      final theirs = List<Map<String, dynamic>>.from(
        await c
            .from('conversation_members')
            .select('conversation_id')
            .eq('user_id', otherId),
      );
      final theirIds =
          theirs.map((r) => r['conversation_id'].toString()).toSet();
      String? cid;
      for (final r in mine) {
        final id = r['conversation_id'].toString();
        if (theirIds.contains(id)) {
          final members = await c
              .from('conversation_members')
              .select('user_id')
              .eq('conversation_id', id);
          if (members.length == 2) {
            cid = id;
            break;
          }
        }
      }
      if (cid == null) {
        final row = await c
            .from('conversations')
            .insert({'created_by': uid})
            .select('id')
            .single();
        cid = row['id'].toString();
        await c.from('conversation_members').insert([
          {'conversation_id': cid, 'user_id': uid},
          {'conversation_id': cid, 'user_id': otherId},
        ]);
      }
      final profile = await c
              .from('profiles')
              .select('full_name,headline,institution,avatar_url')
              .eq('user_id', otherId)
              .maybeSingle() ??
          {};
      final name = '${profile['full_name'] ?? 'Member'}';
      final role = [
        '${profile['headline'] ?? ''}',
        '${profile['institution'] ?? ''}',
      ].where((x) => x.trim().isNotEmpty).join(' • ');
      final chat = DemoChat(
        name,
        role.isEmpty ? 'सदस्य' : role,
        'नई बातचीत शुरू करें',
        '',
        0,
        const Color(0xFF315A86),
        conversationId: cid,
        otherUserId: otherId,
        avatarUrl: profile['avatar_url']?.toString(),
      );
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => SupabaseChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      _notice('Chat open nahi ho saka: $e');
    }
  }

  Future<void> _deleteEvent() async {
    if (!_owner) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Delete Event?'),
        content: const Text('Event, interests aur comments delete ho jayenge.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client
          .from('community_events_v289')
          .delete()
          .eq('id', widget.event.id)
          .eq('organizer_id', _uid!);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _notice('Event delete nahi hua: $e');
    }
  }

  Future<void> _editEventFromDetail() async {
    final e = widget.event;
    final (parsedMode, parsedDetail) = _parseEventLocation(e.location);
    final title = TextEditingController(text: e.title);
    final initialDate =
        DateTime.tryParse(e.rawDate ?? e.date) ?? DateTime.now();
    DateTime selectedDate = initialDate;
    final date = TextEditingController(
      text:
          '${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
    );
    final location = TextEditingController(text: parsedDetail);
    final description = TextEditingController(text: e.description);
    String selectedCategory =
        _eventCategories.contains(e.category) ? e.category : 'अन्य';
    String selectedLocation = parsedMode;
    String? banner = e.bannerUrl;
    bool busy = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Edit Event'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    decoration:
                        const InputDecoration(labelText: 'कार्यक्रम का नाम *'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'कार्यक्रम का प्रकार *',
                    ),
                    items: _eventCategories
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialog(() => selectedCategory = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: date,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'कार्यक्रम की तिथि *',
                      suffixIcon: Icon(Icons.calendar_month),
                    ),
                    onTap: busy
                        ? null
                        : () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate.isBefore(now)
                                  ? now
                                  : selectedDate,
                              firstDate: DateTime(now.year - 1),
                              lastDate: now.add(const Duration(days: 3650)),
                            );
                            if (picked != null) {
                              setDialog(() {
                                selectedDate = picked;
                                date.text =
                                    '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                              });
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedLocation,
                    decoration:
                        const InputDecoration(labelText: 'कार्यक्रम का माध्यम'),
                    items: _eventModes
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialog(() => selectedLocation = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: location,
                    decoration: const InputDecoration(
                      labelText: 'स्थान / शहर / Meeting Link',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'विवरण (वैकल्पिक)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (banner != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: appCachedNetworkImageProvider(
                        banner!,
                        height: 90,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 70,
                              maxWidth: 1080,
                            );
                            if (picked == null) return;
                            setDialog(() => busy = true);
                            try {
                              final bytes = await picked.readAsBytes();
                              final ext =
                                  picked.name.split('.').last.toLowerCase();
                              final safe = ['jpg', 'jpeg', 'png', 'webp']
                                      .contains(ext)
                                  ? ext
                                  : 'jpg';
                              final path =
                                  '$_uid/events/${DateTime.now().microsecondsSinceEpoch}_banner.$safe';
                              await Supabase.instance.client.storage
                                  .from('post-media')
                                  .uploadBinary(
                                    path,
                                    bytes,
                                    fileOptions: FileOptions(
                                      contentType: safe == 'png'
                                          ? 'image/png'
                                          : safe == 'webp'
                                              ? 'image/webp'
                                              : 'image/jpeg',
                                    ),
                                  );
                              banner = Supabase.instance.client.storage
                                  .from('post-media')
                                  .getPublicUrl(path);
                            } catch (err) {
                              _notice('Banner upload failed: $err');
                            }
                            if (ctx.mounted) setDialog(() => busy = false);
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Change Banner'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(ctx),
              child: const LocalizedText('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: navy),
              onPressed: busy
                  ? null
                  : () async {
                      if (DateTime.tryParse(date.text.trim()) == null ||
                          title.text.trim().isEmpty) {
                        _notice('कार्यक्रम का नाम और सही तिथि भरें।');
                        return;
                      }
                      setDialog(() => busy = true);
                      try {
                        final locText = location.text.trim();
                        final formattedLocation = locText.isEmpty
                            ? selectedLocation
                            : '$selectedLocation • $locText';
                        await Supabase.instance.client
                            .from('community_events_v289')
                            .update({
                              'title': title.text.trim(),
                              'category': selectedCategory,
                              'event_date': date.text.trim(),
                              'location': formattedLocation,
                              'description': description.text.trim(),
                              'banner_url': banner,
                              'updated_at':
                                  DateTime.now().toUtc().toIso8601String(),
                            })
                            .eq('id', e.id)
                            .eq('organizer_id', _uid!);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) Navigator.pop(context);
                      } catch (err) {
                        if (ctx.mounted) setDialog(() => busy = false);
                        _notice('Event update nahi hua: $err');
                      }
                    },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    date.dispose();
    location.dispose();
    description.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final ytUrl = extractYouTubeUrl(e.description);
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText('Event Details'),
        actions: [
          IconButton(
            onPressed: _demo ? null : _toggleSaved,
            tooltip: saved ? 'Unsave Event' : 'Save Event',
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          ),
          IconButton(
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text:
                    '${e.title}\n${e.description}\n${e.date} • ${e.location}\nOrganizer: ${e.organizer}\nSanskrit Professional Network',
              ),
            ),
            icon: const Icon(Icons.share_outlined),
          ),
          if (_owner)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') _editEventFromDetail();
                if (v == 'delete') _deleteEvent();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: LocalizedText('Edit Event'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: LocalizedText('Delete Event'),
                ),
              ],
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (e.bannerUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: appCachedNetworkImageProvider(
                      e.bannerUrl!,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                Chip(
                  label: Text(e.category),
                  backgroundColor: gold.withOpacity(.2),
                ),
                Text(
                  e.title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(e.description, style: const TextStyle(height: 1.5)),
                if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl),
                const SizedBox(height: 14),
                _info(Icons.calendar_month, e.date),
                _info(Icons.location_on_outlined, e.location),
                const SizedBox(height: 16),
                const LocalizedText(
                  'Organizer',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: gold,
                      child: Icon(Icons.person, color: navy),
                    ),
                    title: Text(e.organizer),
                    subtitle: Text(organizerHeadline),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!_demo)
                          TextButton(
                            onPressed: () => _openPublicProfileFromAnywhere(
                              context,
                              name: e.organizer,
                              role: organizerHeadline,
                              userId: e.organizerId,
                            ),
                            child: const LocalizedText('Profile'),
                          ),
                        if (!_owner && !_demo)
                          IconButton(
                            onPressed: () => _startChat(e.organizerId),
                            icon: const Icon(Icons.chat_outlined),
                          ),
                      ],
                    ),
                  ),
                ),
                if (!_demo)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _toggleLike,
                          icon: Icon(
                            liked ? Icons.favorite : Icons.favorite_border,
                            color: Colors.red,
                          ),
                          label: Text('$likeCount Like${likeCount == 1 ? '' : 's'}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: _toggleRegistration,
                          child: Text(
                            registered
                                ? 'Registered ✓'
                                : 'Participate / Register',
                          ),
                        ),
                      ),
                    ],
                  ),
                if (!_demo)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$registrationCount registrations',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                if (!_demo)
                  TextButton.icon(
                    onPressed: _toggleInterest,
                    icon: const Icon(Icons.forum_outlined),
                    label: Text(
                      interested ? 'Update Interest & Comment' : 'I’m Interested',
                    ),
                  ),
                if (!_demo)
                  TextButton.icon(
                    onPressed: _showInterested,
                    icon: const Icon(Icons.people_outline),
                    label: Text('${interestedMembers.length} Interested Members'),
                  ),
                const Divider(height: 28),
                const LocalizedText(
                  'Discussion & Comments',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                if (!_demo)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          minLines: 1,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'अपना comment लिखें...',
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: sending ? null : _postComment,
                        icon: sending
                            ? const CircularProgressIndicator()
                            : const Icon(Icons.send, color: navy),
                      ),
                    ],
                  ),
                if (comments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('अभी कोई comment नहीं है।'),
                  ),
                ...comments.map(
                  (c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text('${c['display_name']}'),
                    subtitle: Text('${c['body']}'),
                    trailing: c['author_id'] == _uid
                        ? PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') _editComment(c);
                              if (v == 'delete') _deleteComment(c);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
                if (_demo)
                  const Text(
                    'यह event record live backend से जुड़ा नहीं है।',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
              ],
            ),
    );
  }

  Widget _info(IconData icon, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, color: blue, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(value)),
          ],
        ),
      );
}

class SanskritAIAssistantScreen extends StatefulWidget {
  const SanskritAIAssistantScreen({super.key});
  @override
  State<SanskritAIAssistantScreen> createState() =>
      _SanskritAIAssistantScreenState();
}

class _SanskritAIAssistantScreenState extends State<SanskritAIAssistantScreen> {
  final TextEditingController input = TextEditingController();
  final List<Map<String, String>> conversation = [];
  bool busy = false;
  final List<String> prompts = [
    '“विद्या ददाति विनयम्” का अर्थ बताइए',
    'राम शब्द का प्रथमा विभक्ति रूप बताइए',
    '“नमस्ते” का संस्कृत में प्रयोग समझाइए',
    'इस वाक्य का हिन्दी में अनुवाद करें',
  ];

  Future<void> send([String? suggested]) async {
    final question = (suggested ?? input.text).trim();
    if (question.isEmpty || busy) return;
    if (!SupabaseConfig.isConfigured ||
        Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sanskrit AI उपयोग करने के लिए login करें।'),
        ),
      );
      return;
    }
    setState(() {
      busy = true;
      conversation.add({'role': 'user', 'text': question});
      input.clear();
    });
    try {
      final result = await Supabase.instance.client.functions.invoke(
        'sanskrit-ai',
        body: {
          'messages': conversation
              .map((m) => {'role': m['role'], 'content': m['text']})
              .toList(),
        },
      );
      final data = result.data;
      final answer =
          data is Map ? (data['answer'] ?? data['error'] ?? '').toString() : '';
      if (answer.isEmpty) {
        throw Exception('AI service returned an empty response.');
      }
      if (mounted) {
        setState(() => conversation.add({'role': 'assistant', 'text': answer}));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (conversation.isNotEmpty && conversation.last['role'] == 'user') {
            conversation.removeLast();
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI उत्तर नहीं मिला: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText(
            'Sanskrit AI Assistant',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: tr('Clear chat'),
              onPressed: () => setState(() => conversation.clear()),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, blue]),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Row(
                children: [
                  Icon(Icons.auto_awesome, color: gold, size: 30),
                  SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LocalizedText(
                          'संस्कृत ज्ञान सहायक',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        LocalizedText(
                          'व्याकरण • अनुवाद • श्लोक • अध्ययन',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (conversation.isEmpty)
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const LocalizedText(
                      'नमस्कार! आज आप क्या जानना चाहते हैं?',
                      style: TextStyle(
                        color: navy,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const LocalizedText(
                      'नीचे दिए उदाहरणों में से चुनें या अपना प्रश्न लिखें।',
                    ),
                    const SizedBox(height: 16),
                    ...prompts.map(
                      (p) => Card(
                        color: Colors.white,
                        child: ListTile(
                          leading:
                              const Icon(Icons.lightbulb_outline, color: navy),
                          title: LocalizedText(
                            p,
                            style: const TextStyle(fontSize: 13),
                          ),
                          trailing:
                              const Icon(Icons.arrow_forward_ios, size: 14),
                          onTap: () => send(p),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: conversation.length + (busy ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == conversation.length) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final m = conversation[i];
                    final mine = m['role'] == 'user';
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 310),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: mine ? navy : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border:
                              mine ? null : Border.all(color: Colors.black12),
                        ),
                        child: Text(
                          m['text']!,
                          style: TextStyle(
                            color: mine ? Colors.white : navy,
                            height: 1.4,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            Container(
              padding: EdgeInsets.fromLTRB(
                12,
                9,
                12,
                MediaQuery.of(context).padding.bottom + 10,
              ),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      decoration: InputDecoration(
                        hint: const LocalizedText('अपना संस्कृत प्रश्न लिखें...'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: busy ? null : () => send(),
                    style: IconButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: gold,
                    ),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: LocalizedText(
                'AI उत्तरों को शास्त्रीय/शैक्षणिक उपयोग से पहले प्रमाणित स्रोतों से जाँचें।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ),
          ],
        ),
      );
}

class AboutPlatformScreen extends StatelessWidget {
  const AboutPlatformScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const LocalizedText(
            'About Sanskrit Professional Network',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, blue]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/sanskrit_network_logo.png',
                      width: 68,
                      height: 68,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sanskrit Professional Network',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'ज्ञानम् • संवादः • सहयोगः',
                    style: TextStyle(color: gold, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  const LocalizedText(
                    'यह मंच संस्कृत भाषा, साहित्य, व्याकरण, वेद-वेदान्त, दर्शन और भारतीय ज्ञान परंपरा से जुड़े विद्यार्थियों, शिक्षकों, शोधकर्ताओं, लेखकों, अनुवादकों और संस्थानों को एक साझा डिजिटल स्थान देता है।',
                    style: TextStyle(color: Colors.white, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _aboutSection(
              context,
              Icons.flag_outlined,
              'हमारा उद्देश्य',
              'ज्ञान का आदान-प्रदान, शैक्षणिक सहयोग और सार्थक व्यावसायिक अवसरों को सरल बनाना।',
            ),
            _aboutSection(
              context,
              Icons.visibility_outlined,
              'हमारा दृष्टिकोण',
              'एक ऐसा विश्वसनीय समुदाय जहाँ संस्कृत का अध्ययन, अध्यापन, अनुसंधान और आधुनिक उपयोग साथ-साथ आगे बढ़ें।',
            ),
            _aboutSection(
              context,
              Icons.grid_view_rounded,
              'मुख्य सुविधाएँ',
              'प्रोफ़ाइल और शैक्षणिक परिचय • पोस्ट और चर्चा • पेशेवर कनेक्शन • संदेश • नौकरी और अवसर • कार्यक्रम और प्रतियोगिताएँ • संस्कृत AI सहायक।',
            ),
            _aboutSection(
              context,
              Icons.groups_outlined,
              'हमारा समुदाय',
              'यह मंच विद्यार्थियों, आचार्यों, शिक्षकों, शोधकर्ताओं, संस्कृत संस्थानों और संस्कृत-प्रेमियों के लिए बनाया जा रहा है।',
            ),
            const SizedBox(height: 12),
            const Center(
              child: LocalizedText(
                'Version 1.0 • Sanskrit Professional Network',
                style: TextStyle(color: Colors.black45, fontSize: 11),
              ),
            ),
          ],
        ),
      );

  static Widget _aboutSection(
    BuildContext context,
    IconData icon,
    String title,
    String body,
  ) =>
      Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: navy, size: 23),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      title,
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LocalizedText(
                      body,
                      style: const TextStyle(
                        height: 1.45,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
