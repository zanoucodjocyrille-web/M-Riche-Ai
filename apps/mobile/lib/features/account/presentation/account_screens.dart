// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Historique')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.history_rounded, size: 52, color: AppTheme.violet),
      const SizedBox(height: 16),
      Text('Vos activités récentes', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Les conversations et créations apparaîtront ici lorsqu’elles seront reliées au backend et à un modèle actif.'),
      const SizedBox(height: 20),
      const Card(child: Padding(padding: EdgeInsets.all(18), child: Row(children: [
        Icon(Icons.inbox_outlined, size: 30),
        SizedBox(width: 12),
        Expanded(child: Text('Aucune activité enregistrée pour le moment.')),
      ]))),
    ]),
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notifications = true;
  bool _darkMode = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil et paramètres')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Center(child: Container(width: 82, height: 82, decoration: BoxDecoration(color: AppTheme.violet.withValues(alpha: .16), borderRadius: BorderRadius.circular(28)), child: const Icon(Icons.person_rounded, size: 42, color: AppTheme.violet))),
      const SizedBox(height: 14),
      Text('Mon espace M’RICHE AI', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('Profil local de cette session', textAlign: TextAlign.center),
      const SizedBox(height: 24),
      Card(child: Column(children: [
        SwitchListTile(value: _notifications, onChanged: (v) => setState(() => _notifications = v), secondary: const Icon(Icons.notifications_outlined), title: const Text('Notifications'), subtitle: const Text('Préférence de cette interface')),
        const Divider(height: 1),
        SwitchListTile(value: _darkMode, onChanged: (v) => setState(() => _darkMode = v), secondary: const Icon(Icons.dark_mode_outlined), title: const Text('Apparence sombre'), subtitle: const Text('Préférence visuelle locale')),
      ])),
      const SizedBox(height: 16),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.memory_rounded), title: const Text('Gestionnaire de modèles'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.pushNamed(context, '/models')),
        const Divider(height: 1),
        const ListTile(leading: Icon(Icons.info_outline), title: Text('À propos'), subtitle: Text('M’RICHE AI • Interface Flutter')),
      ])),
      const SizedBox(height: 16),
      const Text('Les paramètres de compte, la synchronisation et la sauvegarde seront disponibles après la mise en place de l’authentification.', style: TextStyle(fontSize: 12)),
    ]),
  );
}
