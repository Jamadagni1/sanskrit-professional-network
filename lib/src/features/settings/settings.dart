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
  bool profileVisible = true;
  bool activityVisible = true;
  bool allowMessages = true;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const LocalizedText('Privacy & Security')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const LocalizedText('Manage how other members can see and contact you.'),
      SwitchListTile(title: const LocalizedText('Public Profile'), subtitle: const LocalizedText('Allow members to view your profile'), value: profileVisible, onChanged: null),
      SwitchListTile(title: const LocalizedText('Show Activity'), subtitle: const LocalizedText('Show your recent activity'), value: activityVisible, onChanged: null),
      SwitchListTile(title: const LocalizedText('Allow Messages'), subtitle: const LocalizedText('Allow other members to message you'), value: allowMessages, onChanged: null),
      const Padding(padding: EdgeInsets.only(top: 12), child: LocalizedText('Privacy settings will be enabled after their Supabase profile fields and server-side policies are connected.')),
    ]),
  );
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
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.lock_outline, color: navy), title: const LocalizedText('Password & Security'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordSecurityScreen()))),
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
