part of '../../main.dart';

class _MediaLoadError extends StatelessWidget {
  final String message;
  const _MediaLoadError(this.message);
  @override Widget build(BuildContext context) => Container(height: 160, alignment: Alignment.center,
    decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(12)),
    child: Text(message, style: const TextStyle(color: navy)));
}

class FullscreenPhotoScreen extends StatelessWidget {
  final String url;
  const FullscreenPhotoScreen({super.key, required this.url});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
    body: Center(child: InteractiveViewer(
      minScale: .8, maxScale: 5,
      child: Image.network(url, fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) => progress == null ? child : const CircularProgressIndicator(color: gold),
        errorBuilder: (_, __, ___) => const Text('Photo load nahi hui', style: TextStyle(color: Colors.white)),
      ),
    )),
  );
}

class FullscreenVideoScreen extends StatefulWidget {
  final String url;
  const FullscreenVideoScreen({super.key, required this.url});
  @override State<FullscreenVideoScreen> createState() => _FullscreenVideoScreenState();
}
class _FullscreenVideoScreenState extends State<FullscreenVideoScreen> {
  late final VideoPlayerController _controller;
  bool _failed = false;
  bool _controlsVisible = true;
  Timer? _controlsTimer;

  @override void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) setState(() {});
        _controller.play();
        _scheduleHideControls();
      }).catchError((_) { if (mounted) setState(() => _failed = true); });
    _controller.addListener(_videoStateChanged);
  }

  void _videoStateChanged() {
    if (!mounted) return;
    if (!_controller.value.isPlaying && !_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
  }

  void _scheduleHideControls() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && _controller.value.isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _togglePlayback() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      _controlsTimer?.cancel();
      setState(() => _controlsVisible = true);
    } else {
      _controller.play();
      setState(() => _controlsVisible = true);
      _scheduleHideControls();
    }
  }

  void _revealControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    if (_controller.value.isPlaying) _scheduleHideControls();
  }

  @override void dispose() {
    _controlsTimer?.cancel();
    _controller.removeListener(_videoStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
    body: Center(child: _failed
      ? const Text('Video load nahi hua', style: TextStyle(color: Colors.white))
      : !_controller.value.isInitialized
        ? const CircularProgressIndicator(color: gold)
        : AspectRatio(aspectRatio: _controller.value.aspectRatio, child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _revealControls,
            child: Stack(alignment: Alignment.center, children: [
              VideoPlayer(_controller),
              if (_controlsVisible)
                Center(child: IconButton.filledTonal(
                  onPressed: _togglePlayback,
                  iconSize: 54,
                  icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow))),
              if (_controlsVisible)
                Positioned(bottom: 8, left: 12, right: 12,
                  child: VideoProgressIndicator(_controller, allowScrubbing: true,
                    colors: const VideoProgressColors(playedColor: gold, bufferedColor: Colors.white54, backgroundColor: Colors.white24))),
            ]),
          ))),
  );
}

class NetworkVideoPreview extends StatefulWidget {
  final String url;
  const NetworkVideoPreview({super.key, required this.url});
  @override State<NetworkVideoPreview> createState() => _NetworkVideoPreviewState();
}
class _NetworkVideoPreviewState extends State<NetworkVideoPreview> {
  late final VideoPlayerController _controller;
  bool _failed = false;
  bool _controlsVisible = true;
  Timer? _controlsTimer;

  @override void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) { if (mounted) setState(() {}); })
      .catchError((_) { if (mounted) setState(() => _failed = true); });
    _controller.addListener(_videoStateChanged);
  }

  void _videoStateChanged() {
    if (!mounted) return;
    if (!_controller.value.isPlaying) {
      _controlsTimer?.cancel();
      if (!_controlsVisible) setState(() => _controlsVisible = true);
    }
  }

  void _showControlsTemporarily() {
    _controlsTimer?.cancel();
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    if (_controller.value.isPlaying) {
      _controlsTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && _controller.value.isPlaying) {
          setState(() => _controlsVisible = false);
        }
      });
    }
  }

  void _togglePlayback() {
    if (_controller.value.isPlaying) {
      _controller.pause();
      _controlsTimer?.cancel();
      setState(() => _controlsVisible = true);
    } else {
      _controller.play();
      setState(() => _controlsVisible = true);
      _showControlsTemporarily();
    }
  }

  @override void dispose() {
    _controlsTimer?.cancel();
    _controller.removeListener(_videoStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) {
    if (_failed) return const _MediaLoadError('Video load nahi hua');
    if (!_controller.value.isInitialized) return const SizedBox(height: 190, child: Center(child: CircularProgressIndicator()));
    return ClipRRect(borderRadius: BorderRadius.circular(12), child: AspectRatio(
      aspectRatio: _controller.value.aspectRatio,
      child: Stack(alignment: Alignment.center, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Keep playback inside the post card. Tapping the video surface
          // toggles playback instead of navigating to a fullscreen screen.
          onTap: _togglePlayback,
          child: SizedBox.expand(child: VideoPlayer(_controller)),
        ),
        if (_controlsVisible)
          Center(child: AnimatedOpacity(
            opacity: 1,
            duration: const Duration(milliseconds: 160),
            child: IconButton.filledTonal(
              onPressed: _togglePlayback,
              iconSize: 38,
              icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
            ),
          )),
        Positioned(
          top: 7,
          right: 7,
          child: Material(
            color: Colors.black.withOpacity(.55),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Fullscreen',
              constraints: const BoxConstraints.tightFor(width: 38, height: 38),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.fullscreen, color: Colors.white, size: 23),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => FullscreenVideoScreen(url: widget.url),
              )),
            ),
          ),
        ),
      ]),
    ));
  }
}

// Legacy V7 feed widget retained for compatibility.
class FeedPost extends StatefulWidget {
  final String name, role, text, tags;
  const FeedPost({super.key, required this.name, required this.role, required this.text, required this.tags});
  @override State<FeedPost> createState() => _FeedPostState();
}
class _FeedPostState extends State<FeedPost> {
  bool liked = false;
  @override Widget build(BuildContext context) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 13), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [CircleAvatar(backgroundColor: navy, child: Icon(Icons.person, color: gold)), SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(widget.role, style: const TextStyle(fontSize: 12, color: Colors.black54))])), const Icon(Icons.more_horiz)]),
    SizedBox(height: 13), Text(widget.text, style: const TextStyle(height: 1.4)), SizedBox(height: 9),
    Text(widget.tags, style: const TextStyle(color: blue, fontWeight: FontWeight.w600)),
    Divider(height: 22),
    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      TextButton.icon(onPressed: () => setState(() => liked = !liked), icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined, color: liked ? blue : Colors.black54), label: Text(liked ? 'Liked' : 'Like')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.mode_comment_outlined), label: LocalizedText('Comment')),
      TextButton.icon(onPressed: () {}, icon: const Icon(Icons.share_outlined), label: LocalizedText('Share')),
    ]),
  ])));
}

class _ProfilePostBody extends StatefulWidget {
  final String text;
  const _ProfilePostBody({required this.text});
  @override State<_ProfilePostBody> createState() => _ProfilePostBodyState();
}
class _ProfilePostBodyState extends State<_ProfilePostBody> {
  bool _expanded = false;
  @override Widget build(BuildContext context) {
    final text = widget.text.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(height: 1.4)),
        textDirection: Directionality.of(context), maxLines: 4,
      )..layout(maxWidth: constraints.maxWidth);
      final overflow = painter.didExceedMaxLines;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SelectableText(text, maxLines: _expanded ? null : 4,
          style: const TextStyle(height: 1.4),
          // Text overflow is controlled by the collapsed maxLines.
        ),
        if (overflow) Align(alignment: Alignment.centerLeft, child: TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          child: Text(_expanded ? 'Show less' : 'See more'),
        )),
      ]);
    });
  }
}

class _OwnProfilePostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final String authorName;
  final String? avatarUrl;
  const _OwnProfilePostCard({required this.post, required this.authorName, this.avatarUrl});
  @override State<_OwnProfilePostCard> createState() => _OwnProfilePostCardState();
}
class _OwnProfilePostCardState extends State<_OwnProfilePostCard> {
  bool _expanded = false, _liked = false, _busy = false, _translating = false, _deleted = false;
  int _likeCount = 0, _commentCount = 0;
  String? _translated;
  String get _body => (widget.post['body'] ?? '').toString();
  String get _id => (widget.post['id'] ?? '').toString();
  SupabaseClient? get _client => SupabaseConfig.isConfigured ? Supabase.instance.client : null;

  @override void initState() { super.initState(); _loadLikes(); }

  Future<void> _loadLikes() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) return;
    try {
      final rows = await client.from('post_likes').select('user_id').eq('post_id', _id);
      final list = List<Map<String, dynamic>>.from(rows);
      final commentRows = await client.from('post_comments').select('id').eq('post_id', _id);
      if (!mounted) return;
      setState(() {
        _likeCount = list.length;
        _commentCount = (commentRows as List).length;
        _liked = list.any((r) => r['user_id'].toString() == user.id);
      });
    } catch (e) { debugPrint('Profile post likes load failed: $e'); }
  }

  Future<void> _toggleLike() async {
    final client = _client; final user = client?.auth.currentUser;
    if (_busy) return;
    if (client == null || user == null || _id.isEmpty) { _message('Like करने के लिए login करें।'); return; }
    setState(() => _busy = true);
    try {
      if (_liked) {
        await client.from('post_likes').delete().eq('post_id', _id).eq('user_id', user.id);
        if (mounted) setState(() { _liked = false; if (_likeCount > 0) _likeCount--; });
      } else {
        await client.from('post_likes').insert({'post_id': _id, 'user_id': user.id});
        if (mounted) setState(() { _liked = true; _likeCount++; });
      }
    } catch (e) { _message('Like update नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  Future<void> _showLikes() async {
    final client = _client;
    if (client == null || _id.isEmpty) return;
    try {
      final rows = await client.from('post_likes').select('user_id').eq('post_id', _id);
      final ids = List<Map<String, dynamic>>.from(rows)
          .map((r) => (r['user_id'] ?? '').toString()).where((v) => v.isNotEmpty).toList();
      final people = ids.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await client.from('profiles')
          .select('user_id,full_name,avatar_url,role').inFilter('user_id', ids));
      if (!mounted) return;
      await showModalBottomSheet<void>(context: context, showDragHandle: true,
        builder: (ctx) => SizedBox(height: 420, child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: Text('Likes',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy))),
          Expanded(child: people.isEmpty ? const Center(child: Text('अभी कोई like नहीं है।')) :
            ListView(children: people.map((p) {
              final avatar = (p['avatar_url'] ?? '').toString();
              return ListTile(
                leading: CircleAvatar(backgroundColor: navy,
                  backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                  child: avatar.isEmpty ? const Icon(Icons.person, color: gold) : null),
                title: Text((p['full_name'] ?? 'Member').toString()),
                subtitle: Text((p['role'] ?? '').toString()),
              );
            }).toList())),
        ])));
    } catch (e) { _message('Likes load नहीं हुए: $e'); }
  }

  Future<void> _showComments() async {
    final client = _client;
    if (client == null || _id.isEmpty) return;
    try {
      final rows = await client.from('post_comments').select('id,body,author_id,created_at')
        .eq('post_id', _id).order('created_at');
      final comments = List<Map<String, dynamic>>.from(rows);
      if (!mounted) return;
      await showModalBottomSheet<void>(context: context, showDragHandle: true,
        builder: (ctx) => SizedBox(height: MediaQuery.of(ctx).size.height * .65,
          child: Column(children: [
            const Padding(padding: EdgeInsets.all(14), child: Text('Comments',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: navy))),
            Expanded(child: comments.isEmpty ? const Center(child: Text('अभी कोई comment नहीं है।')) :
              ListView(children: comments.map((c) => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text((c['body'] ?? '').toString()),
              )).toList())),
          ])));
    } catch (e) { _message('Comments load नहीं हुए: $e'); }
  }

  Future<void> _openCommentComposer() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null || _id.isEmpty) {
      _message('Comment करने के लिए login करें।'); return;
    }
    final controller = TextEditingController();
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Row(children: [
          Expanded(child: TextField(controller: controller, autofocus: true,
            minLines: 1, maxLines: 4,
            decoration: const InputDecoration(hintText: 'अपनी टिप्पणी लिखें...'))),
          IconButton(icon: const Icon(Icons.send, color: navy), onPressed: () async {
            final body = controller.text.trim(); if (body.isEmpty) return;
            try {
              await client.from('post_comments').insert({'post_id': _id, 'author_id': user.id, 'body': body});
              if (!mounted) return;
              Navigator.pop(ctx);
              await _loadLikes();
            } catch (e) { _message('Comment भेजा नहीं गया: $e'); }
          }),
        ]),
      ));
    controller.dispose();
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
        content: TextField(controller: controller, minLines: 3, maxLines: 7,
          decoration: const InputDecoration(hintText: 'पोस्ट अपडेट करें...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty || !mounted) return;
    try {
      await client.from('posts').update({
        'body': updated,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', _id).eq('author_id', user.id);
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await client.from('posts').delete().eq('id', _id).eq('author_id', user.id);
      if (mounted) setState(() => _deleted = true);
    } catch (e) {
      _message('Post delete नहीं हुई: $e');
    }
  }

  Future<void> _translate() async {
    final client = _client; final user = client?.auth.currentUser;
    if (client == null || user == null) { _message('अनुवाद के लिए login करें।'); return; }
    if (_body.trim().isEmpty) return;
    const langs = {'हिन्दी':'hi-IN','English':'en-IN','संस्कृतम्':'sa-IN','বাংলা':'bn-IN','ગુજરાતી':'gu-IN','मराठी':'mr-IN','தமிழ்':'ta-IN','తెలుగు':'te-IN'};
    String target = 'hi-IN';
    final chosen = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const Text('पोस्ट का अनुवाद'), children: langs.entries.map((e) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, e.value), child: Text(e.key))).toList()));
    if (chosen == null || !mounted) return; target = chosen;
    setState(() => _translating = true);
    try {
      final source = RegExp(r'[A-Za-z]').hasMatch(_body) ? 'en-IN' : 'hi-IN';
      final response = await client.functions.invoke('translate-post', body: {'input': _body, 'source_language_code': source, 'target_language_code': target});
      final value = response.data is Map ? response.data['translated_text']?.toString() : null;
      if (response.status < 200 || response.status >= 300 || value == null || value.isEmpty) throw Exception('अनुवाद सेवा से सही उत्तर नहीं मिला।');
      if (mounted) setState(() => _translated = value);
    } catch (e) { _message('अनुवाद नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _translating = false); }
  }

  @override Widget build(BuildContext context) {
    if (_deleted) return const SizedBox.shrink();
    final media = (widget.post['media_urls'] as List?)?.whereType<String>().toList() ?? <String>[];
    final isVideo = (widget.post['post_type'] ?? '').toString().toLowerCase() == 'video';
    final longText = _body.length > 260;
    final hashtags = RegExp(r'#[A-Za-z0-9_\u0900-\u097F]+').allMatches(_body).map((m) => m.group(0)!).toList();
    return Card(color: Colors.white, margin: const EdgeInsets.only(top: 8), clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [CircleAvatar(backgroundColor: gold, backgroundImage: (widget.avatarUrl ?? '').isNotEmpty ? NetworkImage(widget.avatarUrl!) : null, child: (widget.avatarUrl ?? '').isEmpty ? const Icon(Icons.person, color: navy) : null), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.authorName, style: const TextStyle(fontWeight: FontWeight.bold, color: navy)), Text(postTimeLabel(DateTime.tryParse(widget.post['created_at']?.toString() ?? '')?.toLocal()), style: const TextStyle(fontSize: 11, color: Colors.black54))])), const Icon(Icons.public, size: 17, color: Colors.black45), if (_client?.auth.currentUser?.id == (widget.post['author_id'] ?? '').toString()) PopupMenuButton<String>(padding: EdgeInsets.zero, onSelected: (value) { if (value == 'edit') _editPost(); if (value == 'delete') _deletePost(); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit post')), PopupMenuItem(value: 'delete', child: Text('Delete post'))])] ),
        if (_body.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_translated ?? _body, maxLines: longText && !_expanded ? 7 : null, overflow: longText && !_expanded ? TextOverflow.ellipsis : TextOverflow.visible, style: const TextStyle(height: 1.45)),
          if (longText) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => _expanded = !_expanded), child: Text(_expanded ? 'Show less' : 'See more'))),
          if (hashtags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Wrap(spacing: 6, children: hashtags.map((tag) => Text(tag, style: const TextStyle(color: blue, fontWeight: FontWeight.w600))).toList())),
          if (_translated != null) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => _translated = null), child: const Text('मूल पोस्ट दिखाएँ'))),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _translating ? null : _translate,
              icon: _translating
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.translate, size: 18),
              label: const Text('Translate'),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
            ),
          ),
        ],
        if (media.isNotEmpty) ...media.map((url) => Padding(padding: const EdgeInsets.only(top: 8), child: isVideo ? NetworkVideoPreview(url: url) : ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(url, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 80, child: Center(child: Icon(Icons.broken_image_outlined))))))),
        const Divider(height: 22),
        Row(children: [
          InkWell(onTap: _showLikes, child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Text('$_likeCount likes', style: const TextStyle(fontSize: 12, color: blue)))),
          const Spacer(),
          InkWell(onTap: _showComments, child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Text('$_commentCount comments', style: const TextStyle(fontSize: 12, color: blue)))),
        ]),
        Row(children: [
          Expanded(child: TextButton.icon(onPressed: _busy ? null : _toggleLike, icon: Icon(_liked ? Icons.thumb_up : Icons.thumb_up_outlined, color: _liked ? blue : Colors.black54), label: const Text('Like', maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis), style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)))),
          Expanded(child: TextButton.icon(onPressed: _openCommentComposer, icon: const Icon(Icons.mode_comment_outlined), label: const Text('Comment', maxLines: 1, softWrap: false, overflow: TextOverflow.visible), style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)))),
          Expanded(child: TextButton.icon(onPressed: () => SharePlus.instance.share(ShareParams(text: 'Sanskrit Professional Network\n${widget.authorName}\n$_body\nपूरा पोस्ट ऐप में खोलें: sanskritnetwork://post/${Uri.encodeComponent(_id)}')), icon: const Icon(Icons.share_outlined), label: const Text('Share', maxLines: 1, softWrap: false), style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)))),
        ]),
      ])));
  }
}

class _EmptyInfo extends StatelessWidget {
  final String text;
  const _EmptyInfo(this.text);
  @override Widget build(BuildContext context) => Text(text, style: const TextStyle(color: Colors.black54, height: 1.4));
}
class SimpleScreen extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const SimpleScreen({super.key, required this.title, required this.subtitle, required this.icon});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 68, color: blue), SizedBox(height: 15), Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)), SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center), SizedBox(height: 15), Chip(label: LocalizedText('शीघ्रमेव • Coming soon'))]))));
}
