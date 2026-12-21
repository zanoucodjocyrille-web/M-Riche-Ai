// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/network/backend_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../model_manager/presentation/model_manager_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.backendApi});
  final BackendApi backendApi;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<BackendStatus> _statusFuture;
  static const _tools = <_ToolItem>[
    _ToolItem('M’RICHE CHAT', 'Assistant conversationnel', Icons.forum_outlined, '/chat'),
    _ToolItem('M’RICHE IMAGE', 'Création visuelle', Icons.image_outlined, '/image'),
    _ToolItem('M’RICHE VIDEO', 'Création vidéo', Icons.movie_creation_outlined, '/video'),
    _ToolItem('M’RICHE RESEARCH', 'Recherche approfondie', Icons.travel_explore, '/research'),
    _ToolItem('M’RICHE STUDY', 'Apprendre et réviser', Icons.school_outlined, '/study'),
    _ToolItem('M’RICHE DOCUMENTS', 'Analyser vos fichiers', Icons.description_outlined, '/documents'),
    _ToolItem('M’RICHE VOICE', 'Assistant vocal', Icons.graphic_eq, '/voice'),
    _ToolItem('M’RICHE BUSINESS', 'Outils professionnels', Icons.business_center_outlined, '/business'),
  ];

  @override
  void initState() { super.initState(); _statusFuture = widget.backendApi.checkStatus(); }
  void _retryConnection() { setState(() { _statusFuture = widget.backendApi.checkStatus(); }); }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [_BrandMark(), SizedBox(width: 10), Text("M'RICHE AI", style: TextStyle(fontWeight: FontWeight.w800))]),
        actions: [
          IconButton(tooltip: 'Gestionnaire de modèles', onPressed: () => Navigator.of(context).pushNamed('/models'), icon: const Icon(Icons.memory_rounded)),
          IconButton(tooltip: 'Actualiser la connexion', onPressed: _retryConnection, icon: const Icon(Icons.refresh_rounded)),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppTheme.navy, Color(0xFF39306E), AppTheme.violet], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('L’intelligence sans frontières.', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w800)),
                SizedBox(height: 10),
                Text('Une nouvelle façon de créer, apprendre et entreprendre.', style: TextStyle(color: Colors.white70, height: 1.4)),
                SizedBox(height: 18),
                Row(children: [Icon(Icons.auto_awesome, color: AppTheme.gold, size: 18), SizedBox(width: 8), Text('Votre espace d’intelligence artificielle', style: TextStyle(color: Colors.white, fontSize: 12))]),
              ]),
            ),
            const SizedBox(height: 16),
            _BackendConnectionCard(statusFuture: _statusFuture, onRetry: _retryConnection),
            const SizedBox(height: 28),
            Text('Explorez vos outils', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Tous vos assistants réunis au même endroit.', style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 16),
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 3 : 2;
              return GridView.builder(
                itemCount: _tools.length, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: columns == 3 ? 1.12 : 0.96),
                itemBuilder: (context, index) => _ToolCard(item: _tools[index]),
              );
            }),
            const SizedBox(height: 18),
            Text('Les fonctions indisponibles restent clairement signalées jusqu’à la connexion de leur moteur.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(selectedIndex: 0, onDestinationSelected: (index) {
        if (index == 1) Navigator.of(context).pushNamed('/history');
        if (index == 2) Navigator.of(context).pushNamed('/profile');
      }, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Accueil'),
        NavigationDestination(icon: Icon(Icons.history_rounded), label: 'Historique'),
        NavigationDestination(icon: Icon(Icons.person_outline_rounded), label: 'Profil'),
      ]),
    );
  }
}

class _BackendConnectionCard extends StatelessWidget {
  const _BackendConnectionCard({required this.statusFuture, required this.onRetry});
  final Future<BackendStatus> statusFuture;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: FutureBuilder<BackendStatus>(
      future: statusFuture,
      builder: (context, snapshot) {
        final status = snapshot.data;
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final online = status?.isOnline ?? false;
        final statusColor = loading ? colors.onSurfaceVariant : online ? Colors.green : colors.error;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(loading ? Icons.sync_rounded : online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: statusColor),
            const SizedBox(width: 10),
            Expanded(child: Text(loading ? 'Connexion au serveur…' : status?.message ?? 'État du serveur inconnu', style: const TextStyle(fontWeight: FontWeight.w700))),
            if (loading) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            else IconButton(tooltip: 'Réessayer', onPressed: onRetry, icon: const Icon(Icons.refresh_rounded)),
          ]),
          if (status != null && status.isOnline) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _CapabilityChip(label: 'Chat', available: status.chatAvailable),
              _CapabilityChip(label: 'Images', available: status.imageAvailable),
              _CapabilityChip(label: 'Vidéo', available: status.videoAvailable),
            ]),
          ],
        ]);
      },
    )));
  }
}

class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.label, required this.available});
  final String label;
  final bool available;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(available ? Icons.check_circle : Icons.lock_clock_outlined, size: 16),
    label: Text('$label : ${available ? 'actif' : 'bientôt'}'),
    visualDensity: VisualDensity.compact,
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();
  @override
  Widget build(BuildContext context) => Container(width: 34, height: 34, decoration: BoxDecoration(color: AppTheme.violet, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.auto_awesome, color: Colors.white, size: 19));
}

class _ToolItem {
  const _ToolItem(this.title, this.subtitle, this.icon, this.route);
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.item});
  final _ToolItem item;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(context).pushNamed(item.route),
      child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(color: AppTheme.violet.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)), child: Icon(item.icon, color: AppTheme.violet)),
        const Spacer(),
        Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        const SizedBox(height: 5),
        Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 11)),
        const SizedBox(height: 5),
        Row(children: [Text('Ouvrir', style: TextStyle(color: colors.primary, fontSize: 11, fontWeight: FontWeight.w700)), const Spacer(), Icon(Icons.arrow_forward_rounded, size: 15, color: colors.primary)]),
      ])),
    ));
  }
}
