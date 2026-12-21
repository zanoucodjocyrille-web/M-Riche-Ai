// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ToolPageConfig {
  const ToolPageConfig({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.description,
    required this.capability,
    required this.steps,
    this.inputHint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String description;
  final String capability;
  final List<String> steps;
  final String? inputHint;
}

const toolPages = <String, ToolPageConfig>{
  '/chat': ToolPageConfig(
    title: 'M’RICHE CHAT', subtitle: 'Assistant conversationnel',
    icon: Icons.forum_outlined,
    description: 'Discutez avec votre assistant IA, posez vos questions et retrouvez vos échanges.',
    capability: 'Le chat sera disponible après l’installation, le test et l’activation d’un modèle compatible.',
    steps: ['Choisir un modèle actif', 'Saisir votre message', 'Recevoir et retrouver la réponse'],
    inputHint: 'Écrivez votre message…',
  ),
  '/image': ToolPageConfig(
    title: 'M’RICHE IMAGE', subtitle: 'Création visuelle',
    icon: Icons.image_outlined,
    description: 'Préparez une image à partir d’une description et définissez le style souhaité.',
    capability: 'Aucun moteur de génération d’images n’est encore connecté.',
    steps: ['Décrire l’image souhaitée', 'Choisir un style et un format', 'Générer puis enregistrer'],
    inputHint: 'Décrivez l’image à créer…',
  ),
  '/video': ToolPageConfig(
    title: 'M’RICHE VIDEO', subtitle: 'Création vidéo',
    icon: Icons.movie_creation_outlined,
    description: 'Préparez vos idées de vidéos et vos paramètres de création.',
    capability: 'Le moteur vidéo n’est pas encore installé. Cette page prépare son futur espace de travail.',
    steps: ['Décrire la scène', 'Définir la durée et le format', 'Générer et exporter la vidéo'],
    inputHint: 'Décrivez votre vidéo…',
  ),
  '/research': ToolPageConfig(
    title: 'M’RICHE RESEARCH', subtitle: 'Recherche approfondie',
    icon: Icons.travel_explore,
    description: 'Organisez une recherche, formulez une problématique et préparez un rapport structuré.',
    capability: 'La recherche web et la synthèse automatisée ne sont pas encore connectées.',
    steps: ['Définir la question', 'Rassembler des sources', 'Produire une synthèse avec références'],
    inputHint: 'Quel sujet souhaitez-vous étudier ?',
  ),
  '/study': ToolPageConfig(
    title: 'M’RICHE STUDY', subtitle: 'Apprendre et réviser',
    icon: Icons.school_outlined,
    description: 'Préparez des fiches, des explications et des exercices pour progresser.',
    capability: 'Les outils de génération pédagogique seront activés avec le moteur de chat.',
    steps: ['Choisir une matière', 'Définir votre niveau', 'Créer une leçon ou un quiz'],
    inputHint: 'Quelle matière voulez-vous réviser ?',
  ),
  '/documents': ToolPageConfig(
    title: 'M’RICHE DOCUMENTS', subtitle: 'Analyse de fichiers',
    icon: Icons.description_outlined,
    description: 'Préparez l’analyse, le résumé et l’extraction d’informations de vos documents.',
    capability: 'Le traitement de fichiers et l’extraction de texte ne sont pas encore reliés au backend.',
    steps: ['Sélectionner un document', 'Choisir le type d’analyse', 'Consulter le résumé'],
  ),
  '/voice': ToolPageConfig(
    title: 'M’RICHE VOICE', subtitle: 'Assistant vocal',
    icon: Icons.graphic_eq,
    description: 'Un espace prévu pour parler à M’RICHE AI et écouter ses réponses.',
    capability: 'La reconnaissance vocale et la synthèse audio ne sont pas encore activées.',
    steps: ['Autoriser le microphone', 'Parler à l’assistant', 'Écouter la réponse'],
  ),
  '/business': ToolPageConfig(
    title: 'M’RICHE BUSINESS', subtitle: 'Outils professionnels',
    icon: Icons.business_center_outlined,
    description: 'Préparez vos contenus professionnels, vos idées commerciales et vos documents.',
    capability: 'Les assistants professionnels seront reliés aux modèles et aux fonctions Documents.',
    steps: ['Choisir un besoin professionnel', 'Renseigner le contexte', 'Préparer un livrable'],
    inputHint: 'Décrivez votre besoin professionnel…',
  ),
};

class ToolScreen extends StatefulWidget {
  const ToolScreen({super.key, required this.config});
  final ToolPageConfig config;

  @override
  State<ToolScreen> createState() => _ToolScreenState();
}

class _ToolScreenState extends State<ToolScreen> {
  final _input = TextEditingController();
  String _selection = 'Standard';

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(config.title), actions: [
        IconButton(tooltip: 'Gestionnaire de modèles', onPressed: () => Navigator.pushNamed(context, '/models'), icon: const Icon(Icons.memory_rounded)),
      ]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppTheme.navy, Color(0xFF39306E), AppTheme.violet]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(config.icon, color: Colors.white, size: 34),
            const SizedBox(height: 18),
            Text(config.subtitle, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 8),
            Text(config.description, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 18),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.lock_clock_outlined, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Fonction en préparation', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            Text(config.capability),
          ])),
        ]))),
        const SizedBox(height: 22),
        Text('Comment ça fonctionne', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...config.steps.asMap().entries.map((entry) => Card(child: ListTile(
          leading: CircleAvatar(backgroundColor: AppTheme.violet.withValues(alpha: .14), child: Text('${entry.key + 1}', style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold))),
          title: Text(entry.value),
        ))),
        if (config.inputHint != null) ...[
          const SizedBox(height: 18),
          Text('Votre demande', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(controller: _input, minLines: 3, maxLines: 5, decoration: InputDecoration(hintText: config.inputHint, border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selection,
            decoration: const InputDecoration(labelText: 'Style / niveau', border: OutlineInputBorder()),
            items: const ['Standard', 'Détaillé', 'Créatif', 'Professionnel'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) { if (v != null) setState(() => _selection = v); },
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Fonction bientôt disponible'),
          ),
          const SizedBox(height: 6),
          Text('Votre saisie reste sur cette page ; aucune génération n’est lancée tant qu’un moteur n’est pas disponible.', style: Theme.of(context).textTheme.bodySmall),
        ],
        if (config.inputHint == null) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Le branchement du traitement de fichiers sera ajouté avec le moteur correspondant.'))), icon: const Icon(Icons.info_outline), label: const Text('Voir les conditions d’activation')),
        ],
      ]),
    );
  }
}
