import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../chat/presentation/chat_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _tools = <_ToolItem>[
    _ToolItem('M’RICHE CHAT', 'Assistant conversationnel', Icons.forum_outlined),
    _ToolItem('M’RICHE IMAGE', 'Création visuelle', Icons.image_outlined),
    _ToolItem('M’RICHE VIDEO', 'Création vidéo', Icons.movie_creation_outlined),
    _ToolItem('M’RICHE RESEARCH', 'Recherche approfondie', Icons.travel_explore),
    _ToolItem('M’RICHE STUDY', 'Apprendre et réviser', Icons.school_outlined),
    _ToolItem('M’RICHE DOCUMENTS', 'Analyser vos fichiers', Icons.description_outlined),
    _ToolItem('M’RICHE VOICE', 'Assistant vocal', Icons.graphic_eq),
    _ToolItem('M’RICHE BUSINESS', 'Outils professionnels', Icons.business_center_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            _BrandMark(),
            SizedBox(width: 10),
            Text("M'RICHE AI", style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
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
                gradient: const LinearGradient(
                  colors: [AppTheme.navy, Color(0xFF39306E), AppTheme.violet],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'L’intelligence sans frontières.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Une nouvelle façon de créer, apprendre et entreprendre.',
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                  SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, color: AppTheme.gold, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Votre espace d’intelligence artificielle',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Explorez vos outils',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tous vos assistants réunis au même endroit.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600 ? 3 : 2;
                final ratio = columns == 3 ? 1.12 : 0.96;
                return GridView.builder(
                  itemCount: _tools.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: ratio,
                  ),
                  itemBuilder: (context, index) => _ToolCard(
                    item: _tools[index],
                    onTap: index == 0
                        ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ChatScreen(),
                              ),
                            )
                        : null,
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            Text(
              'Les outils seront activés progressivement après connexion et validation de leurs moteurs IA.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppTheme.violet,
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 19),
      );
}

class _ToolItem {
  const _ToolItem(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.item, this.onTap});

  final _ToolItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.violet.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(item.icon, color: AppTheme.violet),
              ),
              const Spacer(),
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
