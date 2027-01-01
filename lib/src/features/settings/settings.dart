part of '../../../main.dart';

class VerificationApplication {
  VerificationApplication({
    required this.id, required this.name, required this.designation,
    required this.institution, required this.department,
    required this.qualification, required this.experience,
    required this.email, required this.documentName,
    required this.badgeType, required this.status,
  });
  final String id, name, designation, institution, department;
  final String qualification, experience, email, documentName, badgeType;
  String status;
  String adminNote = '';
}
class VerificationDemoStore {
  VerificationDemoStore._();
  static final instance = VerificationDemoStore._();
  final List<VerificationApplication> applications = [];
  int _counter = 1;
  String nextId() => 'SPN-VFY-${DateTime.now().year}-${(_counter++).toString().padLeft(4, '0')}';
}
class ScholarVerificationScreen extends StatefulWidget {
  const ScholarVerificationScreen({super.key});
  @override State<ScholarVerificationScreen> createState() => _ScholarVerificationScreenState();
}
class _ScholarVerificationScreenState extends State<ScholarVerificationScreen> {
  static const roles = [
    'Vice Chancellor', 'Pro Vice Chancellor', 'Director', 'Registrar', 'HOD',
    'Professor', 'Assistant Professor', 'Sanskrit Teacher', 'PhD Scholar', 'Student Scholar',
  ];
  final name = TextEditingController();
  final institution = TextEditingController();
  final department = TextEditingController();
  final qualification = TextEditingController();
  final experience = TextEditingController();
  final email = TextEditingController();
  String role = roles.first;
  String documentName = '';
  bool subscriptionEligible = false;
  bool get authorityRole => roles.take(5).contains(role);
  String get badgeType {
    if (roles.take(5).contains(role)) return VerifiedBadgeStyle.authority;
    if (roles.skip(5).take(3).contains(role)) return VerifiedBadgeStyle.academic;
    if (role == 'PhD Scholar') return VerifiedBadgeStyle.phd;
    return VerifiedBadgeStyle.student;
  }
  @override
  void dispose() {
    name.dispose(); institution.dispose(); department.dispose();
    qualification.dispose(); experience.dispose(); email.dispose();
    super.dispose();
  }
  void submit() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scholar verification अभी live backend से जुड़ा नहीं है। कोई आवेदन जमा नहीं हुआ।')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: LocalizedText('Scholar Verification')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LocalizedText('Verified Scholar & Teacher', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            LocalizedText('अपनी academic identity verify कराने के लिए आवेदन करें। Badge केवल admin द्वारा documents review के बाद जारी होगा।', style: TextStyle(color: Colors.white70, height: 1.4)),
          ]),
        ),
        SizedBox(height: 14),
        LocalizedText('Verification Categories', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: [
          Chip(label: LocalizedText('Distinguished Authority')), Chip(label: LocalizedText('Verified Academic')),
          Chip(label: LocalizedText('Verified PhD Scholar')), Chip(label: LocalizedText('Student Scholar')),
        ]),
        SizedBox(height: 8),
        LocalizedText('Free application eligibility: Vice Chancellor, Pro Vice Chancellor, Director, Registrar और HOD. Professor/Teacher, PhD Scholar तथा Student Scholar के लिए subscription eligibility आवश्यक होगी. Subscription से badge automatic नहीं मिलेगा.', style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.4)),
        Divider(height: 28),
        LocalizedText('Apply for Verification', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 17)),
        SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: role, isExpanded: true, decoration: InputDecoration(labelText: tr('Current Designation / Category')),
          items: roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (v) => setState(() => role = v ?? roles.first),
        ),
        SizedBox(height: 10),
        _field(name, 'Full Name'), _field(institution, 'University / College / Institution'),
        _field(department, 'Department'), _field(qualification, 'Highest Qualification'),
        _field(experience, 'Teaching / Research Experience'),
        _field(email, 'Official Email', keyboard: TextInputType.emailAddress),
        if (!authorityRole)
          SwitchListTile(
            contentPadding: EdgeInsets.zero, value: subscriptionEligible,
            onChanged: null,
            title: LocalizedText('Subscription eligibility'),
            subtitle: LocalizedText('Subscription verification backend उपलब्ध होने पर जाँची जाएगी।'),
          ),
        OutlinedButton.icon(
          onPressed: () async {
            final c = TextEditingController(text: documentName);
            final v = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
              title: LocalizedText('Document Details'),
              content: TextField(controller: c, decoration: InputDecoration(labelText: tr('Document filename / type'), hintText: tr('ID Card / Appointment Letter / Certificate'))),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: LocalizedText('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: LocalizedText('Save'))],
            ));
            if (v != null && v.isNotEmpty) setState(() => documentName = v);
          },
          icon: const Icon(Icons.attach_file), label: Text(documentName.isEmpty ? 'Add ID Card / Appointment Letter / Certificate' : documentName),
        ),
        SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: navy),
          onPressed: submit, icon: const Icon(Icons.verified_user_outlined),
          label: LocalizedText('Submit Verification Application'),
        )),
        SizedBox(height: 22),
        LocalizedText('My Applications', style: TextStyle(color: navy, fontSize: 16, fontWeight: FontWeight.bold)),
        if (apps.isEmpty) Padding(padding: EdgeInsets.only(top: 8), child: LocalizedText('अभी कोई आवेदन नहीं है।')),
        ...apps.map((a) => Card(child: ListTile(
          leading: Icon(Icons.verified_user, color: VerifiedBadgeStyle.color(a.badgeType)),
          title: LocalizedText('${a.designation} • ${a.name}'),
          subtitle: LocalizedText('${a.id}\n${a.status}${a.adminNote.isEmpty ? '' : '\n${a.adminNote}'}'),
          isThreeLine: true,
        ))),
        SizedBox(height: 10),
        LocalizedText('Status flow: Not Applied → Application Submitted → Under Review → More Information Required → Approved / Rejected.', style: TextStyle(fontSize: 11, color: Colors.black54)),
        LocalizedText('Verification applications are temporarily unavailable until secure document upload, subscription validation and admin review are connected.', style: TextStyle(fontSize: 11, color: Colors.black54)),
      ]),
    );
  }
  Widget _field(TextEditingController c, String label, {TextInputType keyboard = TextInputType.text}) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(
        controller: c, keyboardType: keyboard,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ));
}
class VerificationAdminScreen extends StatefulWidget {
  const VerificationAdminScreen({super.key});
  @override State<VerificationAdminScreen> createState() => _VerificationAdminScreenState();
}
class _VerificationAdminScreenState extends State<VerificationAdminScreen> {
  void update(VerificationApplication a, String status) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Verification admin backend is not connected; no status was changed.')),
    );
  }
  @override
  Widget build(BuildContext context) {
    final apps = VerificationDemoStore.instance.applications;
    return Scaffold(
      appBar: AppBar(title: LocalizedText('Verification Admin Dashboard')),
      body: apps.isEmpty
          ? Center(child: LocalizedText('अभी कोई verification application नहीं है।'))
          : ListView.builder(
              padding: const EdgeInsets.all(12), itemCount: apps.length,
              itemBuilder: (context, index) {
                final a = apps[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Expanded(child: Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, color: navy, fontSize: 16))), Chip(label: Text(a.status))]),
                      LocalizedText('${a.designation} • ${a.institution}'),
                      LocalizedText('Department: ${a.department}'),
                      LocalizedText('Qualification: ${a.qualification} • Experience: ${a.experience}'),
                      LocalizedText('Official Email: ${a.email}'),
                      LocalizedText('Document: ${a.documentName}'),
                      LocalizedText('Application ID: ${a.id}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      SizedBox(height: 8),
                      Wrap(spacing: 7, runSpacing: 6, children: [
                        OutlinedButton(onPressed: () => update(a, 'Under Review'), child: LocalizedText('Under Review')),
                        OutlinedButton(onPressed: () => update(a, 'More Information Required'), child: LocalizedText('Request Info')),
                        FilledButton(onPressed: () => update(a, 'Approved'), child: LocalizedText('Approve & Issue Badge')),
                        TextButton(onPressed: () => update(a, 'Rejected'), child: LocalizedText('Reject')),
                      ]),
                      LocalizedText('Approval is a demo state only. Real identity/document verification is not performed.', style: TextStyle(fontSize: 10, color: Colors.black54)),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}

// V30.0.1: Settings destinations referenced by SettingsScreen.
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});
  @override State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  // Defaults keep the first-time experience open and usable.
  final Map<String, dynamic> _values = {
    'profile_visibility': 'public',
    'photo_visibility': 'public',
    'professional_details_visibility': 'public',
    'education_visibility': 'public',
    'contact_visibility': 'private',
    'connections_visibility': 'public',
    'followers_visibility': 'public',
    'online_status': false,
    'last_seen': false,
    'default_post_audience': 'public',
    'allow_connection_requests': 'everyone',
    'allow_follow': true,
    'allow_messages': 'connections',
    'allow_comments': 'everyone',
    'allow_post_sharing': true,
    'allow_tagging': true,
    'allow_mentions': true,
    'show_like_activity': true,
    'show_comment_activity': true,
    'show_connection_activity': true,
    'show_profile_visits': false,
    'notify_likes': true,
    'notify_comments': true,
    'notify_replies': true,
    'notify_connections': true,
    'notify_messages': true,
    'notify_profile_visits': true,
    'notify_jobs': true,
    'notify_events': true,
    'notify_platform_updates': true,
  };
  bool _loading = true;
  bool _saving = false;
  String _section = 'profile';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final id = Supabase.instance.client.auth.currentUser!.id;
      final row = await Supabase.instance.client.from('user_privacy_settings')
          .select('settings').eq('user_id', id).maybeSingle();
      final saved = row?['settings'];
      if (saved is Map) _values.addAll(Map<String, dynamic>.from(saved));
    } catch (_) {
      // Defaults remain available if the SQL migration has not been run yet.
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _save() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy settings save करने के लिए login और Supabase connection जरूरी है।')));
      return;
    }
    setState(() => _saving = true);
    try {
      final id = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client.from('user_privacy_settings').upsert({
        'user_id': id, 'settings': _values,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy settings saved.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save नहीं हुआ। Supabase SQL migration चलाएँ: $e')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Widget _choice(String key, String title, String subtitle, List<String> options) {
    final current = (_values[key] ?? options.first).toString();
    return ListTile(
      contentPadding: EdgeInsets.zero, title: LocalizedText(title),
      subtitle: LocalizedText(subtitle),
      trailing: DropdownButton<String>(
        value: options.contains(current) ? current : options.first,
        items: options.map((v) => DropdownMenuItem(value: v, child: Text(v == 'public' ? 'Public' : v == 'connections' ? 'Connections' : v == 'private' ? 'Only me' : v == 'everyone' ? 'Everyone' : v == 'nobody' ? 'Nobody' : v))).toList(),
        onChanged: (v) { if (v != null) setState(() => _values[key] = v); },
      ),
    );
  }

  Widget _toggle(String key, String title, String subtitle) => SwitchListTile(
    contentPadding: EdgeInsets.zero, title: LocalizedText(title),
    subtitle: LocalizedText(subtitle), value: _values[key] == true,
    onChanged: (v) => setState(() => _values[key] = v),
  );

  Widget _sectionButton(String id, String title, IconData icon) => ListTile(
    selected: _section == id, leading: Icon(icon, color: navy),
    title: LocalizedText(title), trailing: const Icon(Icons.chevron_right),
    onTap: () => setState(() => _section = id),
  );

  @override Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(title: const LocalizedText('Privacy & Account Control')), body: const Center(child: CircularProgressIndicator()));
    Widget content;
    if (_section == 'profile') {
      content = Column(children: [
        _choice('profile_visibility', 'Profile visibility', 'Who can view your profile?', ['public','connections','private']),
        _choice('photo_visibility', 'Profile photo', 'Who can see your profile photo?', ['public','connections','private']),
        _choice('professional_details_visibility', 'Professional details', 'Visibility of your professional information.', ['public','connections','private']),
        _choice('education_visibility', 'Education details', 'Visibility of your education information.', ['public','connections','private']),
        _choice('contact_visibility', 'Contact details', 'Keep contact details private by default.', ['public','connections','private']),
        _choice('connections_visibility', 'Connections list', 'Who can see your connections?', ['public','connections','private']),
        _choice('followers_visibility', 'Followers list', 'Who can see your followers?', ['public','connections','private']),
        _toggle('online_status', 'Online status', 'Show when you are online.'),
        _toggle('last_seen', 'Last seen', 'Show your last active time.'),
      ]);
    } else if (_section == 'posts') {
      content = Column(children: [
        _choice('default_post_audience', 'Default post audience', 'Preselected audience for new posts.', ['public','connections','private']),
        _choice('allow_comments', 'Who can comment?', 'Choose who may comment on your posts.', ['everyone','connections','nobody']),
        _toggle('allow_post_sharing', 'Allow post sharing', 'Let members share your public posts.'),
        _toggle('allow_tagging', 'Allow tagging', 'Let members tag you in posts.'),
        _toggle('allow_mentions', 'Allow mentions', 'Let members mention you.'),
        _toggle('show_like_activity', 'Show Like activity', 'Allow others to see your like activity.'),
        _toggle('show_comment_activity', 'Show Comment activity', 'Allow others to see your comment activity.'),
        _toggle('show_connection_activity', 'Show connection activity', 'Show your new connection activity.'),
        _toggle('show_profile_visits', 'Show profile visits', 'Allow profile visit activity to be visible.'),
      ]);
    } else if (_section == 'connections') {
      content = Column(children: [
        _choice('allow_connection_requests', 'Connection requests', 'Who can send you a connection request?', ['everyone','connections','nobody']),
        _toggle('allow_follow', 'Allow followers', 'Let members follow your profile.'),
        _choice('allow_messages', 'Who can message you?', 'Messages from non-connections remain restricted by app security.', ['connections','nobody']),
      ]);
    } else {
      content = Column(children: [
        for (final item in [
          ['notify_likes','Likes','Notifications when someone likes your post.'],
          ['notify_comments','Comments','Notifications for new comments.'],
          ['notify_replies','Replies','Notifications for comment replies.'],
          ['notify_connections','Connections','Connection requests and accepted requests.'],
          ['notify_messages','Messages','New chat messages.'],
          ['notify_profile_visits','Profile visits','Notifications about profile visits.'],
          ['notify_jobs','Jobs','Job and application updates.'],
          ['notify_events','Events','Event and registration updates.'],
          ['notify_platform_updates','Platform updates','Important app announcements.'],
        ]) _toggle(item[0], item[1], item[2]),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: const LocalizedText('Privacy & Account Control')),
      body: Column(children: [
        SizedBox(height: 6, child: _saving ? const LinearProgressIndicator() : const SizedBox.shrink()),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 18), children: [
          Card(child: Column(children: [
            _sectionButton('profile','Profile Visibility',Icons.visibility_outlined),
            _sectionButton('posts','Posts & Activity',Icons.article_outlined),
            _sectionButton('connections','Connections & Messages',Icons.people_outline),
            _sectionButton('notifications','Notification Preferences',Icons.notifications_none),
          ])),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: content)),
          const SizedBox(height: 12),
          const LocalizedText('Saved preferences are account-level choices. App security rules, accepted-connection chat restrictions and server permissions cannot be disabled from here.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: navy),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: LocalizedText(_saving ? 'Saving...' : 'Save Privacy Settings'),
          )),
        ])),
      ]),
    );
  }
}

class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({super.key});
  @override State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}
class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  final emailController = TextEditingController();
  bool sending = false;
  @override void initState() { super.initState(); emailController.text = SupabaseConfig.isConfigured ? (Supabase.instance.client.auth.currentUser?.email ?? '') : ''; }
  @override void dispose() { emailController.dispose(); super.dispose(); }
  Future<void> _sendReset() async {
    final email = emailController.text.trim();
    if (email.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter your account email.'))); return; }
    if (!SupabaseConfig.isConfigured) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset requires a Supabase connection.'))); return; }
    setState(() => sending = true);
    try { await SupabaseAuthService.instance.sendPasswordReset(email); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent. Check your inbox.'))); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not send reset email: $e'))); }
    finally { if (mounted) setState(() => sending = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Password & Security')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const LocalizedText('Reset your account password using a secure email link.'),
      const SizedBox(height: 16),
      TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Account email', border: OutlineInputBorder())),
      const SizedBox(height: 16),
      FilledButton(onPressed: sending ? null : _sendReset, child: sending ? const CircularProgressIndicator() : const LocalizedText('Send password reset email')),
    ]),
  );
}


class BlockedUsersSettingsScreen extends StatefulWidget {
  const BlockedUsersSettingsScreen({super.key});
  @override State<BlockedUsersSettingsScreen> createState() => _BlockedUsersSettingsScreenState();
}

class _BlockedUsersSettingsScreenState extends State<BlockedUsersSettingsScreen> {
  bool _loading = true;
  bool _busy = false;
  List<Map<String, dynamic>> _blocked = [];

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final client = Supabase.instance.client;
      final uid = client.auth.currentUser!.id;
      final rows = await client.from('user_blocks').select('blocked_id')
          .eq('blocker_id', uid).order('created_at', ascending: false);
      final ids = rows.map((r) => r['blocked_id'].toString()).toList();
      final profiles = ids.isEmpty ? <dynamic>[] : await client.from('profiles')
          .select('user_id,full_name,avatar_url').inFilter('user_id', ids);
      final byId = <String, Map<String, dynamic>>{};
      for (final row in profiles) { byId[row['user_id'].toString()] = Map<String, dynamic>.from(row); }
      if (!mounted) return;
      setState(() => _blocked = ids.map((id) => <String, dynamic>{
        'user_id': id, 'full_name': byId[id]?['full_name'] ?? 'Member',
        'avatar_url': byId[id]?['avatar_url'],
      }).toList());
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Blocked users load नहीं हुए: $e')));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _unblock(String id, String name) async {
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Unblock member?'), content: Text('$name को unblock करना चाहते हैं?'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unblock'))],
    ));
    if (confirm != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final uid = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client.from('user_blocks').delete()
          .eq('blocker_id', uid).eq('blocked_id', id);
      if (mounted) setState(() => _blocked.removeWhere((r) => r['user_id'] == id));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unblock नहीं हुआ: $e')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Blocked Members')),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _blocked.isEmpty
      ? const Center(child: LocalizedText('You have not blocked anyone.'))
      : ListView.separated(padding: const EdgeInsets.all(12), itemCount: _blocked.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final row = _blocked[index];
            final name = row['full_name'].toString();
            final avatar = row['avatar_url']?.toString() ?? '';
            return ListTile(
              leading: CircleAvatar(backgroundImage: avatar.isNotEmpty ? CachedNetworkImageProvider(avatar) : null,
                child: avatar.isEmpty ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?') : null),
              title: Text(name), subtitle: const LocalizedText('Blocked member'),
              trailing: TextButton(onPressed: _busy ? null : () => _unblock(row['user_id'].toString(), name), child: const Text('Unblock')),
            );
          }),
  );
}

class CoAdminManagementScreen extends StatefulWidget {
  const CoAdminManagementScreen({super.key});
  @override State<CoAdminManagementScreen> createState() => _CoAdminManagementScreenState();
}
class _CoAdminManagementScreenState extends State<CoAdminManagementScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  String _message = '';
  @override void dispose() { _email.dispose(); super.dispose(); }
  Future<void> _change(bool grant) async {
    final email = _email.text.trim().toLowerCase();
    if (!email.contains('@')) { setState(() => _message = 'सही email address लिखें।'); return; }
    setState(() { _busy = true; _message = ''; });
    try {
      final result = await Supabase.instance.client.rpc(grant ? 'grant_app_admin_by_email' : 'revoke_app_admin_by_email', params: {'p_email': email});
      setState(() => _message = result?.toString() ?? 'Request complete.');
    } catch (e) { setState(() => _message = 'कार्य पूरा नहीं हुआ: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Co-Admin Management')),
    body: FutureBuilder<bool>(future: AdminAccessService.isAdmin(), builder: (context, snap) {
      if (snap.data != true) return const Center(child: Text('यह सुविधा केवल अधिकृत Admin के लिए है।'));
      return ListView(padding: const EdgeInsets.all(18), children: [
        const Text('जिस व्यक्ति का account इस email से बना है, उसे co-admin access दिया जा सकता है। पहले उसे app में account बनाना होगा।', style: TextStyle(color: navy)),
        const SizedBox(height: 16), TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Co-Admin Gmail / Email', border: OutlineInputBorder())),
        const SizedBox(height: 12), Row(children: [Expanded(child: FilledButton(onPressed: _busy ? null : () => _change(true), child: const Text('Make Co-Admin'))), const SizedBox(width: 10), Expanded(child: OutlinedButton(onPressed: _busy ? null : () => _change(false), child: const Text('Remove Admin')))]),
        if (_busy) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
        if (_message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message)),
      ]);
    }),
  );
}



class AccountLifecycleScreen extends StatefulWidget {
  const AccountLifecycleScreen({super.key});
  @override State<AccountLifecycleScreen> createState() => _AccountLifecycleScreenState();
}

class _AccountLifecycleScreenState extends State<AccountLifecycleScreen> {
  bool _busy = false;

  Future<void> _run(String action) async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in first.')));
      return;
    }
    final deleting = action == 'delete';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(deleting ? 'Permanently delete account?' : 'Deactivate account?'),
        content: Text(deleting
          ? 'This permanently deletes your authentication account. Related data is deleted only where database foreign keys are configured with ON DELETE CASCADE. This cannot be undone.'
          : 'Your account will be blocked from signing in. Contact support to request reactivation.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(deleting ? 'Delete permanently' : 'Deactivate')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'account-control', body: {'action': action},
      );
      if (response.status < 200 || response.status >= 300) {
        throw Exception(response.data?.toString() ?? 'Request failed (${response.status})');
      }
      if (deleting || action == 'deactivate') {
        await Supabase.instance.client.auth.signOut();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LanguageScreen()), (route) => false,
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account action failed: $e')),
      );
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Account Management')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const LocalizedText('Manage the status of your account.', style: TextStyle(fontSize: 15)),
      const SizedBox(height: 16),
      Card(child: ListTile(
        leading: const Icon(Icons.pause_circle_outline, color: Colors.orange),
        title: const LocalizedText('Deactivate account'),
        subtitle: const LocalizedText('Temporarily block sign-in. Reactivation requires support.'),
        onTap: _busy ? null : () => _run('deactivate'),
      )),
      Card(child: ListTile(
        leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
        title: const LocalizedText('Permanently delete account'),
        subtitle: const LocalizedText('Delete your Supabase authentication account. This action cannot be undone.'),
        onTap: _busy ? null : () => _run('delete'),
      )),
      if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      const SizedBox(height: 10),
      const LocalizedText('Before permanent deletion, download any information you want to keep. Some related records may remain if their tables do not use cascading foreign keys.', style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  String get language => appLanguage.value;
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LocalizedText(text)));
  Future<void> _logout() async {
    if (!SupabaseConfig.isConfigured || Supabase.instance.client.auth.currentUser == null) {
      _message('आप पहले से लॉगआउट हैं।'); return;
    }
    try { await SupabaseAuthService.instance.signOut(); if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LanguageScreen()), (route) => false); }
    catch (e) { _message('Logout error: $e'); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Settings | सेटिंग्स', style: TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(15), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(16)), child: const Row(children: [CircleAvatar(backgroundColor: gold, child: Icon(Icons.settings, color: navy, size: 28)), SizedBox(width: 12), Expanded(child: Text('Account & App Settings', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)))])),
      const SizedBox(height: 16),
      const LocalizedText('App Preferences', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.language, color: navy), title: const LocalizedText('App Language'), subtitle: Text(language), trailing: const Icon(Icons.chevron_right), onTap: () async {
        final choice = await showDialog<String>(context: context, builder: (ctx) => SimpleDialog(title: const LocalizedText('Choose Language'), children: ['हिन्दी', 'English', 'संस्कृतम्'].map((v) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, v), child: Text(v))).toList()));
        if (choice != null) { appLanguage.value = choice; final prefs = await SharedPreferences.getInstance(); await prefs.setString('app_language', choice); if (mounted) setState(() {}); }
      }),
      const Divider(),
      const LocalizedText('Account & Security', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.privacy_tip_outlined, color: navy), title: const LocalizedText('Privacy & Account Control'), subtitle: const LocalizedText('Profile, posts, connections and notifications'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_outline, color: navy), title: const LocalizedText('Password & Security'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSecurityScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.block_outlined, color: navy), title: const LocalizedText('Blocked Members'), subtitle: const LocalizedText('View or unblock members'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlockedUsersSettingsScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.manage_accounts_outlined, color: navy), title: const LocalizedText('Account Management'), subtitle: const LocalizedText('Deactivate or permanently delete account'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountLifecycleScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.help_outline, color: navy), title: const LocalizedText('Help Center'), subtitle: const LocalizedText('सहायता अनुरोध और टिकट'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen()))),
      FutureBuilder<bool>(future: AdminAccessService.isAdmin(), builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Column(children: [
          const Divider(), const Align(alignment: Alignment.centerLeft, child: Text('Administration', style: TextStyle(color: navy, fontWeight: FontWeight.bold, fontSize: 15))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.admin_panel_settings_outlined, color: navy), title: const LocalizedText('Admin Support Dashboard'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSupportDashboardScreen()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.campaign, color: navy), title: const LocalizedText('Official Communication Admin'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OfficialCommunicationAdminScreen()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.manage_accounts_outlined, color: navy), title: const Text('Co-Admin Management'), subtitle: const Text('Email से admin access दें या हटाएँ'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CoAdminManagementScreen()))),
        ]);
      }),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _logout, icon: const Icon(Icons.logout), label: const LocalizedText('Logout'))),
      const SizedBox(height: 18),
      const Center(child: Text('Sanskrit Professional Network • Version 1.0', style: TextStyle(fontSize: 11, color: Colors.black45))),
    ]),
  );
}
