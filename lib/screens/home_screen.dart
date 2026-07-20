// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import '../app_colors.dart';
import 'conversations_screen.dart';
import 'chat_screen.dart';
import 'knowledge_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // Nota: Este widget (HomeScreen) ya no se usa en la aplicación.
    // El punto de entrada ahora es `MainScreen` en `lib/main.dart`.
    // Se corrige para eliminar los errores de compilación, pero puede ser eliminado.
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody() {
    // Usamos IndexedStack para preservar el estado de cada pantalla al cambiar de pestaña.
    final screens = [
      ConversationsScreen(onOpenChat: _openChat),
      const KnowledgeScreen(),
      const SettingsScreen(),
    ];
    return IndexedStack(
      index: _tab,
      children: screens,
    );
  }

  void _openChat(String conversationId) {
    Navigator.of(context).push(MaterialPageRoute(
      // ChatScreen ahora obtiene el estado desde Provider, no necesita el parámetro.
      builder: (_) => ChatScreen(conversationId: conversationId),
    ));
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
        color: AppColors.surface,
      ),
      child: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        backgroundColor: Colors.transparent,
        selectedItemColor: AppColors.teal,
        unselectedItemColor: AppColors.textMuted,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            activeIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Consultas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Conocimiento',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
