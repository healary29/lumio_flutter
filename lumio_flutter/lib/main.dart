import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'theme.dart';
import 'screens/auth_screen.dart';
import 'screens/feed_screen.dart';
import 'screens/search_screen.dart';
import 'screens/reels_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const LumioApp());
}

class LumioApp extends StatelessWidget {
  const LumioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lumio',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const AuthGate(),
    );
  }
}

// ─── Auth Gate ────────────────────────────────────────────────────────────────
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Map<String, dynamic>? _me;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
    supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session == null) {
        if (mounted) setState(() { _me = null; _loading = false; });
      } else {
        _fetchProfile(session.user.id);
      }
    });
  }

  Future<void> _init() async {
    final session = supabase.auth.currentSession;
    if (session == null) {
      if (mounted) setState(() => _loading = false);
    } else {
      await _fetchProfile(session.user.id);
    }
  }

  Future<void> _fetchProfile(String uid) async {
    try {
      final data = await supabase.from('profiles').select('*').eq('id', uid).single();
      if (mounted) setState(() { _me = data as Map<String, dynamic>; _loading = false; });
    } catch (_) {
      // Profile doesn't exist yet — create from auth metadata
      final user = supabase.auth.currentUser;
      final meta = user?.userMetadata ?? {};
      final newProfile = {
        'id': uid,
        'name': meta['name'] ?? 'New User',
        'username': meta['username'] ?? 'user_${uid.substring(0, 6)}',
        'bio': '',
        'avatar_url': '',
      };
      await supabase.from('profiles').insert(newProfile);
      if (mounted) setState(() { _me = newProfile; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF5F7FF),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Lumio',
                  style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: AppColors.blue,
                      letterSpacing: -1)),
              SizedBox(height: 24),
              CircularProgressIndicator(color: AppColors.blue),
            ],
          ),
        ),
      );
    }

    if (_me == null) return const AuthScreen();

    return MainShell(
      me: _me!,
      onProfileUpdated: (updated) => setState(() => _me = updated),
    );
  }
}

// ─── Main Shell with Bottom Nav ───────────────────────────────────────────────
class MainShell extends StatefulWidget {
  final Map<String, dynamic> me;
  final void Function(Map<String, dynamic>) onProfileUpdated;
  const MainShell({super.key, required this.me, required this.onProfileUpdated});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      _wrapWithNav(FeedScreen(me: widget.me)),
      _wrapWithNav(SearchScreen(me: widget.me)),
      _wrapWithNav(ReelsScreen(me: widget.me)),
      _wrapWithNav(MessagesScreen(me: widget.me)),
      _wrapWithNav(ProfileScreen(me: widget.me)),
    ];

    return Navigator(
      onGenerateRoute: (settings) {
        Widget page;
        switch (settings.name) {
          case '/notifications':
            page = NotificationsScreen(me: widget.me);
            break;
          case '/user_profile':
            page = ProfileScreen(me: widget.me, userId: settings.arguments as String?);
            break;
          case '/chat':
            page = ChatScreen(me: widget.me, user: settings.arguments as Map<String, dynamic>);
            break;
          case '/settings':
            page = SettingsScreen(
              me: widget.me,
              onProfileUpdated: widget.onProfileUpdated,
            );
            break;
          default:
            page = Scaffold(
              body: IndexedStack(index: _tab, children: screens),
              bottomNavigationBar: _BottomNav(
                current: _tab,
                onTap: (i) => setState(() => _tab = i),
              ),
            );
        }

        return MaterialPageRoute(builder: (_) => page, settings: settings);
      },
    );
  }

  Widget _wrapWithNav(Widget child) => child;
}

// ─── Bottom Nav Bar ───────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int current;
  final void Function(int) onTap;
  const _BottomNav({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = [
      {'icon': Icons.home_outlined, 'activeIcon': Icons.home, 'label': 'Home'},
      {'icon': Icons.search, 'activeIcon': Icons.search, 'label': 'Search'},
      {'icon': Icons.film_outlined, 'activeIcon': Icons.film, 'label': 'Reels'},
      {'icon': Icons.chat_bubble_outline, 'activeIcon': Icons.chat_bubble, 'label': 'Messages'},
      {'icon': Icons.person_outline, 'activeIcon': Icons.person, 'label': 'Profile'},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: items.asMap().entries.map((e) {
              final i = e.key;
              final item = e.value;
              final active = current == i;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        active ? item['activeIcon'] as IconData : item['icon'] as IconData,
                        color: active ? AppColors.blue : AppColors.muted,
                        size: 26,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
