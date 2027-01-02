part of '../../../main.dart';

class DemoPostData {
  final String name, role, tags, mediaType, mediaLabel;
  final String? id;
  final String? authorId;
  final String? mediaUrl;
  final String? avatarUrl;
  final DateTime? createdAt;
  final bool isBackend;
  String text;
  int likes;
  final List<String> comments;
  final List<String?> commentIds;
  final List<String?> commentAuthorIds;
  bool liked;
  bool saved;
  DemoPostData({
    required this.name,
    required this.role,
    required this.text,
    required this.tags,
    this.mediaType = '',
    this.mediaLabel = '',
    this.likes = 0,
    this.liked = false,
    this.saved = false,
    this.id,
    this.authorId,
    this.mediaUrl,
    this.avatarUrl,
    this.createdAt,
    this.isBackend = false,
    List<String>? comments,
    List<String?>? commentIds,
    List<String?>? commentAuthorIds,
  })  : comments = comments ?? [],
        commentIds = commentIds ?? [],
        commentAuthorIds = commentAuthorIds ?? [];
}

class HomeFeedScreen extends StatefulWidget {
  final String? initialPostId;
  const HomeFeedScreen({super.key, this.initialPostId});
  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  String _selectedFeedFilter = 'सभी';
  String _composerKind = 'post';

  final ScrollController _feedScrollController = ScrollController();
  final Map<String, GlobalKey> _postCardKeys = <String, GlobalKey>{};
  bool _initialPostScrollScheduled = false;
  bool _showFeedTopButton = false;

  void _scrollToInitialPost() {
    final postId = widget.initialPostId;
    if (postId == null || postId.isEmpty || _initialPostScrollScheduled) return;
    _initialPostScrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetContext = _postCardKeys[postId]?.currentContext;
      if (targetContext != null) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
          alignment: 0.05,
        );
      }
    });
  }

  @override
  void dispose() {
    _feedScrollController.dispose();
    super.dispose();
  }

  final Map<String, String> _translatedPostText = <String, String>{};
  final Set<String> _translatingPostIds = <String>{};
  final Map<String, String> _translationTargets = <String, String>{};

  static const Map<String, String> _translationLanguages = {
    'English': 'en-IN',
    'हिन्दी': 'hi-IN',
    'संस्कृतम्': 'sa-IN',
    'বাংলা': 'bn-IN',
    'ગુજરાતી': 'gu-IN',
    'मराठी': 'mr-IN',
    'தமிழ்': 'ta-IN',
    'తెలుగు': 'te-IN',
    'ಕನ್ನಡ': 'kn-IN',
    'മലയാളം': 'ml-IN',
    'ਪੰਜਾਬੀ': 'pa-IN',
    'ଓଡ଼ିଆ': 'od-IN',
    'অসমীয়া': 'as-IN',
    'اردو': 'ur-IN',
    'नेपाली': 'ne-IN',
    'मैथिली': 'mai-IN',
    'कोंकणी': 'kok-IN',
    'डोगरी': 'doi-IN',
    'কাশ্মীরি': 'ks-IN',
    'سنڌي': 'sd-IN',
    'संथाली': 'sat-IN',
    'बड़ो': 'brx-IN',
    'মণিপুরী': 'mni-IN',
  };

  String _postTranslationKey(DemoPostData post) =>
      post.id ?? 'local-${post.name}-${post.text.hashCode}';

  String _defaultTargetLanguageCode() =>
      appLanguage.value.toLowerCase().contains('english') ? 'en-IN' : 'hi-IN';

  Future<void> _choosePostTranslation(DemoPostData post) async {
    final key = _postTranslationKey(post);
    String sourceCode =
        RegExp(r'[A-Za-z]').hasMatch(post.text) ? 'en-IN' : 'hi-IN';
    String targetCode = _defaultTargetLanguageCode();
    if (sourceCode == targetCode) {
      targetCode = targetCode == 'en-IN' ? 'hi-IN' : 'en-IN';
    }

    final sourceChoice = ValueNotifier<String>(sourceCode);
    final targetChoice = ValueNotifier<String>(targetCode);
    bool? selected;
    try {
      selected = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Translate post / पोस्ट का अनुवाद')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(tr('From / किस भाषा से')),
              ),
              const SizedBox(height: 5),
              ValueListenableBuilder<String>(
                valueListenable: sourceChoice,
                builder: (_, value, __) => DropdownButtonFormField<String>(
                  value: value,
                  isExpanded: true,
                  items: _translationLanguages.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.value,
                          child: Text(e.key),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) sourceChoice.value = v;
                  },
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(tr('To / किस भाषा में')),
              ),
              const SizedBox(height: 5),
              ValueListenableBuilder<String>(
                valueListenable: targetChoice,
                builder: (_, value, __) => DropdownButtonFormField<String>(
                  value: value,
                  isExpanded: true,
                  items: _translationLanguages.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.value,
                          child: Text(e.key),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) targetChoice.value = v;
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr('Up to 2,000 characters per request.'),
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const LocalizedText('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const LocalizedText('Translate'),
            ),
          ],
        ),
      );
      if (selected != true || !mounted) return;
      final source = sourceChoice.value;
      final target = targetChoice.value;
      if (source == target) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Choose two different languages.'))),
        );
        return;
      }
      final input = post.text.trim();
      if (input.isEmpty) return;
      if (input.length > 2000) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Post is over 2,000 characters. Please use shorter text.'),
            ),
          ),
        );
        return;
      }
      final client = Supabase.instance.client;
      if (!SupabaseConfig.isConfigured || client.auth.currentSession == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Please sign in to translate posts. / अनुवाद के लिए लॉगिन करें।'),
            ),
          ),
        );
        return;
      }

      setState(() => _translatingPostIds.add(key));
      try {
        final response = await client.functions.invoke(
          'translate-post',
          body: {
            'input': input,
            'source_language_code': source,
            'target_language_code': target,
          },
        );
        final data = response.data;
        final translated =
            data is Map ? data['translated_text']?.toString() : null;
        if (response.status < 200 ||
            response.status >= 300 ||
            translated == null ||
            translated.isEmpty) {
          throw Exception('Translation service returned an invalid response.');
        }
        if (!mounted) return;
        String targetLabel = 'Translation';
        for (final entry in _translationLanguages.entries) {
          if (entry.value == target) {
            targetLabel = entry.key;
            break;
          }
        }
        setState(() {
          _translatedPostText[key] = translated;
          _translationTargets[key] = targetLabel;
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${tr('Translation failed')}: ${e.toString().replaceFirst('Exception: ', '')}',
              ),
            ),
          );
        }
        debugPrint('Sarvam translation error: $e');
      } finally {
        if (mounted) setState(() => _translatingPostIds.remove(key));
      }
    } finally {
      sourceChoice.dispose();
      targetChoice.dispose();
    }
  }

  void _hidePostTranslation(DemoPostData post) {
    final key = _postTranslationKey(post);
    setState(() {
      _translatedPostText.remove(key);
      _translationTargets.remove(key);
    });
  }

  String feedFilter = 'सभी';
  bool _feedLoading = false;
  String? _feedError;
  String? _composerAvatarUrl;
  bool _composerAvatarLoading = false;
  SupabaseClient? get _feedClient =>
      SupabaseConfig.isConfigured ? Supabase.instance.client : null;
  User? get _feedUser => _feedClient?.auth.currentUser;
  bool get _backendFeedEnabled => _feedUser != null;

  @override
  void initState() {
    super.initState();
    _feedScrollController.addListener(() {
      final show =
          _feedScrollController.hasClients && _feedScrollController.offset > 650;
      if (show != _showFeedTopButton && mounted) {
        setState(() => _showFeedTopButton = show);
      }
    });
    if (_backendFeedEnabled) {
      posts.clear();
    }
    _loadComposerProfilePhoto();
    if (_backendFeedEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadBackendFeed());
    }
  }

  Future<void> _loadComposerProfilePhoto() async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null) return;
    if (mounted) setState(() => _composerAvatarLoading = true);
    try {
      final row = await client
          .from('profiles')
          .select('avatar_url')
          .eq('user_id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _composerAvatarUrl = row?['avatar_url']?.toString();
        _composerAvatarLoading = false;
      });
    } catch (e) {
      debugPrint('Composer profile photo load error: $e');
      if (mounted) setState(() => _composerAvatarLoading = false);
    }
  }

  Future<void> _loadBackendFeed() async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null) return;
    if (mounted) {
      setState(() {
        _feedLoading = true;
        _feedError = null;
      });
    }
    try {
      final rawPosts = await client
          .from('posts')
          .select('id,author_id,body,post_type,media_urls,created_at')
          .eq('visibility', 'public')
          .order('created_at', ascending: false)
          .limit(25);

      final postRows = List<Map<String, dynamic>>.from(rawPosts);
      final requestedPostId = widget.initialPostId;
      if (requestedPostId != null && requestedPostId.isNotEmpty) {
        final existingIdx =
            postRows.indexWhere((row) => row['id'].toString() == requestedPostId);
        if (existingIdx > 0) {
          final target = postRows.removeAt(existingIdx);
          postRows.insert(0, target);
        } else if (existingIdx == -1) {
          final requestedRow = await client
              .from('posts')
              .select('id,author_id,body,post_type,media_urls,created_at')
              .eq('id', requestedPostId)
              .maybeSingle();
          if (requestedRow != null) {
            postRows.insert(0, Map<String, dynamic>.from(requestedRow));
          }
        }
      }

      if (postRows.isEmpty) {
        if (mounted) {
          setState(() {
            posts.clear();
            _feedLoading = false;
          });
        }
        return;
      }

      final postIds = postRows.map((e) => e['id'].toString()).toList();
      final authorIds =
          postRows.map((e) => e['author_id'].toString()).toSet().toList();
      final rawProfiles = await client
          .from('profiles')
          .select('user_id,full_name,role,headline,institution,avatar_url')
          .inFilter('user_id', authorIds);
      final profiles = <String, Map<String, dynamic>>{
        for (final row in List<Map<String, dynamic>>.from(rawProfiles))
          row['user_id'].toString(): row,
      };

      final rawComments = await client
          .from('post_comments')
          .select('id,post_id,author_id,body')
          .inFilter('post_id', postIds)
          .order('created_at');
      final commentRows = List<Map<String, dynamic>>.from(rawComments);
      final commentAuthorIds =
          commentRows.map((e) => e['author_id'].toString()).toSet().toList();
      final commentProfiles = commentAuthorIds.isEmpty
          ? <String, Map<String, dynamic>>{}
          : <String, Map<String, dynamic>>{
              for (final row in List<Map<String, dynamic>>.from(
                await client
                    .from('profiles')
                    .select('user_id,full_name')
                    .inFilter('user_id', commentAuthorIds),
              ))
                row['user_id'].toString(): row,
            };

      final rawLikes = await client
          .from('post_likes')
          .select('post_id,user_id')
          .inFilter('post_id', postIds);
      final likeRows = List<Map<String, dynamic>>.from(rawLikes);
      final rawSaved = await client
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', user.id)
          .inFilter('post_id', postIds);
      final savedIds = List<Map<String, dynamic>>.from(rawSaved)
          .map((e) => e['post_id'].toString())
          .toSet();

      final loaded = <DemoPostData>[];
      for (final row in postRows) {
        final id = row['id'].toString();
        final authorId = row['author_id'].toString();
        final profile = profiles[authorId] ?? {};
        final ownCommentRows =
            commentRows.where((e) => e['post_id'].toString() == id).toList();
        final comments = ownCommentRows.map((e) {
          final cp = commentProfiles[e['author_id'].toString()] ?? {};
          final name = (cp['full_name'] ?? 'Member').toString();
          return '$name: ${(e['body'] ?? '').toString()}';
        }).toList();
        final commentIds =
            ownCommentRows.map<String?>((e) => e['id']?.toString()).toList();
        final commentAuthorIds = ownCommentRows
            .map<String?>((e) => e['author_id']?.toString())
            .toList();
        final ownLikes = likeRows.where((e) => e['post_id'].toString() == id);
        final liked = ownLikes.any((e) => e['user_id'].toString() == user.id);
        final mediaUrls = List<String>.from(row['media_urls'] ?? const []);
        final postType = (row['post_type'] ?? 'text').toString();
        final effectiveMediaType = (postType == 'event' || postType == 'job')
            ? postType
            : (mediaUrls.isNotEmpty && postType != 'video'
                ? postType
                : (postType == 'document' ? 'document' : ''));

        loaded.add(
          DemoPostData(
            id: id,
            authorId: authorId,
            mediaUrl: mediaUrls.isNotEmpty ? mediaUrls.first : null,
            createdAt:
                DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal(),
            isBackend: true,
            name: (profile['full_name'] ?? 'Sanskrit Member').toString(),
            role: (profile['headline'] ??
                    profile['institution'] ??
                    profile['role'] ??
                    'Community Member')
                .toString(),
            avatarUrl: profile['avatar_url']?.toString(),
            text: (row['body'] ?? '').toString(),
            tags: '',
            mediaType: effectiveMediaType,
            mediaLabel: mediaUrls.isNotEmpty
                ? Uri.decodeComponent(
                    mediaUrls.first.split('/').last.split('?').first,
                  )
                : (postType == 'event'
                    ? 'Event'
                    : (postType == 'job' ? 'नौकरी' : '')),
            likes: ownLikes.length,
            liked: liked,
            saved: savedIds.contains(id),
            comments: comments,
            commentIds: commentIds,
            commentAuthorIds: commentAuthorIds,
          ),
        );
      }
      if (mounted) {
        setState(() {
          posts
            ..clear()
            ..addAll(loaded);
          _feedLoading = false;
        });
        _scrollToInitialPost();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _feedError = 'Feed load nahi ho saka: $e';
          _feedLoading = false;
        });
      }
    }
  }
  Future<void> _toggleBackendLike(DemoPostData post) async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null || post.id == null) return;
    try {
      if (post.liked) {
        await client
            .from('post_likes')
            .delete()
            .eq('post_id', post.id!)
            .eq('user_id', user.id);
        if (mounted) {
          setState(() {
            post.liked = false;
            post.likes = post.likes > 0 ? post.likes - 1 : 0;
          });
        }
      } else {
        await client
            .from('post_likes')
            .insert({'post_id': post.id, 'user_id': user.id});
        if (mounted) {
          setState(() {
            post.liked = true;
            post.likes += 1;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Like update nahi hua: $e')),
        );
      }
    }
  }

  Future<void> _toggleBackendSave(DemoPostData post) async {
    final client = _feedClient;
    final user = _feedUser;
    if (client == null || user == null || post.id == null) return;
    try {
      if (post.saved) {
        await client
            .from('saved_posts')
            .delete()
            .eq('post_id', post.id!)
            .eq('user_id', user.id);
      } else {
        await client
            .from('saved_posts')
            .insert({'post_id': post.id, 'user_id': user.id});
      }
      if (mounted) setState(() => post.saved = !post.saved);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save update nahi hua: $e')),
        );
      }
    }
  }

  final Set<DemoPostData> _expandedPosts = <DemoPostData>{};
  final List<DemoPostData> posts = <DemoPostData>[];

  List<DemoPostData> get visiblePosts {
    if (feedFilter == 'सभी') return posts;
    return posts.where((p) => _matchesFeedFilter(p, feedFilter)).toList();
  }

  Future<void> _refreshFeed() async {
    if (_backendFeedEnabled) {
      await _loadBackendFeed();
    } else {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) setState(() {});
    }
  }

  void _openSearch() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfessionalSearchScreen()),
      );

  void _showCreatePost(String type) {
    final textController = TextEditingController();
    final normalizedType = type.toLowerCase();
    String media = normalizedType == 'photo'
        ? 'photo'
        : normalizedType == 'event'
            ? 'event'
            : (normalizedType == 'job' || normalizedType == 'नौकरी')
                ? 'job'
                : normalizedType == 'article'
                    ? 'document'
                    : '';
    String mediaLabel = media == 'photo'
        ? 'Photo'
        : media == 'event'
            ? 'Event'
            : media == 'job'
                ? 'नौकरी'
                : media == 'document'
                    ? 'लेख'
                    : '';
    Uint8List? selectedBytes;
    String? selectedFileName;
    String? selectedMimeType;
    bool uploading = false;
    String postAudience = 'public';

    Future<void> chooseAttachment(StateSetter modalSetState, String kind) async {
      try {
        if (kind == 'photo') {
          final picked = await ImagePicker().pickImage(
            source: ImageSource.gallery,
            imageQuality: 70,
            maxWidth: 1080,
          );
          if (picked == null) return;
          final bytes = await picked.readAsBytes();
          modalSetState(() {
            media = 'photo';
            selectedBytes = bytes;
            selectedFileName = picked.name;
            selectedMimeType = _mimeForName(picked.name, fallback: 'image/jpeg');
            mediaLabel = picked.name;
          });
        } else if (kind == 'document') {
          final result = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['pdf', 'doc', 'docx'],
            withData: true,
          );
          if (result == null || result.files.isEmpty) return;
          final file = result.files.single;
          final bytes = file.bytes;
          if (bytes == null) {
            throw Exception('File read nahi ho payi. Dobara select karein.');
          }
          if (bytes.length > 20 * 1024 * 1024) {
            throw Exception('Document 20 MB se chhota hona chahiye.');
          }
          modalSetState(() {
            media = 'document';
            selectedBytes = bytes;
            selectedFileName = file.name;
            selectedMimeType =
                _mimeForName(file.name, fallback: 'application/pdf');
            mediaLabel = file.name;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(this.context).showSnackBar(
            SnackBar(content: Text('File select nahi hui: $e')),
          );
        }
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, modalSetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            20,
            18,
            MediaQuery.of(context).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: LocalizedText(
                        'नई पोस्ट बनाएँ',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          uploading ? null : () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textController,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText: tr(
                      'आज आप क्या साझा करना चाहेंगे? (YouTube link भी पेस्ट कर सकते हैं)',
                    ),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _mediaChoice(
                      'Photo',
                      Icons.photo,
                      'photo',
                      media,
                      (v) => chooseAttachment(modalSetState, v),
                    ),
                    _mediaChoice(
                      'Event',
                      Icons.event,
                      'event',
                      media,
                      (v) => modalSetState(() {
                        media = v;
                        selectedBytes = null;
                        selectedFileName = null;
                        mediaLabel = 'Event';
                      }),
                    ),
                    _mediaChoice(
                      'Document',
                      Icons.picture_as_pdf,
                      'document',
                      media,
                      (v) => chooseAttachment(modalSetState, v),
                    ),
                    _mediaChoice(
                      'नौकरी',
                      Icons.work_outline,
                      'job',
                      media,
                      (v) => modalSetState(() {
                        media = v;
                        selectedBytes = null;
                        selectedFileName = null;
                        mediaLabel = 'नौकरी';
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  tr('कौन आपकी पोस्ट देख सकता है?'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: postAudience,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'public',
                      child: Text(tr('सभी (Public)')),
                    ),
                    DropdownMenuItem(
                      value: 'connections',
                      child: Text(tr('केवल Connections')),
                    ),
                    DropdownMenuItem(
                      value: 'private',
                      child: Text(tr('केवल मैं (Only Me)')),
                    ),
                  ],
                  onChanged: uploading
                      ? null
                      : (value) {
                          if (value != null) {
                            modalSetState(() => postAudience = value);
                          }
                        },
                ),
                if (selectedFileName != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gold),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          media == 'photo' ? Icons.image : Icons.picture_as_pdf,
                          color: blue,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            selectedFileName!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: navy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => modalSetState(() {
                            selectedBytes = null;
                            selectedFileName = null;
                            selectedMimeType = null;
                          }),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                if (_backendFeedEnabled)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      tr('Photo aur PDF/DOC/DOCX (20 MB tak) ya YouTube link share karein.'),
                      style: const TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: navy),
                    icon: uploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send),
                    label: Text(
                      uploading ? tr('Uploading...') : tr('Share Post'),
                    ),
                    onPressed: uploading
                        ? null
                        : () async {
                            final body = textController.text.trim();
                            if (body.isEmpty &&
                                selectedBytes == null &&
                                media != 'event' &&
                                media != 'job') {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: LocalizedText(
                                    'पोस्ट में कुछ लिखें या attachment चुनें।',
                                  ),
                                ),
                              );
                              return;
                            }
                            final client = _feedClient;
                            final user = _feedUser;
                            if (client != null && user != null) {
                              if (media.isNotEmpty &&
                                  media != 'event' &&
                                  media != 'job' &&
                                  selectedBytes == null) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(tr('Pehle file select karein.')),
                                  ),
                                );
                                return;
                              }
                              String? uploadedPath;
                              try {
                                modalSetState(() => uploading = true);
                                final List<String> mediaUrls = [];
                                if (selectedBytes != null &&
                                    selectedFileName != null) {
                                  final safeName = selectedFileName!.replaceAll(
                                    RegExp(r'[^A-Za-z0-9._-]'),
                                    '_',
                                  );
                                  uploadedPath =
                                      '${user.id}/posts/${DateTime.now().microsecondsSinceEpoch}_$safeName';
                                  await client.storage
                                      .from('post-media')
                                      .uploadBinary(
                                        uploadedPath!,
                                        selectedBytes!,
                                        fileOptions: FileOptions(
                                          contentType: selectedMimeType ??
                                              'application/octet-stream',
                                          upsert: false,
                                        ),
                                      );
                                  mediaUrls.add(
                                    client.storage
                                        .from('post-media')
                                        .getPublicUrl(uploadedPath!),
                                  );
                                }
                                final postType = media.isEmpty ? 'text' : media;
                                await client.from('posts').insert({
                                  'author_id': user.id,
                                  'body': body,
                                  'post_type': postType,
                                  'media_urls': mediaUrls,
                                  'visibility': postAudience,
                                });
                                if (!mounted) return;
                                Navigator.pop(sheetContext);
                                await _loadBackendFeed();
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      tr('Aapki post successfully publish ho gayi.'),
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (uploadedPath != null) {
                                  try {
                                    await client.storage
                                        .from('post-media')
                                        .remove([uploadedPath!]);
                                  } catch (_) {}
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text('Post/upload nahi hua: $e'),
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted && sheetContext.mounted) {
                                  modalSetState(() => uploading = false);
                                }
                              }
                              return;
                            }
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'पोस्ट publish करने के लिए login और Supabase connection आवश्यक है।',
                                ),
                              ),
                            );
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(textController.dispose);
  }

  String _mimeForName(String name, {required String fallback}) {
    switch (name.split('.').last.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      default:
        return fallback;
    }
  }

  Widget _mediaChoice(
    String label,
    IconData icon,
    String value,
    String selected,
    ValueChanged<String> onTap,
  ) =>
      OutlinedButton.icon(
        onPressed: () => onTap(value),
        icon: Icon(icon, size: 18),
        label: LocalizedText(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: selected == value ? Colors.white : navy,
          backgroundColor: selected == value ? navy : Colors.white,
        ),
      );

  void _editPost(DemoPostData post) {
    final controller = TextEditingController(text: post.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Edit Post'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(hintText: tr('पोस्ट अपडेट करें...')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final updatedText = controller.text.trim();
              if (updatedText.isNotEmpty) {
                if (post.isBackend && post.id != null) {
                  _feedClient
                      ?.from('posts')
                      .update({
                        'body': updatedText,
                        'updated_at': DateTime.now().toUtc().toIso8601String(),
                      })
                      .eq('id', post.id!)
                      .then((_) {
                        if (mounted) setState(() => post.text = updatedText);
                      })
                      .catchError((e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Post update nahi hui: $e')),
                          );
                        }
                      });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'यह पोस्ट Supabase पर उपलब्ध नहीं है; कोई local बदलाव नहीं किया गया।',
                      ),
                    ),
                  );
                }
              }
              Navigator.pop(ctx);
            },
            child: const LocalizedText('Save'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _showPostLikes(DemoPostData post) async {
    final client = _feedClient;
    if (post.isBackend && client != null && post.id != null) {
      try {
        final rows = List<Map<String, dynamic>>.from(
          await client
              .from('post_likes')
              .select('user_id')
              .eq('post_id', post.id!),
        );
        final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
        final profiles = ids.isEmpty
            ? <Map<String, dynamic>>[]
            : List<Map<String, dynamic>>.from(
                await client
                    .from('profiles')
                    .select('user_id,full_name,avatar_url')
                    .inFilter('user_id', ids),
              );
        if (!mounted) return;
        _showPeopleSheet(tr('Liked by'), profiles);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Likes load nahi hue: $e')),
          );
        }
      }
    } else {
      _showPeopleSheet(
        tr('Liked by'),
        post.liked ? <Map<String, dynamic>>[{'full_name': 'आप'}] : <Map<String, dynamic>>[],
      );
    }
  }

  Future<void> _showPostComments(DemoPostData post) async {
    final client = _feedClient;
    if (post.isBackend && client != null && post.id != null) {
      try {
        if (!mounted) return;
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => _InteractivePostCommentsSheet(postId: post.id!),
        );
        await _loadBackendFeed();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Comments load nahi hue: $e')),
          );
        }
      }
    } else {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _peopleListSheet(
          tr('Comments'),
          post.comments
              .map(
                (c) => <String, dynamic>{
                  'full_name': c.split(':').first,
                  'body': c.contains(':')
                      ? c.substring(c.indexOf(':') + 1).trim()
                      : c,
                },
              )
              .toList(),
        ),
      );
    }
  }

  void _showPeopleSheet(String title, List<Map<String, dynamic>> people) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _peopleListSheet(title, people),
    );
  }

  Widget _peopleListSheet(String title, List<Map<String, dynamic>> people) =>
      SizedBox(
        height: 420,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: people.isEmpty
                  ? const Center(child: LocalizedText('अभी कोई नहीं है।'))
                  : ListView.builder(
                      itemCount: people.length,
                      itemBuilder: (_, i) {
                        final p = people[i];
                        final name = (p['full_name'] ?? 'Member').toString();
                        final avatar = (p['avatar_url'] ?? '').toString();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: avatar.isNotEmpty
                                ? CachedNetworkImageProvider(avatar)
                                : null,
                            child: avatar.isEmpty
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          title: Text(name),
                          subtitle: p.containsKey('body')
                              ? Text(p['body'].toString())
                              : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      );

  void _comment(DemoPostData post) {
    final c = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          14,
          16,
          14,
          MediaQuery.of(ctx).viewInsets.bottom + 12,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: c,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: tr('अपना comment लिखें...'),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: gold,
              ),
              onPressed: () async {
                final body = c.text.trim();
                if (body.isEmpty) return;
                final client = _feedClient;
                final user = _feedUser;
                if (client != null && user != null && post.id != null) {
                  try {
                    await client.from('post_comments').insert({
                      'post_id': post.id,
                      'author_id': user.id,
                      'body': body,
                    });
                    if (mounted) {
                      Navigator.pop(ctx);
                      await _loadBackendFeed();
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Comment nahi bheja ja saka: $e'),
                        ),
                      );
                    }
                  }
                } else {
                  setState(() {
                    post.comments.add('आप: $body');
                    post.commentIds.add(null);
                    post.commentAuthorIds.add(_feedUser?.id);
                  });
                  _recordDemoNotification(
                    'नया comment',
                    'आपकी पोस्ट पर comment जोड़ा गया।',
                    'comment',
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    ).whenComplete(c.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final isPushed = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: IconButton(
                      tooltip: isPushed ? tr('Back') : tr('Menu'),
                      onPressed: () {
                        if (isPushed) {
                          Navigator.of(context).pop();
                        } else {
                          mainNavigationScaffoldKey.currentState?.openDrawer();
                        }
                      },
                      icon: Icon(
                        isPushed ? Icons.arrow_back : Icons.menu,
                        color: navy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: TextField(
                        readOnly: true,
                        onTap: _openSearch,
                        decoration: InputDecoration(
                          isDense: true,
                          hint: const LocalizedText('संस्कृत जगत में खोजें...'),
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const NotificationBellButton(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  RefreshIndicator(
                    onRefresh: _refreshFeed,
                    child: ListView(
                      controller: _feedScrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                      children: [
                        Card(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(13),
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: () => _showCreatePost('Post'),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: navy,
                                        backgroundImage:
                                            (_composerAvatarUrl != null &&
                                                    _composerAvatarUrl!
                                                        .isNotEmpty)
                                                ? CachedNetworkImageProvider(
                                                    _composerAvatarUrl!,
                                                  )
                                                : null,
                                        child: (_composerAvatarUrl == null ||
                                                _composerAvatarUrl!.isEmpty)
                                            ? Icon(
                                                _composerAvatarLoading
                                                    ? Icons.hourglass_empty
                                                    : Icons.person,
                                                color: gold,
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: LocalizedText(
                                          'आज आप क्या साझा करना चाहेंगे?',
                                          style: TextStyle(color: Colors.black54),
                                        ),
                                      ),
                                      const Icon(Icons.edit_outlined, color: blue),
                                    ],
                                  ),
                                ),
                                const Divider(height: 20),
                                Wrap(
                                  alignment: WrapAlignment.spaceAround,
                                  spacing: 8,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _showCreatePost('Photo'),
                                      icon: const Icon(Icons.image_outlined),
                                      label: const LocalizedText('Photo'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _showCreatePost('Article'),
                                      icon: const Icon(Icons.article_outlined),
                                      label: const LocalizedText('Article'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _showCreatePost('Event'),
                                      icon: const Icon(Icons.event_outlined),
                                      label: const LocalizedText('Event'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _showCreatePost('Job'),
                                      icon: const Icon(Icons.work_outline),
                                      label: const LocalizedText('नौकरी'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const LocalizedText(
                          'आपके लिए',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        if (_feedLoading)
                          const Padding(
                            padding: EdgeInsets.all(18),
                            child: Center(
                              child: CircularProgressIndicator(color: gold),
                            ),
                          ),
                        if (_feedError != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              _feedError!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 42,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: ['सभी', 'लेख', 'कार्यक्रम', 'फ़ोटो', 'नौकरी']
                                .map(
                                  (filter) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      visualDensity: VisualDensity.compact,
                                      label: LocalizedText(filter),
                                      selected: feedFilter == filter,
                                      selectedColor: navy,
                                      labelStyle: TextStyle(
                                        color: feedFilter == filter ? gold : navy,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) =>
                                          setState(() => feedFilter = filter),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (visiblePosts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(28),
                            child: Center(
                              child: LocalizedText(
                                'इस श्रेणी में अभी कोई पोस्ट नहीं है।',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          )
                        else
                          ...visiblePosts.map((post) => _postCard(post)),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                  if (_showFeedTopButton)
                    Positioned(
                      right: 16,
                      bottom: 18,
                      child: SafeArea(
                        child: Material(
                          elevation: 5,
                          color: navy,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: tr('Back to top'),
                            onPressed: () => _feedScrollController.animateTo(
                              0,
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                            ),
                            icon: const Icon(
                              Icons.keyboard_arrow_up,
                              color: gold,
                              size: 26,
                            ),
                          ),
                        ),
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
  String _detectPostKind(DemoPostData post) {
    final tagsLower = post.tags.toLowerCase();
    final textLower = post.text.toLowerCase();
    final mediaTypeLower = post.mediaType.toLowerCase();
    final mediaLabelLower = post.mediaLabel.toLowerCase();

    final isEvent = tagsLower.contains('कार्यक्रम') ||
        tagsLower.contains('event') ||
        textLower.contains('[कार्यक्रम]') ||
        mediaTypeLower.contains('event');
    if (isEvent) return 'कार्यक्रम';

    final isJob = tagsLower.contains('नौकरी') ||
        tagsLower.contains('job') ||
        tagsLower.contains('भर्ती') ||
        textLower.contains('[नौकरी]') ||
        mediaTypeLower.contains('job');
    if (isJob) return 'नौकरी';

    final hasPhoto = mediaTypeLower.contains('photo') ||
        mediaTypeLower.contains('image') ||
        mediaLabelLower.contains('photo') ||
        mediaLabelLower.contains('image') ||
        mediaLabelLower.contains('फ़ोटो') ||
        mediaLabelLower.contains('फोटो') ||
        mediaLabelLower.contains('चित्र');
    if (hasPhoto) return 'फ़ोटो';

    return 'लेख';
  }

  bool _matchesFeedFilter(DemoPostData post, String filter) {
    if (filter == 'सभी') return true;
    return _detectPostKind(post) == filter;
  }

  Widget _composerShortcut({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: navy),
            const SizedBox(width: 6),
            LocalizedText(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: navy),
            ),
          ],
        ),
      ),
    );
  }

  void _openComposerWithKind(String kind) {
    setState(() => _composerKind = kind);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$kind composer selected')),
    );
  }

  Widget _postCard(DemoPostData post) {
    final isHighlighted =
        widget.initialPostId != null && post.id == widget.initialPostId;
    final ytUrl = extractYouTubeUrl(post.text);
    return Card(
      key: post.id == null
          ? null
          : _postCardKeys.putIfAbsent(post.id!, () => GlobalKey()),
      color: Colors.white,
      shape: isHighlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: gold, width: 2),
            )
          : null,
      margin: const EdgeInsets.only(bottom: 13),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => _openPublicProfileFromAnywhere(
                    context,
                    name: post.name,
                    role: post.role,
                    userId: post.authorId,
                  ),
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: navy,
                    child: post.avatarUrl != null &&
                            post.avatarUrl!.trim().isNotEmpty
                        ? ClipOval(
                            child: appCachedNetworkImageProvider(
                              post.avatarUrl!,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.person, color: gold),
                              ),
                            ),
                          )
                        : const Icon(Icons.person, color: gold),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: InkWell(
                    onTap: () => _openPublicProfileFromAnywhere(
                      context,
                      name: post.name,
                      role: post.role,
                      userId: post.authorId,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        Text(
                          post.role,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        if (postTimeLabel(post.createdAt).isNotEmpty)
                          Text(
                            postTimeLabel(post.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black45,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') _editPost(post);
                    if (value == 'save') {
                      if (post.isBackend) {
                        _toggleBackendSave(post);
                      } else {
                        setState(() => post.saved = !post.saved);
                      }
                    }
                    if (value == 'delete') {
                      showDialog(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text(tr('Delete post?')),
                          content: const LocalizedText('यह पोस्ट स्थायी रूप से हट जाएगी।'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const LocalizedText('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () async {
                                Navigator.pop(dialogContext);
                                if (post.isBackend && post.id != null) {
                                  final client = _feedClient;
                                  final user = _feedUser;
                                  if (client == null || user == null) return;
                                  try {
                                    await client
                                        .from('posts')
                                        .delete()
                                        .eq('id', post.id!)
                                        .eq('author_id', user.id);
                                    if (mounted) {
                                      setState(() => posts.remove(post));
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Post delete nahi hui: $e',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                } else {
                                  setState(() => posts.remove(post));
                                  _recordDemoNotification(
                                    'Post deleted',
                                    'आपकी feed से एक पोस्ट हटाई गई।',
                                    'post',
                                  );
                                }
                              },
                              child: const LocalizedText('Delete'),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    if (!post.isBackend || post.authorId == _feedUser?.id)
                      const PopupMenuItem(
                        value: 'edit',
                        child: LocalizedText('Edit post'),
                      ),
                    PopupMenuItem(
                      value: 'save',
                      child: LocalizedText(
                        post.saved ? 'Remove from saved' : 'Save post',
                      ),
                    ),
                    if (!post.isBackend || post.authorId == _feedUser?.id)
                      const PopupMenuItem(
                        value: 'delete',
                        child: LocalizedText('Delete post'),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (post.text.isNotEmpty) ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final painter = TextPainter(
                    text: TextSpan(
                      style: const TextStyle(height: 1.4),
                      children: _hashtagSpans(post.text, const TextStyle(height: 1.4)),
                    ),
                    textDirection: Directionality.of(context),
                    maxLines: 4,
                  )..layout(maxWidth: constraints.maxWidth);
                  final hasOverflow = painter.didExceedMaxLines;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onLongPress: () async {
                          await Clipboard.setData(
                            ClipboardData(text: post.text),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(tr('Post text copied'))),
                          );
                        },
                        child: SelectionArea(
                          child: Text.rich(
                            TextSpan(
                              style: const TextStyle(height: 1.4),
                              children: _hashtagSpans(
                                post.text,
                                const TextStyle(height: 1.4),
                              ),
                            ),
                            maxLines: _expandedPosts.contains(post) ? null : 4,
                            overflow: _expandedPosts.contains(post)
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (hasOverflow)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => setState(() {
                              if (_expandedPosts.contains(post)) {
                                _expandedPosts.remove(post);
                              } else {
                                _expandedPosts.add(post);
                              }
                            }),
                            child: Text(
                              tr(
                                _expandedPosts.contains(post)
                                    ? 'Show less'
                                    : 'Read more',
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              Builder(
                builder: (context) {
                  final key = _postTranslationKey(post);
                  final translated = _translatedPostText[key];
                  final busy = _translatingPostIds.contains(key);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: busy
                              ? null
                              : (translated == null
                                  ? () => _choosePostTranslation(post)
                                  : () => _hidePostTranslation(post)),
                          icon: busy
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.translate, size: 16),
                          label: Text(
                            busy
                                ? tr('Translating…')
                                : (translated == null
                                    ? tr('Translate post')
                                    : tr('Show original')),
                          ),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        ),
                      ),
                      if (translated != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 4, bottom: 5),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F7FA),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: navy.withOpacity(.10)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${tr('Translation / अनुवाद')} • ${_translationTargets[key] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                translated,
                                style: const TextStyle(height: 1.4),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
            if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl),
            if (post.mediaType.isNotEmpty) _mediaPreview(post),
            if (post.tags.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                post.tags,
                style: const TextStyle(color: blue, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                InkWell(
                  onTap: () => _showPostLikes(post),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: 2,
                    ),
                    child: Text(
                      '${post.likes} ${tr('likes')}',
                      style: const TextStyle(fontSize: 12, color: blue),
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: () => _showPostComments(post),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: 2,
                    ),
                    child: Text(
                      '${post.comments.length} ${tr('comments')}',
                      style: const TextStyle(fontSize: 12, color: blue),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: post.isBackend
                        ? () => _toggleBackendLike(post)
                        : () => setState(() {
                              post.liked = !post.liked;
                              post.likes += post.liked ? 1 : -1;
                              if (post.liked) {
                                _recordDemoNotification(
                                  'Post liked',
                                  'आपने ${post.name} की पोस्ट पसंद की।',
                                  'like',
                                );
                              }
                            }),
                    icon: Icon(
                      post.liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 18,
                      color: post.liked ? blue : Colors.black54,
                    ),
                    label: LocalizedText(
                      post.liked ? 'Liked' : 'Like',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _comment(post),
                    icon: const Icon(Icons.mode_comment_outlined, size: 18),
                    label: LocalizedText(
                      'Comment',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final body = post.text.trim();
                      final mediaLink = (post.mediaUrl ?? '').trim();
                      final postLink = post.id == null
                          ? ''
                          : 'sanskritnetwork://post/${Uri.encodeComponent(post.id!)}';
                      final shareText = [
                        'Sanskrit Professional Network',
                        if (body.isNotEmpty) body,
                        if (post.mediaType == 'photo') '🖼 Photo Post',
                        if (post.mediaType == 'document') '📄 Document Post',
                        if (postLink.isNotEmpty)
                          'पूरा पोस्ट ऐप में खोलें: $postLink',
                        if (mediaLink.startsWith('https://'))
                          'Media: $mediaLink',
                      ].join('\n\n');
                      await SharePlus.instance
                          .share(ShareParams(text: shareText));
                    },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: LocalizedText(
                      'Share',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: IconButton(
                    tooltip: tr(post.saved ? 'Saved' : 'Save post'),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 36,
                    ),
                    onPressed: post.isBackend
                        ? () => _toggleBackendSave(post)
                        : () => setState(() => post.saved = !post.saved),
                    icon: Icon(
                      post.saved ? Icons.bookmark : Icons.bookmark_border,
                      color: post.saved ? blue : Colors.black54,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mediaPreview(DemoPostData post) {
    final url = post.mediaUrl ?? '';
    final isPhoto = post.mediaType == 'photo';
    final isDocument = post.mediaType == 'document';
    if (post.mediaType == 'video') return const SizedBox.shrink();

    if (post.isBackend && url.startsWith('http')) {
      if (isPhoto) {
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FullscreenPhotoScreen(url: url),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: appCachedNetworkImageProvider(
                url,
                width: double.infinity,
                height: 230,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const _MediaLoadError('Photo load nahi hui'),
              ),
            ),
          ),
        );
      }
      if (isDocument) {
        return Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: gold),
          ),
          child: Row(
            children: [
              const Icon(Icons.picture_as_pdf, size: 34, color: navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Uri.decodeComponent(url.split('/').last.split('?').first),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final uri = Uri.tryParse(url);
                  if (uri != null && await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: const LocalizedText('Open'),
              ),
            ],
          ),
        );
      }
    }
    if (post.mediaType == 'event') {
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: gold.withOpacity(.16),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event, size: 18, color: navy),
            SizedBox(width: 6),
            LocalizedText(
              'कार्यक्रम अपडेट',
              style: TextStyle(color: navy, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class SavedPostsScreen extends StatefulWidget {
  const SavedPostsScreen({super.key});
  @override
  State<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends State<SavedPostsScreen> {
  List<DemoPostData> _saved = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final configured = SupabaseConfig.isConfigured;
    final user = configured ? Supabase.instance.client.auth.currentUser : null;
    if (user == null) {
      if (mounted) {
        setState(() {
          _saved = [];
          _loading = false;
        });
      }
      return;
    }
    try {
      final client = Supabase.instance.client;
      final savedRows = await client
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      final ids = List<Map<String, dynamic>>.from(savedRows)
          .map((r) => r['post_id'].toString())
          .toList();
      if (ids.isEmpty) {
        if (mounted) {
          setState(() {
            _saved = [];
            _loading = false;
          });
        }
        return;
      }
      final postRows = await client
          .from('posts')
          .select('id,author_id,body,post_type,media_urls,created_at')
          .inFilter('id', ids);
      final rows = List<Map<String, dynamic>>.from(postRows);
      final authorIds =
          rows.map((r) => r['author_id'].toString()).toSet().toList();
      final profileRows = authorIds.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await client
                  .from('profiles')
                  .select('user_id,full_name,headline,institution,avatar_url')
                  .inFilter('user_id', authorIds),
            );
      final profiles = {for (final r in profileRows) r['user_id'].toString(): r};
      final ordered = <DemoPostData>[];
      for (final id in ids) {
        for (final row in rows.where((r) => r['id'].toString() == id)) {
          final profile = profiles[row['author_id'].toString()] ?? {};
          final media = List<String>.from(row['media_urls'] ?? const []);
          ordered.add(
            DemoPostData(
              id: id,
              authorId: row['author_id'].toString(),
              isBackend: true,
              createdAt:
                  DateTime.tryParse(row['created_at']?.toString() ?? '')
                      ?.toLocal(),
              avatarUrl: profile['avatar_url']?.toString(),
              name: (profile['full_name'] ?? 'Sanskrit Member').toString(),
              role: (profile['headline'] ??
                      profile['institution'] ??
                      'Community Member')
                  .toString(),
              text: (row['body'] ?? '').toString(),
              tags: '',
              mediaType: media.isEmpty ? '' : (row['post_type'] ?? '').toString(),
              mediaUrl: media.isEmpty ? null : media.first,
              mediaLabel: media.isEmpty
                  ? ''
                  : Uri.decodeComponent(media.first.split('/').last),
              saved: true,
            ),
          );
        }
      }
      if (mounted) {
        setState(() {
          _saved = ordered;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _removeSaved(DemoPostData post) async {
    final user = SupabaseConfig.isConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;
    try {
      if (user != null && post.id != null) {
        await Supabase.instance.client
            .from('saved_posts')
            .delete()
            .eq('user_id', user.id)
            .eq('post_id', post.id!);
      } else {
        throw Exception('Login required to update saved posts.');
      }
      if (mounted) setState(() => _saved.remove(post));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved post remove nahi hui: $e')),
        );
      }
    }
  }

  void _openOriginal(DemoPostData post) {
    final postId = post.id;
    if (postId == null || postId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Original post ID उपलब्ध नहीं है।')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => HomeFeedScreen(initialPostId: postId)),
    ).then((_) => _loadSaved());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const LocalizedText('Saved Posts | सुरक्षित पोस्ट')),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: gold))
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Saved posts load nahi hue: $_error'),
                    ),
                  )
                : _saved.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmark_border,
                                size: 58,
                                color: Colors.black26,
                              ),
                              SizedBox(height: 12),
                              LocalizedText(
                                'अभी कोई पोस्ट सुरक्षित नहीं है।',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: navy,
                                ),
                              ),
                              SizedBox(height: 5),
                              LocalizedText(
                                'Feed में bookmark icon दबाकर पोस्ट यहाँ जोड़ें।',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadSaved,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: _saved.length,
                          itemBuilder: (context, index) {
                            final post = _saved[index];
                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _openOriginal(post),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  post.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: navy,
                                                  ),
                                                ),
                                                Text(
                                                  post.role,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                                if (postTimeLabel(
                                                  post.createdAt,
                                                ).isNotEmpty)
                                                  Text(
                                                    postTimeLabel(
                                                      post.createdAt,
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.black45,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.open_in_new,
                                            color: blue,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        post.text,
                                        maxLines: 4,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (post.mediaUrl != null)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 8),
                                          child: Text(
                                            'Media attached • ${post.mediaLabel}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: blue,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Expanded(
                                            child: LocalizedText(
                                              'Open original post',
                                              style: TextStyle(
                                                color: blue,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: () => _removeSaved(post),
                                            icon: const Icon(
                                              Icons.bookmark_remove_outlined,
                                            ),
                                            label:
                                                const LocalizedText('Remove'),
                                          ),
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
      );
}

class SharedPostScreen extends StatefulWidget {
  final String postId;
  const SharedPostScreen({super.key, required this.postId});
  @override
  State<SharedPostScreen> createState() => _SharedPostScreenState();
}

class _SharedPostScreenState extends State<SharedPostScreen> {
  bool loading = true;
  String? error;
  Map<String, dynamic>? post;
  Map<String, dynamic>? author;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!SupabaseConfig.isConfigured ||
        Supabase.instance.client.auth.currentUser == null) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'पूरा पोस्ट देखने के लिए पहले ऐप में login करें।';
        });
      }
      return;
    }
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from('posts')
          .select('id,author_id,body,post_type,media_urls,created_at')
          .eq('id', widget.postId)
          .maybeSingle();
      if (row == null) {
        throw Exception('यह पोस्ट उपलब्ध नहीं है या हटाई जा चुकी है।');
      }
      final profile = await client
          .from('profiles')
          .select('user_id,full_name,headline,role,institution,avatar_url')
          .eq('user_id', row['author_id'].toString())
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        post = Map<String, dynamic>.from(row);
        author = profile == null ? {} : Map<String, dynamic>.from(profile);
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'पोस्ट नहीं खुल सकी: $e';
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = post;
    final body = (data?['body'] ?? '').toString();
    final ytUrl = extractYouTubeUrl(body);
    final media =
        (data?['media_urls'] as List?)?.whereType<String>().toList() ??
            <String>[];
    final kind = (data?['post_type'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(title: const LocalizedText('Shared Post')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : data == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error ?? 'पोस्ट उपलब्ध नहीं है।',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: gold,
                        backgroundImage:
                            (author?['avatar_url'] ?? '').toString().isNotEmpty
                                ? CachedNetworkImageProvider(
                                    author!['avatar_url'].toString(),
                                  )
                                : null,
                        child: (author?['avatar_url'] ?? '').toString().isEmpty
                            ? const Icon(Icons.person, color: navy)
                            : null,
                      ),
                      title: Text(
                        (author?['full_name'] ?? 'Sanskrit Member').toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      subtitle: Text(
                        (author?['headline'] ??
                                author?['institution'] ??
                                author?['role'] ??
                                '')
                            .toString(),
                      ),
                    ),
                    Text(body, style: const TextStyle(height: 1.5, fontSize: 15)),
                    if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl),
                    ...media.where((_) => kind != 'video').map(
                          (url) => Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: kind == 'document'
                                ? SelectableText(url)
                                : ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: appCachedNetworkImageProvider(
                                      url,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Text(
                                        'Media load नहीं हो पाया।',
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                  ],
                ),
    );
  }
}

class NotificationBellButton extends StatefulWidget {
  const NotificationBellButton({super.key});
  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  int unread = 0;
  RealtimeChannel? channel;
  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    if (!SupabaseConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await client
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false);
      if (mounted) setState(() => unread = rows.length);
      channel ??= client.channel('notification-bell-${user.id}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (_) {
            if (mounted) setState(() => unread++);
          },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (_) => _refreshCount(),
        )
        ..subscribe();
    } catch (_) {}
  }

  @override
  void dispose() {
    if (channel != null && SupabaseConfig.isConfigured) {
      Supabase.instance.client.removeChannel(channel!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            tooltip: tr('Notifications'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
              _refreshCount();
            },
            icon: Icon(
              unread > 0
                  ? Icons.notifications_active
                  : Icons.notifications_none,
              color: unread > 0 ? blue : navy,
            ),
          ),
          if (unread > 0)
            Positioned(
              right: 3,
              top: 3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<DemoNotificationData> liveItems = [];
  bool loading = false;
  bool usingSupabase = false;
  String? loadError;
  RealtimeChannel? _channel;
  Map<String, dynamic> _notificationPreferences = <String, dynamic>{};

  bool _notificationAllowed(String rawType) {
    final type = rawType.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    String? key;
    if (type.contains('like')) {
      key = 'notify_likes';
    } else if (type.contains('reply')) {
      key = 'notify_replies';
    } else if (type.contains('comment')) {
      key = 'notify_comments';
    } else if (type.contains('connection') || type.contains('follow')) {
      key = 'notify_connections';
    } else if (type.contains('message') || type.contains('chat')) {
      key = 'notify_messages';
    } else if (type.contains('profile_visit') ||
        type.contains('profile_view')) {
      key = 'notify_profile_visits';
    } else if (type.contains('job') || type.contains('application')) {
      key = 'notify_jobs';
    } else if (type.contains('event') || type.contains('registration')) {
      key = 'notify_events';
    } else if (type.contains('official') ||
        type.contains('announcement') ||
        type.contains('broadcast') ||
        type.contains('platform')) {
      key = 'notify_platform_updates';
    }
    if (key == null) return true;
    return _notificationPreferences[key] != false;
  }

  Future<void> _loadNotificationPreferences() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await client
          .from('user_privacy_settings')
          .select('settings')
          .eq('user_id', user.id)
          .maybeSingle();
      final raw = row?['settings'];
      if (raw is Map) {
        _notificationPreferences = Map<String, dynamic>.from(raw);
      }
    } catch (_) {
      _notificationPreferences = <String, dynamic>{};
    }
  }

  List<DemoNotificationData> get items {
    if (SupabaseConfig.isConfigured &&
        Supabase.instance.client.auth.currentUser != null) {
      return liveItems;
    }
    if (usingSupabase) return liveItems;
    if (SupabaseConfig.isConfigured) return const [];
    return _notificationItems().reversed.toList();
  }

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (!SupabaseConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    setState(() => loading = true);
    try {
      await _loadNotificationPreferences();
      final rows = await client
          .from('notifications')
          .select(
            'id,title,body,notification_type,related_id,is_read,created_at',
          )
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(25);
      final loaded = rows
          .map<DemoNotificationData>((raw) {
            final row = Map<String, dynamic>.from(raw);
            return DemoNotificationData(
              id: row['id'].toString(),
              title: row['title']?.toString() ?? 'सूचना',
              message: row['body']?.toString() ?? '',
              type: row['notification_type']?.toString() ?? 'general',
              relatedId: row['related_id']?.toString(),
              createdAt:
                  DateTime.tryParse(row['created_at']?.toString() ?? '')
                      ?.toLocal(),
              isRead: row['is_read'] == true,
            );
          })
          .where((item) => _notificationAllowed(item.type))
          .toList();
      if (!mounted) return;
      setState(() {
        liveItems = loaded;
        usingSupabase = true;
        loading = false;
        loadError = null;
      });
      _channel = client.channel('notifications-${user.id}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            final row = Map<String, dynamic>.from(payload.newRecord);
            final id = row['id']?.toString();
            final type = row['notification_type']?.toString() ?? 'general';
            if (id == null ||
                liveItems.any((n) => n.id == id) ||
                !mounted ||
                !_notificationAllowed(type)) {
              return;
            }
            setState(() {
              liveItems.insert(
                0,
                DemoNotificationData(
                  id: id,
                  title: row['title']?.toString() ?? 'सूचना',
                  message: row['body']?.toString() ?? '',
                  type: type,
                  relatedId: row['related_id']?.toString(),
                  createdAt:
                      DateTime.tryParse(row['created_at']?.toString() ?? '')
                          ?.toLocal(),
                  isRead: row['is_read'] == true,
                ),
              );
            });
          },
        )
        ..subscribe();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = e.toString();
      });
    }
  }

  Future<void> _markRead(DemoNotificationData item) async {
    if (item.isRead) return;
    if (!usingSupabase) {
      setState(() => item.isRead = true);
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', item.id)
          .eq('user_id', user.id);
      if (mounted) setState(() => item.isRead = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('सूचना अपडेट नहीं हुई: $e')),
        );
      }
    }
  }

  Future<void> _openNotificationDestination(DemoNotificationData item) async {
    if (!usingSupabase) return;
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final type =
        item.type.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    final relatedId = item.relatedId?.trim();

    Future<void> openProfile(String profileId) async {
      final rows = await client
          .from('profiles')
          .select(
            'user_id,full_name,role,headline,institution,location,expertise,research_interests,about,avatar_url,cover_url',
          )
          .eq('user_id', profileId)
          .limit(1);
      if (rows.isEmpty) throw Exception('संबंधित Profile नहीं मिली।');
      final row = Map<String, dynamic>.from(rows.first);
      final person = NetworkPerson(
        row['full_name']?.toString().trim().isNotEmpty == true
            ? row['full_name'].toString().trim()
            : 'Network Member',
        row['headline']?.toString().trim().isNotEmpty == true
            ? row['headline'].toString()
            : (row['role']?.toString() ?? ''),
        row['institution']?.toString() ?? '',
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
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PublicProfessionalProfileScreen(person: person),
        ),
      );
    }

    try {
      if (type.contains('message') || type.contains('chat')) {
        if (relatedId == null || relatedId.isEmpty) {
          throw Exception('Chat की जानकारी उपलब्ध नहीं है।');
        }
        String? conversationId;
        final messageRows = await client
            .from('messages')
            .select('conversation_id')
            .eq('id', relatedId)
            .limit(1);
        if (messageRows.isNotEmpty) {
          conversationId = messageRows.first['conversation_id'].toString();
        } else {
          final conversationRows = await client
              .from('conversations')
              .select('id')
              .eq('id', relatedId)
              .limit(1);
          if (conversationRows.isNotEmpty) conversationId = relatedId;
        }
        if (conversationId == null) throw Exception('Conversation नहीं मिली।');
        final memberRows = await client
            .from('conversation_members')
            .select('user_id')
            .eq('conversation_id', conversationId)
            .neq('user_id', user.id)
            .limit(1);
        final otherId = memberRows.isEmpty
            ? null
            : memberRows.first['user_id'].toString();
        String name = 'Member';
        String role = 'Sanskrit Network member';
        String? otherAvatarUrl;
        if (otherId != null) {
          final profileRows = await client
              .from('profiles')
              .select('full_name,headline,institution,avatar_url')
              .eq('user_id', otherId)
              .limit(1);
          if (profileRows.isNotEmpty) {
            final profile = profileRows.first;
            otherAvatarUrl = profile['avatar_url']?.toString();
            name = profile['full_name']?.toString().trim().isNotEmpty == true
                ? profile['full_name'].toString().trim()
                : name;
            role = [
              profile['headline']?.toString() ?? '',
              profile['institution']?.toString() ?? '',
            ].where((v) => v.trim().isNotEmpty).join(' • ');
            if (role.isEmpty) role = 'Sanskrit Network member';
          }
        }
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SupabaseChatScreen(
              chat: DemoChat(
                name,
                role,
                item.message,
                '',
                0,
                navy,
                conversationId: conversationId,
                otherUserId: otherId,
                avatarUrl: otherAvatarUrl,
              ),
            ),
          ),
        );
        return;
      }

      if (type.contains('profile') || type.contains('share_profile')) {
        if (relatedId == null || relatedId.isEmpty) {
          throw Exception('Shared Profile की जानकारी उपलब्ध नहीं है।');
        }
        await openProfile(relatedId);
        return;
      }

      if (type.contains('connection')) {
        if (relatedId != null && relatedId.isNotEmpty) {
          final rows = await client
              .from('connections')
              .select('requester_id,receiver_id,status')
              .eq('id', relatedId)
              .limit(1);
          if (rows.isNotEmpty) {
            final row = rows.first;
            final otherId = row['requester_id'].toString() == user.id
                ? row['receiver_id'].toString()
                : row['requester_id'].toString();
            try {
              await openProfile(otherId);
              return;
            } catch (_) {}
          }
        }
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ConnectionsScreen()),
        );
        return;
      }

      if (type.contains('official') ||
          type.contains('announcement') ||
          type.contains('broadcast')) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OfficialMessagesScreen()),
        );
        return;
      }

      if (type.contains('support') || type.contains('ticket')) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SupportChatScreen(ticketId: relatedId),
          ),
        );
        return;
      }

      if (type.contains('job') || type.contains('application')) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const JobsScreen()),
        );
        return;
      }

      if (type.contains('post') ||
          type.contains('comment') ||
          type.contains('like')) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HomeFeedScreen(initialPostId: relatedId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Notification नहीं खुल सकी: $e')),
        );
      }
    }
  }

  Future<void> _markAllRead() async {
    if (!usingSupabase) {
      setState(() {
        for (final item in _notificationItems()) {
          item.isRead = true;
        }
      });
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
      if (mounted) {
        setState(() {
          for (final item in liveItems) {
            item.isRead = true;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('सभी सूचनाएँ अपडेट नहीं हुईं: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentItems = items;
    final unread = currentItems.where((n) => !n.isRead).length;
    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText('Notifications | सूचनाएँ'),
        actions: [
          TextButton(
            onPressed: unread == 0 ? null : _markAllRead,
            child: const LocalizedText('Mark all read'),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          size: 38,
                          color: Colors.black45,
                        ),
                        const SizedBox(height: 10),
                        const LocalizedText('सूचनाएँ लोड नहीं हो सकीं।'),
                        const SizedBox(height: 6),
                        Text(
                          loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                        TextButton(
                          onPressed: _loadNotifications,
                          child: const LocalizedText('फिर प्रयास करें'),
                        ),
                      ],
                    ),
                  ),
                )
              : currentItems.isEmpty
                  ? const Center(
                      child: LocalizedText('अभी कोई notification नहीं है।'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: currentItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 7),
                      itemBuilder: (context, index) {
                        final n = currentItems[index];
                        final icon = n.type.contains('job')
                            ? Icons.work_outline
                            : n.type.contains('connection')
                                ? Icons.people_outline
                                : n.type.contains('message')
                                    ? Icons.chat_bubble_outline
                                    : Icons.notifications_none;
                        return Card(
                          color: n.isRead ? Colors.white : gold.withOpacity(.12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: navy,
                              child: Icon(icon, color: gold),
                            ),
                            title: Text(
                              n.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: navy,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.message),
                                const SizedBox(height: 3),
                                Text(
                                  '${n.createdAt.day}/${n.createdAt.month}/${n.createdAt.year}  ${TimeOfDay.fromDateTime(n.createdAt).format(context)}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.black45,
                                  ),
                                ),
                              ],
                            ),
                            trailing: n.isRead
                                ? const Icon(Icons.check, color: Colors.black26)
                                : const Icon(Icons.circle, size: 9, color: blue),
                            onTap: () async {
                              await _markRead(n);
                              await _openNotificationDestination(n);
                            },
                          ),
                        );
                      },
                    ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(12),
        child: OutlinedButton.icon(
          onPressed: unread == 0 ? null : _markAllRead,
          icon: const Icon(Icons.done_all),
          label: LocalizedText('सभी पढ़े हुए करें ($unread unread)'),
        ),
      ),
    );
  }
}

/// Supabase-backed comments, likes, replies and moderation UI.
class _InteractivePostCommentsSheet extends StatefulWidget {
  final String postId;
  const _InteractivePostCommentsSheet({required this.postId});
  @override
  State<_InteractivePostCommentsSheet> createState() =>
      _InteractivePostCommentsSheetState();
}

class _InteractivePostCommentsSheetState
    extends State<_InteractivePostCommentsSheet> {
  final _replyController = TextEditingController();
  final _editController = TextEditingController();
  final _newCommentController = TextEditingController();
  late final SupabaseClient _client;
  String? _replyTo;
  String? _replyName;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  List<Map<String, dynamic>> _comments = [];
  Map<String, Map<String, dynamic>> _profiles = {};
<<<<<<< HEAD
  Map<String, List<Map<String, dynamic>> _replies = {};
=======
  Map<String, List<Map<String, dynamic>> _replies = {};
>>>>>>> 69400a8 (Fix malformed generic types in feed.dart)
  Set<String> _likedComments = {};
  Set<String> _likedReplies = {};
  Map<String, int> _commentLikeCounts = {};
  Map<String, int> _replyLikeCounts = {};

  String? get _uid => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _client = Supabase.instance.client;
    _load();
  }

  @override
  void dispose() {
    _replyController.dispose();
    _editController.dispose();
    _newCommentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await _client
          .from('post_comments')
          .select('id,post_id,author_id,body,created_at')
          .eq('post_id', widget.postId)
          .order('created_at');
      final rows = List<Map<String, dynamic>>.from(raw);
      final ids = rows.map((e) => e['id'].toString()).toList();
      final authorIds =
          rows.map((e) => e['author_id'].toString()).toSet().toList();
      final profileRows = authorIds.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _client
                  .from('profiles')
                  .select('user_id,full_name,avatar_url')
                  .inFilter('user_id', authorIds),
            );
      final profiles = <String, Map<String, dynamic>>{
        for (final p in profileRows) p['user_id'].toString(): p,
      };
      final repliesRaw = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _client
                  .from('post_comment_replies')
                  .select('id,comment_id,author_id,body,created_at')
                  .inFilter('comment_id', ids)
                  .order('created_at'),
            );
      final replyAuthors =
          repliesRaw.map((e) => e['author_id'].toString()).toSet().toList();
      if (replyAuthors.isNotEmpty) {
        final more = List<Map<String, dynamic>>.from(
          await _client
              .from('profiles')
              .select('user_id,full_name,avatar_url')
              .inFilter('user_id', replyAuthors),
        );
        for (final p in more) {
          profiles[p['user_id'].toString()] = p;
        }
      }
<<<<<<< HEAD
      final replies = <String, List<Map<String, dynamic>>>{};
=======
      final replies = <String, List<Map<String, dynamic>>{};
>>>>>>> 69400a8 (Fix malformed generic types in feed.dart)
      for (final r in repliesRaw) {
        (replies[r['comment_id'].toString()] ??= <Map<String, dynamic>>[])
            .add(r);
      }
      final commentLikesRaw = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _client
                  .from('post_comment_likes')
                  .select('comment_id,user_id')
                  .inFilter('comment_id', ids),
            );
      final replyIds = repliesRaw.map((e) => e['id'].toString()).toList();
      final replyLikesRaw = replyIds.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _client
                  .from('post_comment_reply_likes')
                  .select('reply_id,user_id')
                  .inFilter('reply_id', replyIds),
            );
      if (!mounted) return;
      setState(() {
        _comments = rows;
        _profiles = profiles;
        _replies = replies;
        _likedComments = commentLikesRaw
            .where((e) => e['user_id'].toString() == _uid)
            .map((e) => e['comment_id'].toString())
            .toSet();
        _likedReplies = replyLikesRaw
            .where((e) => e['user_id'].toString() == _uid)
            .map((e) => e['reply_id'].toString())
            .toSet();
        _commentLikeCounts = {};
        for (final e in commentLikesRaw) {
          final key = e['comment_id'].toString();
          _commentLikeCounts[key] = (_commentLikeCounts[key] ?? 0) + 1;
        }
        _replyLikeCounts = {};
        for (final e in replyLikesRaw) {
          final key = e['reply_id'].toString();
          _replyLikeCounts[key] = (_replyLikeCounts[key] ?? 0) + 1;
        }
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  String _name(String id) => (_profiles[id]?['full_name'] ?? 'Member').toString();
  String _avatar(String id) => (_profiles[id]?['avatar_url'] ?? '').toString();
  Widget _avatarWidget(String id, {double radius = 18}) {
    final url = _avatar(id);
    return CircleAvatar(
      radius: radius,
      backgroundColor: navy.withOpacity(.10),
      backgroundImage: url.isNotEmpty ? CachedNetworkImageProvider(url) : null,
      child: url.isEmpty ? Icon(Icons.person, size: radius, color: navy) : null,
    );
  }

  Future<void> _addComment() async {
    final body = _newCommentController.text.trim();
    if (body.isEmpty || _uid == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('post_comments').insert({
        'post_id': widget.postId,
        'author_id': _uid,
        'body': body,
      });
      _newCommentController.clear();
      await _load();
    } catch (e) {
      _snack('Comment post nahi hua: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _toggleCommentLike(String id) async {
    if (_uid == null) return;
    final liked = _likedComments.contains(id);
    try {
      if (liked) {
        await _client
            .from('post_comment_likes')
            .delete()
            .eq('comment_id', id)
            .eq('user_id', _uid!);
      } else {
        await _client
            .from('post_comment_likes')
            .insert({'comment_id': id, 'user_id': _uid});
      }
      if (mounted) {
        setState(() {
          if (liked) {
            _likedComments.remove(id);
            _commentLikeCounts[id] = ((_commentLikeCounts[id] ?? 1) - 1);
          } else {
            _likedComments.add(id);
            _commentLikeCounts[id] = (_commentLikeCounts[id] ?? 0) + 1;
          }
        });
      }
    } catch (e) {
      _snack('Like update nahi hua: $e');
    }
  }

  Future<void> _toggleReplyLike(String id) async {
    if (_uid == null) return;
    final liked = _likedReplies.contains(id);
    try {
      if (liked) {
        await _client
            .from('post_comment_reply_likes')
            .delete()
            .eq('reply_id', id)
            .eq('user_id', _uid!);
      } else {
        await _client
            .from('post_comment_reply_likes')
            .insert({'reply_id': id, 'user_id': _uid});
      }
      if (mounted) {
        setState(() {
          if (liked) {
            _likedReplies.remove(id);
            _replyLikeCounts[id] = ((_replyLikeCounts[id] ?? 1) - 1);
          } else {
            _likedReplies.add(id);
            _replyLikeCounts[id] = (_replyLikeCounts[id] ?? 0) + 1;
          }
        });
      }
    } catch (e) {
      _snack('Reply like update nahi hua: $e');
    }
  }

  Future<void> _sendReply(String commentId) async {
    final body = _replyController.text.trim();
    if (body.isEmpty || _uid == null) return;
    try {
      await _client.from('post_comment_replies').insert({
        'comment_id': commentId,
        'author_id': _uid,
        'body': body,
      });
      _replyController.clear();
      setState(() {
        _replyTo = null;
        _replyName = null;
      });
      await _load();
    } catch (e) {
      _snack('Reply send nahi hua: $e');
    }
  }

  Future<void> _editComment(Map<String, dynamic> row) async {
    if (row['author_id'].toString() != _uid) return;
    _editController.text = row['body'].toString();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Edit comment'),
        content: TextField(
          controller: _editController,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const LocalizedText('Save'),
          ),
        ],
      ),
    );
    if (ok != true || _editController.text.trim().isEmpty) return;
    try {
      await _client
          .from('post_comments')
          .update({'body': _editController.text.trim()})
          .eq('id', row['id'].toString())
          .eq('author_id', _uid!);
      await _load();
    } catch (e) {
      _snack('Comment edit nahi hua: $e');
    }
  }

  Future<void> _deleteComment(Map<String, dynamic> row) async {
    if (row['author_id'].toString() != _uid) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Delete comment?'),
        content: const LocalizedText('यह comment और इसके replies हट जाएँगे।'),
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
    if (ok != true) return;
    try {
      await _client
          .from('post_comments')
          .delete()
          .eq('id', row['id'].toString())
          .eq('author_id', _uid!);
      await _load();
    } catch (e) {
      _snack('Comment delete nahi hua: $e');
    }
  }

  void _snack(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Widget _replyTile(Map<String, dynamic> reply) {
    final id = reply['id'].toString();
    final authorId = reply['author_id'].toString();
    final liked = _likedReplies.contains(id);
    return Padding(
      padding: const EdgeInsets.only(left: 42, top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _avatarWidget(authorId, radius: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name(authorId),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: navy,
                  ),
                ),
                Text(reply['body'].toString()),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _toggleReplyLike(id),
                    icon: Icon(
                      liked ? Icons.favorite : Icons.favorite_border,
                      size: 14,
                      color: liked ? Colors.red : Colors.black54,
                    ),
                    label: Text(
                      "${tr(liked ? 'Liked' : 'Like')} ${_replyLikeCounts[id] ?? 0}",
                      style: const TextStyle(fontSize: 11),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentTile(Map<String, dynamic> row) {
    final id = row['id'].toString();
    final authorId = row['author_id'].toString();
    final liked = _likedComments.contains(id);
    final replies = _replies[id] ?? const <Map<String, dynamic>>[];
    final mine = authorId == _uid;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _avatarWidget(authorId),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name(authorId),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    Text(row['body'].toString()),
                    Wrap(
                      spacing: 5,
                      children: [
                        TextButton.icon(
                          onPressed: () => _toggleCommentLike(id),
                          icon: Icon(
                            liked ? Icons.favorite : Icons.favorite_border,
                            size: 15,
                            color: liked ? Colors.red : Colors.black54,
                          ),
                          label: Text(
                            "${tr(liked ? 'Liked' : 'Like')} ${_commentLikeCounts[id] ?? 0}",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _replyTo = id;
                            _replyName = _name(authorId);
                          }),
                          child: const LocalizedText(
                            'Reply',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        if (mine)
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.more_horiz, size: 19),
                            onSelected: (v) {
                              if (v == 'edit') _editComment(row);
                              if (v == 'delete') _deleteComment(row);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: LocalizedText('Edit'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: LocalizedText('Delete'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          ...replies.map(_replyTile),
          if (_replyTo == id)
            Padding(
              padding: const EdgeInsets.only(left: 42, top: 5),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyController,
                      autofocus: true,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: '${tr('Reply to')} $_replyName...',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _sendReply(id),
                    icon: const Icon(Icons.send, color: navy),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _replyTo = null),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.of(context).size.height * .82,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: LocalizedText(
                'Comments',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Comments load nahi hue: $_error',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : _comments.isEmpty
                          ? const Center(
                              child: LocalizedText('Abhi koi comment nahi hai.'),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                itemCount: _comments.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (_, i) =>
                                    _commentTile(_comments[i]),
                              ),
                            ),
            ),
            if (_uid != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  8,
                  12,
                  MediaQuery.of(context).viewInsets.bottom + 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newCommentController,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: tr('अपना comment लिखें...'),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: _sending ? null : _addComment,
                      style: IconButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: gold,
                      ),
                      icon: _sending
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(12),
                child: LocalizedText('Comment करने के लिए login करें।'),
              ),
          ],
        ),
      );
}

List<TextSpan> _hashtagSpans(String text, TextStyle baseStyle) {
  final hashtagStyle = baseStyle.copyWith(
    color: blue,
    fontWeight: FontWeight.w600,
  );
  final regex = RegExp(r'(#[A-Za-z0-9_\u0900-\u097F]+)');
  final spans = <TextSpan>[];
  var start = 0;
  for (final m in regex.allMatches(text)) {
    if (m.start > start) {
      spans.add(TextSpan(text: text.substring(start, m.start), style: baseStyle));
    }
    spans.add(TextSpan(text: m.group(0), style: hashtagStyle));
    start = m.end;
  }
  if (start < text.length) {
    spans.add(TextSpan(text: text.substring(start), style: baseStyle));
  }
  return spans;
}

Widget _buildHashtagText(String text, {TextStyle? baseStyle}) {
  final defaultStyle = baseStyle ??
      const TextStyle(fontSize: 14, color: navy, height: 1.45);
  return Text.rich(
    TextSpan(style: defaultStyle, children: _hashtagSpans(text, defaultStyle)),
  );
}
