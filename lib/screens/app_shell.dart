import 'package:flutter/material.dart';
import '../widgets/bottom_nav.dart';
import 'home/home_tab.dart';
import 'money/money_tab.dart';
import 'splits/splits_tab.dart';
import 'profile/profile_tab.dart';
import 'ai/ai_chat_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    HomeTab(),
    MoneyTab(),
    SplitsTab(),
    ProfileTab(),
  ];

  void _openAiChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AiChatScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: SpenseBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        onAiTap: _openAiChat,
      ),
    );
  }
}
