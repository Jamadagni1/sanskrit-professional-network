// V34.1 — Profile, navigation, localization and event ownership refinements
import 'dart:async';
import 'dart:typed_data';
import 'dart:io' as io;
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
// V30.0: Profile/network media, events social actions, messaging fixes and persistent Help Center.
// Launcher icon source: assets/sanskrit_network_logo.png (configured in pubspec.yaml).
// Supabase credentials are configured in the project build. Guest-only sample interactions remain local; signed-in features use Supabase.
part 'src/core/app_core.dart';
part 'src/localization/hindi.dart';
part 'src/localization/english.dart';
part 'src/localization/sanskrit.dart';
part 'src/app/app_shell.dart';
part 'src/features/events/events.dart';
part 'src/features/messaging/messaging.dart';
part 'src/features/network/network.dart';
part 'src/features/feed/feed.dart';
part 'src/features/jobs/jobs.dart';
part 'src/features/profile/profile.dart';
part 'src/features/support/support.dart';
part 'src/features/settings/settings.dart';
part 'src/widgets/media_widgets.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
final AppLinks _appLinks = AppLinks();
StreamSubscription<Uri>? _appLinkSubscription;

void _handleIncomingAppLink(Uri uri) {
  if (uri.scheme != 'sanskritnetwork' || uri.host != 'post' || uri.pathSegments.isEmpty) return;
  final postId = uri.pathSegments.first.trim();
  if (postId.isEmpty) return;
  // Let the app finish its splash/login transition before opening the shared post.
  Future<void>.delayed(const Duration(milliseconds: 3200), () {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.push(MaterialPageRoute(builder: (_) => SharedPostScreen(postId: postId)));
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final preferences = await SharedPreferences.getInstance();
    appLanguage.value = preferences.getString('app_language') ?? appLanguage.value;
  } catch (e) {
    debugPrint('Language preference load failed: $e');
  }
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.projectUrl,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }
  runApp(const SanskritNetworkApp());
  try {
    final initialUri = await _appLinks.getInitialLink();
    if (initialUri != null) _handleIncomingAppLink(initialUri);
    _appLinkSubscription = _appLinks.uriLinkStream.listen(_handleIncomingAppLink,
      onError: (Object error) => debugPrint('App link error: $error'));
  } catch (e) {
    debugPrint('App link initialization failed: $e');
  }
}
/// Add the Supabase Project URL and publishable key only at the final connection step.
/// Never put a service_role/secret key in a Flutter app.
