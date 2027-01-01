part of '../../main.dart';

/// Extracts the first YouTube URL from any text (posts, comments, chat, jobs).
String? extractYouTubeUrl(String text) {
  final match = RegExp(
    r'(https?:\/\/(?:www\.|m\.)?(?:youtube\.com\/(?:watch\?[^\s]+|shorts\/[^\s]+|live\/[^\s]+)|youtu\.be\/[^\s]+))',
    caseSensitive: false,
  ).firstMatch(text);
  return match?.group(1);
}

/// Extracts the 11-character YouTube video ID for thumbnail preview.
String? extractYouTubeVideoId(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) return null;
  final host = uri.host.toLowerCase();
  if (host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
    return uri.pathSegments.first;
  }
  if (host.contains('youtube.com')) {
    if (uri.queryParameters['v'] != null && uri.queryParameters['v']!.isNotEmpty) {
      return uri.queryParameters['v'];
    }
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments.first == 'shorts' ||
            uri.pathSegments.first == 'live' ||
            uri.pathSegments.first == 'embed')) {
      return uri.pathSegments[1];
    }
  }
  return null;
}

class YouTubeLinkPreviewCard extends StatelessWidget {
  final String url;
  final bool compact;
  const YouTubeLinkPreviewCard({
    super.key,
    required this.url,
    this.compact = false,
  });

  Future<void> _openYouTube(BuildContext context) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('YouTube link open nahi hua: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final videoId = extractYouTubeVideoId(url);
    final thumbUrl =
        videoId == null ? null : 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
    return InkWell(
      onTap: () => _openYouTube(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold.withOpacity(.55)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (thumbUrl != null)
              Stack(
                alignment: Alignment.center,
                children: [
                  appCachedNetworkImageProvider(
                    thumbUrl,
                    width: double.infinity,
                    height: compact ? 135 : 185,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade700.withOpacity(.92),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  const Icon(
                    Icons.ondemand_video_rounded,
                    color: Colors.red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.open_in_new, size: 16, color: blue),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaLoadError extends StatelessWidget {
  final String message;
  const _MediaLoadError(this.message);
  @override
  Widget build(BuildContext context) => Container(
    height: 160,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(message, style: const TextStyle(color: navy)),
  );
}

class FullscreenPhotoScreen extends StatelessWidget {
  final String url;
  const FullscreenPhotoScreen({super.key, required this.url});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    body: Center(
      child: InteractiveViewer(
        minScale: .8,
        maxScale: 5,
        child: appCachedNetworkImageProvider(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : const CircularProgressIndicator(color: gold),
          errorBuilder: (_, __, ___) => const Text(
            'Photo load nahi hui',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

// Legacy V7 feed widget retained for compatibility.
class FeedPost extends StatefulWidget {
  final String name, role, text, tags;
  const FeedPost({
    super.key,
    required this.name,
    required this.role,
    required this.text,
    required this.tags,
  });
  @override
  State<FeedPost> createState() => _FeedPostState();
}

class _FeedPostState extends State<FeedPost> {
  bool liked = false;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 13),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: navy,
                child: Icon(Icons.person, color: gold),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    Text(
                      widget.role,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_horiz),
            ],
          ),
          const SizedBox(height: 13),
          Text(widget.text, style: const TextStyle(height: 1.4)),
          const SizedBox(height: 9),
          Text(
            widget.tags,
            style: const TextStyle(color: blue, fontWeight: FontWeight.w600),
          ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              TextButton.icon(
                onPressed: () => setState(() => liked = !liked),
                icon: Icon(
                  liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  color: liked ? blue : Colors.black54,
                ),
                label: Text(liked ? 'Liked' : 'Like'),
              ),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.mode_comment_outlined),
                label: const LocalizedText('Comment'),
              ),
              TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.share_outlined),
                label: const LocalizedText('Share'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ProfilePostBody extends StatefulWidget {
  final String text;
  const _ProfilePostBody({required this.text});
  @override
  State<_ProfilePostBody> createState() => _ProfilePostBodyState();
}

class _ProfilePostBodyState extends State<_ProfilePostBody> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final text = widget.text.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: const TextStyle(height: 1.4)),
          textDirection: Directionality.of(context),
          maxLines: 4,
        )..layout(maxWidth: constraints.maxWidth);
        final overflow = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              text,
              maxLines: _expanded ? null : 4,
              style: const TextStyle(height: 1.4),
            ),
            if (overflow)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Show less' : 'See more'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OwnProfilePostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final String authorName;
  final String? avatarUrl;
  const _OwnProfilePostCard({
    required this.post,
    required this.authorName,
    this.avatarUrl,
  });
  @override
  State<_OwnProfilePostCard> createState() => _OwnProfilePostCardState();
}

class _OwnProfilePostCardState extends State<_OwnProfilePostCard> {
  bool _expanded = false;
  bool _liked = false;
  bool _saved = false;
  bool _busy = false;
  bool _translating = false;
  bool _deleted = false;
  int _likeCount = 0;
  int _commentCount = 0;
  String? _translated;

  String get _body => (widget.post['body'] ?? '').toString();
  String get _id => (widget.post['id'] ?? '').toString();
  SupabaseClient? get _client =>
      SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  @override
  void initState() {
    super.initState();
    _loadEngagement();
  }

  Future<void> _loadEngagement() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) return;
    try {
      final results = await Future.wait<dynamic>([
        client.from('post_likes').select('user_id').eq('post_id', _id),
        client.from('post_comments').select('id').eq('post_id', _id),
        client
            .from('saved_posts')
            .select('post_id')
            .eq('post_id', _id)
            .eq('user_id', user.id)
            .maybeSingle(),
      ]);
      final likeList = List<Map<String, dynamic>>.from(results[0] as List);
      final commentList = results[1] as List;
      final savedRow = results[2];
      if (!mounted) return;
      setState(() {
        _likeCount = likeList.length;
        _commentCount = commentList.length;
        _liked = likeList.any((r) => r['user_id'].toString() == user.id);
        _saved = savedRow != null;
      });
    } catch (e) {
      debugPrint('Profile post engagement load failed: $e');
    }
  }

  Future<void> _toggleLike() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (_busy) return;
    if (client == null || user == null || _id.isEmpty) {
      _message('Like करने के लिए login करें।');
      return;
    }
    setState(() => _busy = true);
    try {
      if (_liked) {
        await client
            .from('post_likes')
            .delete()
            .eq('post_id', _id)
            .eq('user_id', user.id);
        if (mounted) {
          setState(() {
            _liked = false;
            if (_likeCount > 0) _likeCount--;
          });
        }
      } else {
        await client
            .from('post_likes')
            .insert({'post_id': _id, 'user_id': user.id});
        if (mounted) {
          setState(() {
            _liked = true;
            _likeCount++;
          });
        }
      }
    } catch (e) {
      _message('Like update नहीं हुआ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSave() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) {
      _message('Save करने के लिए login करें।');
      return;
    }
    try {
      if (_saved) {
        await client
            .from('saved_posts')
            .delete()
            .eq('post_id', _id)
            .eq('user_id', user.id);
      } else {
        await client
            .from('saved_posts')
            .insert({'post_id': _id, 'user_id': user.id});
      }
      if (mounted) setState(() => _saved = !_saved);
    } catch (e) {
      _message('Save update नहीं हुआ: $e');
    }
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(value)),
      );
    }
  }

  Future<void> _showLikes() async {
    final client = _client;
    if (client == null || _id.isEmpty) return;
    try {
      final rows =
          await client.from('post_likes').select('user_id').eq('post_id', _id);
      final ids = List<Map<String, dynamic>>.from(rows)
          .map((r) => (r['user_id'] ?? '').toString())
          .where((v) => v.isNotEmpty)
          .toList();
      final people = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await client
                  .from('profiles')
                  .select('user_id,full_name,avatar_url,role')
                  .inFilter('user_id', ids),
            );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SizedBox(
          height: 420,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Liked by',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: people.isEmpty
                    ? const Center(child: Text('अभी कोई like नहीं है।'))
                    : ListView(
                        children: people.map((p) {
                          final avatar = (p['avatar_url'] ?? '').toString();
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: navy,
                              backgroundImage: avatar.isNotEmpty
                                  ? CachedNetworkImageProvider(avatar)
                                  : null,
                              child: avatar.isEmpty
                                  ? const Icon(Icons.person, color: gold)
                                  : null,
                            ),
                            title: Text((p['full_name'] ?? 'Member').toString()),
                            subtitle: Text((p['role'] ?? '').toString()),
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      _message('Likes load नहीं हुए: $e');
    }
  }

  /// Opens the exact same interactive comments sheet as Home Feed (likes, replies, edit/delete).
  Future<void> _openInteractiveComments() async {
    if (_client == null || _id.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _InteractivePostCommentsSheet(postId: _id),
    );
    await _loadEngagement();
  }

  Future<void> _editPost() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) return;
    if ((widget.post['author_id'] ?? '').toString() != user.id) {
      _message('आप केवल अपनी पोस्ट edit कर सकते हैं।');
      return;
    }
    final controller = TextEditingController(text: _body);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Post'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 7,
          decoration: const InputDecoration(hintText: 'पोस्ट अपडेट करें...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty || !mounted) return;
    try {
      await client
          .from('posts')
          .update({
            'body': updated,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', _id)
          .eq('author_id', user.id);
      if (mounted) {
        setState(() {
          widget.post['body'] = updated;
          _translated = null;
        });
        _message('पोस्ट अपडेट हो गई।');
      }
    } catch (e) {
      _message('Post update नहीं हुई: $e');
    }
  }

  Future<void> _deletePost() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) return;
    if ((widget.post['author_id'] ?? '').toString() != user.id) {
      _message('आप केवल अपनी पोस्ट delete कर सकते हैं।');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('यह पोस्ट स्थायी रूप से हट जाएगी।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await client
          .from('posts')
          .delete()
          .eq('id', _id)
          .eq('author_id', user.id);
      if (mounted) setState(() => _deleted = true);
    } catch (e) {
      _message('Post delete नहीं हुई: $e');
    }
  }

  Future<void> _translate() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      _message('अनुवाद के लिए login करें।');
      return;
    }
    if (_body.trim().isEmpty) return;
    const langs = {
      'हिन्दी': 'hi-IN',
      'English': 'en-IN',
      'संस्कृतम्': 'sa-IN',
      'বাংলা': 'bn-IN',
      'ગુજરાતી': 'gu-IN',
      'मराठी': 'mr-IN',
      'தமிழ்': 'ta-IN',
      'తెలుగు': 'te-IN',
    };
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('पोस्ट का अनुवाद'),
        children: langs.entries
            .map(
              (e) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, e.value),
                child: Text(e.key),
              ),
            )
            .toList(),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() => _translating = true);
    try {
      final source = RegExp(r'[A-Za-z]').hasMatch(_body) ? 'en-IN' : 'hi-IN';
      final response = await client.functions.invoke(
        'translate-post',
        body: {
          'input': _body,
          'source_language_code': source,
          'target_language_code': chosen,
        },
      );
      final value =
          response.data is Map ? response.data['translated_text']?.toString() : null;
      if (response.status < 200 ||
          response.status >= 300 ||
          value == null ||
          value.isEmpty) {
        throw Exception('अनुवाद सेवा से सही उत्तर नहीं मिला।');
      }
      if (mounted) setState(() => _translated = value);
    } catch (e) {
      _message('अनुवाद नहीं हुआ: $e');
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Widget _buildMediaItem(String url, String postType) {
    final lower = url.toLowerCase().split('?').first;
    final isVideo = postType == 'video' ||
        lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv');
    if (isVideo) return const SizedBox.shrink();

    final isDocument = postType == 'document' ||
        lower.endsWith('.pdf') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.docx');
    if (isDocument) {
      final fileName = Uri.decodeComponent(url.split('/').last.split('?').first);
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold),
        ),
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf, size: 32, color: navy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: navy, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: () async {
                final uri = Uri.tryParse(url);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: const Text('Open'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: appCachedNetworkImageProvider(
            url,
            width: double.infinity,
            height: 225,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const _MediaLoadError('Photo load nahi hui'),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_deleted) return const SizedBox.shrink();
    final media =
        (widget.post['media_urls'] as List?)?.whereType<String>().toList() ??
            <String>[];
    final postType = (widget.post['post_type'] ?? '').toString().toLowerCase();
    final longText = _body.length > 260;
    final hashtags = RegExp(r'#[A-Za-z0-9_\u0900-\u097F]+')
        .allMatches(_body)
        .map((m) => m.group(0)!)
        .toList();
    final ytUrl = extractYouTubeUrl(_body);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(top: 10),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: gold,
                  backgroundImage: (widget.avatarUrl ?? '').isNotEmpty
                      ? CachedNetworkImageProvider(widget.avatarUrl!)
                      : null,
                  child: (widget.avatarUrl ?? '').isEmpty
                      ? const Icon(Icons.person, color: navy)
                      : null,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      Text(
                        postTimeLabel(
                          DateTime.tryParse(
                            widget.post['created_at']?.toString() ?? '',
                          )?.toLocal(),
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.public, size: 17, color: Colors.black45),
                if (_client?.auth.currentUser?.id ==
                    (widget.post['author_id'] ?? '').toString())
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'edit') _editPost();
                      if (value == 'delete') _deletePost();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit post')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete post'),
                      ),
                    ],
                  ),
              ],
            ),
            if (_body.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectionArea(
                child: Text(
                  _translated ?? _body,
                  maxLines: longText && !_expanded ? 7 : null,
                  overflow: longText && !_expanded
                      ? TextOverflow.ellipsis
                      : TextOverflow.visible,
                  style: const TextStyle(height: 1.45),
                ),
              ),
              if (longText)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? 'Show less' : 'See more'),
                  ),
                ),
              if (hashtags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(
                    spacing: 6,
                    children: hashtags
                        .map(
                          (tag) => Text(
                            tag,
                            style: const TextStyle(
                              color: blue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              if (_translated != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _translated = null),
                    child: const Text('मूल पोस्ट दिखाएँ'),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _translating ? null : _translate,
                  icon: _translating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.translate, size: 18),
                  label: const Text('Translate'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                  ),
                ),
              ),
            ],
            if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl),
            if (media.isNotEmpty)
              ...media.map((url) => _buildMediaItem(url, postType)),
            const Divider(height: 22),
            Row(
              children: [
                InkWell(
                  onTap: _showLikes,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 2,
                    ),
                    child: Text(
                      '$_likeCount likes',
                      style: const TextStyle(fontSize: 12, color: blue),
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: _openInteractiveComments,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 2,
                    ),
                    child: Text(
                      '$_commentCount comments',
                      style: const TextStyle(fontSize: 12, color: blue),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _busy ? null : _toggleLike,
                    icon: Icon(
                      _liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      size: 18,
                      color: _liked ? blue : Colors.black54,
                    ),
                    label: Text(
                      _liked ? 'Liked' : 'Like',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: _openInteractiveComments,
                    icon: const Icon(Icons.mode_comment_outlined, size: 18),
                    label: const Text(
                      'Comment',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(
                        text:
                            'Sanskrit Professional Network\n${widget.authorName}\n$_body\nपूरा पोस्ट ऐप में खोलें: sanskritnetwork://post/${Uri.encodeComponent(_id)}',
                      ),
                    ),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text(
                      'Share',
                      maxLines: 1,
                      softWrap: false,
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: IconButton(
                    tooltip: _saved ? 'Saved' : 'Save post',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 40,
                    ),
                    onPressed: _toggleSave,
                    icon: Icon(
                      _saved ? Icons.bookmark : Icons.bookmark_border,
                      color: _saved ? blue : Colors.black54,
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
}

class _EmptyInfo extends StatelessWidget {
  final String text;
  const _EmptyInfo(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: Colors.black54, height: 1.4));
}

class SimpleScreen extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const SimpleScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 68, color: blue),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center),
            const SizedBox(height: 15),
            const Chip(label: LocalizedText('शीघ्रमेव • Coming soon')),
          ],
        ),
      ),
    ),
  );
}


Widget appCachedNetworkImageProvider(
  String url, {
  double? width,
  double? height,
  BoxFit? fit,
  ImageErrorWidgetBuilder? errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
}) => Image(
  image: CachedNetworkImageProvider(url),
  width: width,
  height: height,
  fit: fit,
  errorBuilder: errorBuilder,
  loadingBuilder: loadingBuilder,
);
