part of '../../../main.dart';

class DemoJob {
  String title, organization, location, type, salary, description;
  final String? id, ownerId;
  final String? mediaUrl, mediaType;
  String? applicationId;
  String applicationStatus;
  int applicants;
  bool applied;
  bool saved;
  final bool isBackend;
  DemoJob(
    this.title,
    this.organization,
    this.location,
    this.type,
    this.salary,
    this.description, {
    this.id,
    this.ownerId,
    this.mediaUrl,
    this.mediaType,
    this.applicationId,
    this.applicationStatus = 'submitted',
    this.applicants = 0,
    this.applied = false,
    this.saved = false,
    this.isBackend = false,
  });
}

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});
  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _typeFilter = 'सभी';
  bool _loadingJobs = false;
  String? _jobsError;
  final List<DemoJob> jobs = <DemoJob>[];

  SupabaseClient? get _client {
    try {
      if (!SupabaseConfig.isConfigured) return null;
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  User? get _user => _client?.auth.currentUser;

  @override
  void initState() {
    super.initState();
    _loadSupabaseJobs();
  }

  Future<void> _loadSupabaseJobs() async {
    final client = _client;
    final user = _user;
    if (client == null || user == null) return;
    setState(() {
      _loadingJobs = true;
      _jobsError = null;
    });
    try {
      final publicRows = await client
          .from('jobs')
          .select(
            'id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status',
          )
          .eq('status', 'open')
          .order('created_at', ascending: false);

      final ownRows = await client
          .from('jobs')
          .select(
            'id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status',
          )
          .eq('owner_id', user.id)
          .order('created_at', ascending: false);

      final byId = <String, Map<String, dynamic>>{};
      for (final row in [...publicRows, ...ownRows]) {
        byId[row['id'].toString()] = Map<String, dynamic>.from(row);
      }

      final applicationRows = await client
          .from('job_applications')
          .select('id,job_id,status')
          .eq('applicant_id', user.id);
      final applications = <String, Map<String, dynamic>>{};
      for (final row in applicationRows) {
        applications[row['job_id'].toString()] = Map<String, dynamic>.from(row);
      }

      final loaded = <DemoJob>[];
      for (final row in byId.values) {
        final jobId = row['id'].toString();
        final application = applications[jobId];
        loaded.add(
          DemoJob(
            (row['title'] ?? '').toString(),
            (row['institution'] ?? '').toString(),
            (row['location'] ?? '').toString(),
            (row['employment_type'] ?? 'Full-time').toString(),
            'वेतन चर्चा योग्य',
            (row['description'] ?? '').toString(),
            id: jobId,
            ownerId: row['owner_id']?.toString(),
            mediaUrl: row['media_url']?.toString(),
            mediaType: row['media_type']?.toString(),
            applicationId: application?['id']?.toString(),
            applicationStatus: (application?['status'] ?? 'submitted').toString(),
            applied: application != null && application['status'] != 'withdrawn',
            isBackend: true,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        jobs.removeWhere((job) => job.isBackend);
        jobs.insertAll(0, loaded);
      });
    } catch (e) {
      if (mounted) setState(() => _jobsError = 'Jobs load nahi ho sake: $e');
    } finally {
      if (mounted) setState(() => _loadingJobs = false);
    }
  }

  List<DemoJob> get _filteredJobs {
    final q = _searchController.text.trim().toLowerCase();
    final visibleJobs =
        _user != null ? jobs.where((job) => job.isBackend).toList() : jobs;
    return visibleJobs.where((job) {
      final matchesText = q.isEmpty ||
          '${job.title} ${job.organization} ${job.location} ${job.description} ${job.type}'
              .toLowerCase()
              .contains(q);
      final matchesType = _typeFilter == 'सभी' || job.type == _typeFilter;
      return matchesText && matchesType;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCollection({required bool saved, bool owned = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobCollectionScreen(
          title: owned
              ? 'My Posted Jobs'
              : (saved
                  ? 'Saved Jobs | सुरक्षित नौकरियाँ'
                  : 'My Applications | मेरे आवेदन'),
          jobs: jobs,
          showSaved: saved,
          showOwned: owned,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Future<void> _editJob(DemoJob job) async {
    final client = _client;
    final user = _user;
    if (!job.isBackend || job.id == null || client == null || user == null) {
      return;
    }
    if (job.ownerId != user.id) return;

    final title = TextEditingController(text: job.title);
    final organization = TextEditingController(text: job.organization);
    final location = TextEditingController(text: job.location);
    final description = TextEditingController(text: job.description);
    String type =
        ['Full-time', 'Part-time', 'Research', 'Freelance', 'Contract']
                .contains(job.type)
            ? job.type
            : 'Full-time';

    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            20,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Edit Job',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: InputDecoration(labelText: tr('Job title')),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: organization,
                  decoration: InputDecoration(labelText: tr('Organization')),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: location,
                  decoration: InputDecoration(labelText: tr('Location')),
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: InputDecoration(labelText: tr('Employment type')),
                  items: [
                    'Full-time',
                    'Part-time',
                    'Research',
                    'Freelance',
                    'Contract',
                  ]
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => type = v);
                  },
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: description,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: tr('Job description')),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: navy),
                    onPressed: () async {
                      if (title.text.trim().isEmpty ||
                          organization.text.trim().isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Job title aur organization zaroori hain.',
                            ),
                          ),
                        );
                        return;
                      }
                      try {
                        await client
                            .from('jobs')
                            .update({
                              'title': title.text.trim(),
                              'institution': organization.text.trim(),
                              'location': location.text.trim(),
                              'employment_type': type,
                              'description': description.text.trim(),
                            })
                            .eq('id', job.id!)
                            .eq('owner_id', user.id);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Job update nahi hui: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final updatedTitle = title.text.trim();
    final updatedOrg = organization.text.trim();
    final updatedLoc = location.text.trim();
    final updatedDesc = description.text.trim();
    title.dispose();
    organization.dispose();
    location.dispose();
    description.dispose();

    if (save == true && mounted) {
      setState(() {
        job.title = updatedTitle;
        job.organization = updatedOrg;
        job.location = updatedLoc;
        job.type = type;
        job.description = updatedDesc;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job updated successfully.')),
      );
    }
  }

  Future<bool> _deleteJob(DemoJob job) async {
    final client = _client;
    final user = _user;
    if (!job.isBackend || job.id == null || client == null || user == null) {
      return false;
    }
    if (job.ownerId != user.id) return false;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('Delete job?'),
        content: const Text(
          'यह नौकरी स्थायी रूप से हट जाएगी। क्या आप इसे हटाना चाहते हैं?',
        ),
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
    if (confirm != true || !mounted) return false;
    try {
      await client
          .from('jobs')
          .delete()
          .eq('id', job.id!)
          .eq('owner_id', user.id);
      if (!mounted) return false;
      setState(() => jobs.removeWhere((item) => item.id == job.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Job deleted.')));
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Job delete nahi hui: $e')));
      }
      return false;
    }
  }

  Future<void> _postJob() async {
    final title = TextEditingController();
    final org = TextEditingController();
    final desc = TextEditingController();
    final location = TextEditingController(text: 'भारत / Remote');
    XFile? jobMedia;
    String jobMediaType = '';
    String type = 'Full-time';
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            20,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LocalizedText(
                  'Post a Job',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: InputDecoration(labelText: tr('Job title')),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: org,
                  decoration: InputDecoration(labelText: tr('Organization')),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: location,
                  decoration: InputDecoration(labelText: tr('Location')),
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: InputDecoration(labelText: tr('Employment type')),
                  items: [
                    'Full-time',
                    'Part-time',
                    'Research',
                    'Freelance',
                    'Contract',
                  ]
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => type = v);
                  },
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: desc,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr('Job description (YouTube link भी लिख सकते हैं)'),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final f = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 70,
                          maxWidth: 1080,
                        );
                        if (f != null) {
                          setSheetState(() {
                            jobMedia = f;
                            jobMediaType = 'image';
                          });
                        }
                      },
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Add Photo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final r = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'doc', 'docx'],
                          withData: false,
                        );
                        if (r != null && r.files.single.path != null) {
                          setSheetState(() {
                            jobMedia = XFile(
                              r.files.single.path!,
                              name: r.files.single.name,
                            );
                            jobMediaType = 'document';
                          });
                        }
                      },
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Document'),
                    ),
                  ],
                ),
                if (jobMedia != null)
                  Row(
                    children: [
                      const Icon(Icons.attachment, color: blue),
                      Expanded(
                        child: Text(
                          jobMedia!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: () => setSheetState(() {
                          jobMedia = null;
                          jobMediaType = '';
                        }),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                const SizedBox(height: 13),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: navy),
                    onPressed: () async {
                      if (title.text.trim().isEmpty ||
                          org.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Job title aur organization zaroori hain.',
                            ),
                          ),
                        );
                        return;
                      }
                      final client = _client;
                      final user = _user;
                      try {
                        if (client != null && user != null) {
                          String? uploadedMediaUrl;
                          if (jobMedia != null) {
                            final ext =
                                jobMedia!.name.split('.').last.toLowerCase();
                            final mediaFile = io.File(jobMedia!.path);
                            if (await mediaFile.length() > 20 * 1024 * 1024) {
                              throw Exception(
                                'Attachment 20 MB se chhota hona chahiye.',
                              );
                            }
                            final safeName = jobMedia!.name
                                .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
                            final mediaPath =
                                '${user.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
                            await client.storage.from('job-media').upload(
                                  mediaPath,
                                  mediaFile,
                                  fileOptions: FileOptions(
                                    contentType: jobMediaType == 'image'
                                        ? (ext == 'jpg' || ext == 'jpeg'
                                            ? 'image/jpeg'
                                            : 'image/$ext')
                                        : (ext == 'doc'
                                            ? 'application/msword'
                                            : (ext == 'docx'
                                                ? 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
                                                : 'application/pdf')),
                                    upsert: false,
                                  ),
                                );
                            uploadedMediaUrl = mediaPath;
                          }
                          final row = await client
                              .from('jobs')
                              .insert({
                                'owner_id': user.id,
                                'title': title.text.trim(),
                                'institution': org.text.trim(),
                                'location': location.text.trim(),
                                'employment_type': type,
                                'description': desc.text.trim(),
                                'media_url': uploadedMediaUrl,
                                'media_type':
                                    jobMediaType.isEmpty ? null : jobMediaType,
                              })
                              .select(
                                'id,owner_id,title,institution,location,employment_type,description,media_url,media_type,status',
                              )
                              .single();
                          final job = DemoJob(
                            row['title'].toString(),
                            row['institution'].toString(),
                            row['location'].toString(),
                            row['employment_type'].toString(),
                            'वेतन चर्चा योग्य',
                            row['description'].toString(),
                            id: row['id'].toString(),
                            ownerId: user.id,
                            mediaUrl: row['media_url']?.toString(),
                            mediaType: row['media_type']?.toString(),
                            isBackend: true,
                          );
                          if (mounted) setState(() => jobs.insert(0, job));
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Job successfully publish ho gayi.'),
                              ),
                            );
                          }
                        } else {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Job publish करने के लिए login और Supabase connection आवश्यक है।',
                                ),
                              ),
                            );
                          }
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Job post nahi hui: $e')),
                          );
                        }
                      }
                    },
                    child: const LocalizedText('Publish Job'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    title.dispose();
    org.dispose();
    desc.dispose();
    location.dispose();
  }

  Future<void> _apply(DemoJob job) async {
    final client = _client;
    final user = _user;
    if (job.applied) {
      final withdraw = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const LocalizedText('आवेदन वापस लें?'),
          content: const LocalizedText(
            'क्या आप इस नौकरी से अपना आवेदन वापस लेना चाहते हैं?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const LocalizedText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const LocalizedText('Withdraw application'),
            ),
          ],
        ),
      );
      if (withdraw != true || !mounted) return;
      try {
        if (job.isBackend &&
            client != null &&
            user != null &&
            job.applicationId != null) {
          await client
              .from('job_applications')
              .delete()
              .eq('id', job.applicationId!)
              .eq('applicant_id', user.id);
        }
        setState(() {
          job.applied = false;
          job.applicationId = null;
          job.applicants = (job.applicants - 1).clamp(0, 1 << 30).toInt();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: LocalizedText('आवेदन वापस ले लिया गया।')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Application withdraw nahi hua: $e')),
        );
      }
      return;
    }

    final coverNote = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const LocalizedText('कृपया आवेदन की पुष्टि करें'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LocalizedText('आप इस पद के लिए आवेदन भेजने जा रहे हैं:'),
            const SizedBox(height: 8),
            Text(
              job.title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: navy),
            ),
            Text(job.organization, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 10),
            TextField(
              controller: coverNote,
              maxLines: 3,
              decoration:
                  InputDecoration(labelText: tr('Cover note (optional)')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const LocalizedText('आवेदन की पुष्टि करें'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      try {
        if (job.isBackend && job.id != null && client != null && user != null) {
          final row = await client
              .from('job_applications')
              .insert({
                'job_id': job.id,
                'applicant_id': user.id,
                'cover_note': coverNote.text.trim(),
              })
              .select('id,status')
              .single();
          setState(() {
            job.applied = true;
            job.applicationId = row['id'].toString();
            job.applicationStatus = row['status'].toString();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'वास्तविक आवेदन के लिए login और live Job record आवश्यक है।',
              ),
            ),
          );
          coverNote.dispose();
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application submitted successfully.')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Application submit nahi hua: $e')),
        );
      }
    }
    coverNote.dispose();
  }

  Widget _jobMediaPreview(DemoJob job) {
    final client = _client;
    if (client == null ||
        job.mediaUrl == null ||
        job.mediaUrl!.isEmpty ||
        job.mediaType == 'video') {
      return const SizedBox.shrink();
    }
    final url = client.storage.from('job-media').getPublicUrl(job.mediaUrl!);
    if (job.mediaType == 'image') {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: appCachedNetworkImageProvider(
            url,
            height: 190,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Text('Attachment load nahi hua'),
          ),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.picture_as_pdf, color: navy),
      title: const Text('Job attachment'),
      trailing: const Icon(Icons.open_in_new, size: 18, color: blue),
      onTap: () async {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      },
    );
  }

  void _openJobDetails(DemoJob job) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobDetailScreen(
          job: job,
          onApply: () => _apply(job),
          onEdit: () => _editJob(job),
          onDelete: () => _deleteJob(job),
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Widget _jobCard(DemoJob job) {
    final isOwner = job.isBackend && job.ownerId == _user?.id;
    final ytUrl = extractYouTubeUrl(job.description);
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 11),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: cream,
                  child: Icon(Icons.work_outline, color: navy),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      Text(
                        job.organization,
                        style: const TextStyle(color: Colors.black54),
                      ),
                      if (isOwner)
                        const Text(
                          'Your listing',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.deepOrange,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isOwner)
                  PopupMenuButton<String>(
                    tooltip: 'Manage job',
                    onSelected: (value) {
                      if (value == 'edit') _editJob(job);
                      if (value == 'delete') _deleteJob(job);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit Job')),
                      PopupMenuItem(value: 'delete', child: Text('Delete Job')),
                    ],
                  )
                else
                  IconButton(
                    tooltip: job.saved ? 'Remove saved job' : 'Save job',
                    onPressed: () => setState(() => job.saved = !job.saved),
                    icon: Icon(
                      job.saved ? Icons.bookmark : Icons.bookmark_border,
                      color: job.saved ? blue : Colors.black54,
                    ),
                  ),
                Chip(
                  label: Text(job.type, style: const TextStyle(fontSize: 10)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(job.description, style: const TextStyle(height: 1.35)),
            if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl, compact: true),
            if (job.mediaUrl != null && job.mediaUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _jobMediaPreview(job),
              ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 12,
              runSpacing: 5,
              children: [
                _jobInfo(Icons.location_on_outlined, job.location),
                _jobInfo(Icons.currency_rupee, job.salary),
                if (job.applicants > 0)
                  _jobInfo(Icons.people_outline, '${job.applicants} applicants'),
                if (job.applied)
                  _jobInfo(
                    Icons.assignment_turned_in_outlined,
                    job.applicationStatus,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (!isOwner)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: navy),
                  onPressed: () => _apply(job),
                  icon: Icon(job.applied ? Icons.check : Icons.send),
                  label: LocalizedText(
                    job.applied ? 'Applied • Withdraw' : 'Apply Now',
                  ),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openJobDetails(job),
                icon: const Icon(Icons.open_in_new, size: 17),
                label: const Text('View Details'),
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
            'Jobs',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: tr('Career tools'),
              onSelected: (value) {
                if (value == 'saved') _openCollection(saved: true);
                if (value == 'applications') _openCollection(saved: false);
                if (value == 'posted') {
                  _openCollection(saved: false, owned: true);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'saved',
                  child: ListTile(
                    leading: Icon(Icons.bookmark_outline),
                    title: LocalizedText('Saved Jobs'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'applications',
                  child: ListTile(
                    leading: Icon(Icons.assignment_outlined),
                    title: LocalizedText('My Applications'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'posted',
                  child: ListTile(
                    leading: Icon(Icons.work_outline),
                    title: LocalizedText('My Posted Jobs'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: _postJob,
              icon: const Icon(Icons.add_box_outlined),
              tooltip: tr('Post a Job'),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _loadSupabaseJobs,
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [navy, blue]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      'संस्कृत जगत में अपना अगला अवसर खोजें',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    LocalizedText(
                      'Teaching • Research • Translation • Content • Online Classes',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hint: const LocalizedText('Job, संस्था, स्थान या skill खोजें...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () =>
                              setState(() => _searchController.clear()),
                          icon: const Icon(Icons.close),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    'सभी',
                    'Full-time',
                    'Part-time',
                    'Research',
                    'Freelance',
                    'Contract',
                  ]
                      .map(
                        (type) => Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(type),
                            selected: _typeFilter == type,
                            selectedColor: navy,
                            labelStyle: TextStyle(
                              color: _typeFilter == type ? gold : navy,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _typeFilter = type),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: LocalizedText(
                      'उपलब्ध अवसर',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ),
                  LocalizedText(
                    '${_filteredJobs.length} Jobs',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
              if (_loadingJobs) const LinearProgressIndicator(),
              if (_jobsError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _jobsError!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 8),
              if (_filteredJobs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: LocalizedText(
                      'कोई Job नहीं मिली। Search या filter बदलकर देखें।',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ..._filteredJobs.map(_jobCard),
            ],
          ),
        ),
      );

  Widget _jobInfo(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: blue),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      );
}

class JobDetailScreen extends StatelessWidget {
  final DemoJob job;
  final Future<void> Function() onApply;
  final Future<void> Function()? onEdit;
  final Future<bool> Function()? onDelete;
  const JobDetailScreen({
    super.key,
    required this.job,
    required this.onApply,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    SupabaseClient? client;
    try {
      if (SupabaseConfig.isConfigured) client = Supabase.instance.client;
    } catch (_) {}
    Widget media = const SizedBox.shrink();
    if (client != null &&
        job.mediaUrl != null &&
        job.mediaUrl!.isNotEmpty &&
        job.mediaType != 'video') {
      final url = client.storage.from('job-media').getPublicUrl(job.mediaUrl!);
      if (job.mediaType == 'image') {
        media = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: appCachedNetworkImageProvider(
            url,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Text('Attachment load nahi hua'),
          ),
        );
      } else {
        media = ListTile(
          leading: const Icon(Icons.attach_file),
          title: const Text('Job attachment'),
          onTap: () =>
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        );
      }
    }
    final isOwner =
        job.isBackend && job.ownerId == client?.auth.currentUser?.id;
    final ytUrl = extractYouTubeUrl(job.description);

    return Scaffold(
      appBar: AppBar(
        title: const LocalizedText('Job Details'),
        actions: [
          if (isOwner)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'edit' && onEdit != null) {
                  await onEdit!();
                } else if (value == 'delete' && onDelete != null) {
                  final deleted = await onDelete!();
                  if (deleted && context.mounted) Navigator.pop(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit Job')),
                PopupMenuItem(value: 'delete', child: Text('Delete Job')),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            job.title,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            job.organization,
            style: const TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.location_on_outlined, size: 17),
                label: Text(job.location),
              ),
              Chip(
                avatar: const Icon(Icons.work_outline, size: 17),
                label: Text(job.type),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Job Description',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            job.description.isEmpty
                ? 'No description provided.'
                : job.description,
            style: const TextStyle(height: 1.5),
          ),
          if (ytUrl != null) YouTubeLinkPreviewCard(url: ytUrl),
          if (job.mediaUrl != null &&
              job.mediaUrl!.isNotEmpty &&
              job.mediaType != 'video') ...[
            const SizedBox(height: 16),
            media,
          ],
          const SizedBox(height: 24),
          if (!isOwner)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: navy),
                onPressed: onApply,
                icon: Icon(job.applied ? Icons.check : Icons.send),
                label: LocalizedText(
                  job.applied ? 'Applied • Withdraw' : 'Apply Now',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class JobCollectionScreen extends StatefulWidget {
  final String title;
  final List<DemoJob> jobs;
  final bool showSaved;
  final bool showOwned;
  const JobCollectionScreen({
    super.key,
    required this.title,
    required this.jobs,
    required this.showSaved,
    this.showOwned = false,
  });
  @override
  State<JobCollectionScreen> createState() => _JobCollectionScreenState();
}

class _JobCollectionScreenState extends State<JobCollectionScreen> {
  Widget _jobMediaPreview(DemoJob job) {
    if (job.mediaUrl == null ||
        job.mediaUrl!.isEmpty ||
        job.mediaType == 'video') {
      return const SizedBox.shrink();
    }
    SupabaseClient? client;
    try {
      if (SupabaseConfig.isConfigured) client = Supabase.instance.client;
    } catch (_) {}
    if (client == null) return const SizedBox.shrink();

    final url = client.storage.from('job-media').getPublicUrl(job.mediaUrl!);
    if (job.mediaType == 'image') {
      return GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FullscreenPhotoScreen(url: url)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: appCachedNetworkImageProvider(
            url,
            height: 190,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Text('Attachment load nahi hua'),
          ),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.picture_as_pdf, color: navy),
      title: const Text('Job attachment'),
      onTap: () async {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      },
    );
  }

  Future<void> _editJob(DemoJob job) async {
    if (!job.isBackend || job.id == null) return;
    SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      return;
    }
    final userId = client.auth.currentUser?.id;
    if (userId == null || job.ownerId != userId) return;

    final title = TextEditingController(text: job.title);
    final organization = TextEditingController(text: job.organization);
    final location = TextEditingController(text: job.location);
    final description = TextEditingController(text: job.description);
    String type = job.type;
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            20,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Edit Job',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Job title'),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: organization,
                  decoration: const InputDecoration(labelText: 'Organization'),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration:
                      const InputDecoration(labelText: 'Employment type'),
                  items: [
                    'Full-time',
                    'Part-time',
                    'Research',
                    'Freelance',
                    'Contract',
                  ]
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => type = v);
                  },
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: description,
                  maxLines: 4,
                  decoration:
                      const InputDecoration(labelText: 'Job description'),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      if (title.text.trim().isEmpty ||
                          organization.text.trim().isEmpty) {
                        return;
                      }
                      try {
                        await client
                            .from('jobs')
                            .update({
                              'title': title.text.trim(),
                              'institution': organization.text.trim(),
                              'location': location.text.trim(),
                              'employment_type': type,
                              'description': description.text.trim(),
                            })
                            .eq('id', job.id!)
                            .eq('owner_id', userId);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Job update nahi hui: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final updatedTitle = title.text.trim();
    final updatedOrganization = organization.text.trim();
    final updatedLocation = location.text.trim();
    final updatedDescription = description.text.trim();
    title.dispose();
    organization.dispose();
    location.dispose();
    description.dispose();
    if (save == true && mounted) {
      setState(() {
        job.title = updatedTitle;
        job.organization = updatedOrganization;
        job.location = updatedLocation;
        job.type = type;
        job.description = updatedDescription;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job updated successfully.')),
      );
    }
  }

  Future<void> _deleteJob(DemoJob job) async {
    if (!job.isBackend || job.id == null) return;
    SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      return;
    }
    final userId = client.auth.currentUser?.id;
    if (userId == null || job.ownerId != userId) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete job?'),
        content: const Text(
          'This job listing will be removed. This action cannot be undone.',
        ),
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
    if (confirm != true || !mounted) return;
    try {
      await client
          .from('jobs')
          .delete()
          .eq('id', job.id!)
          .eq('owner_id', userId);
      if (!mounted) return;
      setState(() => widget.jobs.removeWhere((item) => item.id == job.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Job deleted.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Job delete nahi hui: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = (() {
      try {
        return Supabase.instance.client.auth.currentUser?.id;
      } catch (_) {
        return null;
      }
    })();
    final items = widget.jobs.where((job) {
      if (widget.showOwned) {
        return job.ownerId != null && job.ownerId == currentUser;
      }
      return widget.showSaved ? job.saved : job.applied;
    }).toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.showSaved
                          ? Icons.bookmark_border
                          : (widget.showOwned
                              ? Icons.work_outline
                              : Icons.assignment_outlined),
                      size: 58,
                      color: Colors.black26,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.showSaved
                          ? 'अभी कोई Job सुरक्षित नहीं है।'
                          : widget.showOwned
                              ? 'You have not posted any jobs yet.'
                              : 'अभी आपने किसी Job के लिए आवेदन नहीं किया है।',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final job = items[index];
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 11),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: navy,
                                    ),
                                  ),
                                  Text(
                                    job.organization,
                                    style:
                                        const TextStyle(color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.showOwned &&
                                job.isBackend &&
                                job.ownerId == currentUser)
                              PopupMenuButton<String>(
                                tooltip: 'Manage job',
                                onSelected: (value) {
                                  if (value == 'edit') _editJob(job);
                                  if (value == 'delete') _deleteJob(job);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit Job'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete Job'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LocalizedText('${job.location} • ${job.type}'),
                        Text(
                          job.salary,
                          style: const TextStyle(
                            color: blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (job.mediaUrl != null && job.mediaUrl!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _jobMediaPreview(job),
                          ),
                        if (job.isBackend &&
                            !widget.showSaved &&
                            !widget.showOwned)
                          Text(
                            'Application: ${job.applicationStatus}',
                            style: const TextStyle(color: blue),
                          ),
                        if (!widget.showOwned)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () async {
                                if (widget.showSaved) {
                                  setState(() => job.saved = false);
                                } else {
                                  try {
                                    if (job.isBackend &&
                                        job.applicationId != null &&
                                        currentUser != null) {
                                      await Supabase.instance.client
                                          .from('job_applications')
                                          .delete()
                                          .eq('id', job.applicationId!)
                                          .eq('applicant_id', currentUser);
                                    }
                                    setState(() {
                                      job.applied = false;
                                      job.applicationId = null;
                                    });
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Action failed: $e'),
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: Icon(
                                widget.showSaved
                                    ? Icons.bookmark_remove_outlined
                                    : Icons.undo,
                              ),
                              label: Text(
                                widget.showSaved
                                    ? 'Remove saved'
                                    : 'Withdraw application',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

bool _isRealPublicProfileValue(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return false;
  final normalized = value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  const placeholderPhrases = <String>[
    'आपकी university',
    'आपकी यूनिवर्सिटी',
    'आपकी संस्था',
    'आपकी university / institution',
    'your university',
    'your institution',
    'university / institution',
    'अपने बारे में',
    'यहाँ लिखें',
    'यहां लिखें',
    'write about yourself',
    'tell us about yourself',
    'add your',
    'enter your',
    'उदाहरण',
    'demo university',
    'demo certificate',
  ];
  if (placeholderPhrases.any(normalized.contains)) return false;
  if (normalized == 'भारत' && value.length <= 5) return false;
  return true;
}
