// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/network/backend_api.dart';
import '../data/model_manager_api.dart';

class ModelManagerScreen extends StatefulWidget {
  const ModelManagerScreen({super.key, this.apiBaseUrl = defaultApiBaseUrl});

  final String apiBaseUrl;

  @override
  State<ModelManagerScreen> createState() => _ModelManagerScreenState();
}

class _ModelManagerScreenState extends State<ModelManagerScreen> {
  late final ModelManagerApi _api;
  late Future<_ManagerData> _data;
  String _family = 'Toutes';

  @override
  void initState() {
    super.initState();
    _api = ModelManagerApi(baseUrl: widget.apiBaseUrl);
    _data = _load();
  }

  Future<_ManagerData> _load() async {
    final models = await _api.getModels(
      family: _family == 'Toutes' ? null : _family,
    );
    final profiles = await _api.getProfiles();
    final providers = await _api.getProviders();
    final installations = await _api.getInstallations();
    final registry = await _api.getRegistry();
    final monitoring = await _api.getMonitoring();
    return _ManagerData(models, profiles, providers, installations, registry, monitoring);
  }

  void _refresh() {
    setState(() {
      _data = _load();
    });
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('M’RICHE AI Model Manager'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: FutureBuilder<_ManagerData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final data = snapshot.data!;
          final families = <String>{
            'Toutes',
            ...data.models.map((model) => model['family'].toString()),
          }.toList()
            ..sort();
          families.remove('Toutes');
          families.insert(0, 'Toutes');

          return RefreshIndicator(
            onRefresh: () async {
              _refresh();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _OverviewCard(
                  modelCount: data.models.length,
                  profileCount: data.profiles.length,
                  providerCount: data.providers.length,
                ),
                const SizedBox(height: 18),
                Text(
                  'Fournisseurs de runtime',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                ...data.providers.map(
                  (provider) => _ProviderTile(provider: provider),
                ),
                const SizedBox(height: 16),
                Text(
                  'Téléchargements et installations',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (data.installations.isEmpty)
                  const Text('Aucun téléchargement lancé.')
                else
                  ...data.installations.map((item) => Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.downloading),
                          title: Text(item['model_id'].toString()),
                          subtitle: Text('${item['status']} • ${item['message']}'),
                          trailing: Text('${((item['progress'] as num? ?? 0) * 100).round()}%'),
                          isThreeLine: true,
                        ),
                        if (item['status'] == 'installed')
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _testInstallation(item),
                                  icon: const Icon(Icons.science_outlined),
                                  label: const Text('Tester'),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () => _activateInstallation(item),
                                  icon: const Icon(Icons.check_circle_outline),
                                  label: const Text('Activer'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )),
                const SizedBox(height: 16),
                _RuntimeStatusCard(
                  registry: data.registry,
                  monitoring: data.monitoring,
                ),
                const SizedBox(height: 16),
                Text(
                  'Catalogue de modèles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _family,
                  decoration: const InputDecoration(
                    labelText: 'Famille',
                    border: OutlineInputBorder(),
                  ),
                  items: families
                      .map(
                        (family) => DropdownMenuItem(
                          value: family,
                          child: Text(family),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _family = value;
                        _data = _load();
                      });
                    }
                  },
                ),
                ...data.models.map(
                  (model) => _ModelTile(
                    model: model,
                    onConfigure: () => _configure(model, data.providers),
                    onInstall: () => _install(model),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Profils enregistrés',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (data.profiles.isEmpty)
                  const Text('Aucun profil enregistré.')
                else
                  ...data.profiles.map(
                    (profile) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.settings),
                        title: Text(profile['name'].toString()),
                        subtitle: Text(
                          '${profile['model_id']} • '
                          '${profile['runtime_provider_id']}',
                        ),
                        trailing: const Chip(label: Text('Configuré')),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Les modèles sont téléchargés et exécutés sur le serveur. '
                  'Les poids ne sont jamais stockés sur le téléphone. '
                  'Un modèle ne peut être activé qu’après un test de génération réussi. '
                  'Les capacités image et audio restent désactivées tant qu’un runtime '
                  'multimodal dédié n’est pas installé.',
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _testInstallation(Map<String, dynamic> item) async {
    final token = TextEditingController();
    final prompt = TextEditingController(text: 'Bonjour ! Présente-toi en une phrase.');
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tester le modèle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(item['model_id'].toString()),
            TextField(controller: prompt, maxLines: 3, decoration: const InputDecoration(labelText: 'Prompt de test')),
            TextField(controller: token, obscureText: true, decoration: const InputDecoration(labelText: 'Jeton administrateur serveur')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Lancer le test')),
        ],
      ),
    );
    if (accepted == true) {
      try {
        final result = await _api.testInstallation(
          token: token.text.trim(),
          installationId: item['installation_id'].toString(),
          prompt: prompt.text.trim(),
        );
        if (!mounted) return;
        _refresh();
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Test réussi'),
            content: SingleChildScrollView(child: Text(result['text']?.toString() ?? 'Génération terminée.')),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
    token.dispose();
    prompt.dispose();
  }

  Future<void> _activateInstallation(Map<String, dynamic> item) async {
    final token = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Activer ce modèle ?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(item['model_id'].toString()),
            TextField(controller: token, obscureText: true, decoration: const InputDecoration(labelText: 'Jeton administrateur serveur')),
            const Text('L’activation remplacera le modèle actuellement sélectionné. Le test de génération doit avoir réussi.'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Activer')),
        ],
      ),
    );
    if (accepted == true) {
      try {
        await _api.activateInstallation(
          token: token.text.trim(),
          installationId: item['installation_id'].toString(),
        );
        if (!mounted) return;
        _refresh();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Modèle activé.')));
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
    token.dispose();
  }

  Future<void> _install(Map<String, dynamic> model) async {
    final tokenController = TextEditingController();
    final revisionController = TextEditingController(text: 'main');
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Installer le modèle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(model['model_id'].toString()),
            TextField(
              controller: revisionController,
              decoration: const InputDecoration(labelText: 'Révision Hugging Face'),
            ),
            TextField(
              controller: tokenController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Jeton administrateur serveur'),
            ),
            const Text(
              'Le téléchargement et les dépendances seront installés sur le serveur. '
              'Le jeton n’est pas conservé dans l’application.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Démarrer'),
          ),
        ],
      ),
    );
    if (accepted == true) {
      try {
        await _api.startInstallation(
          token: tokenController.text.trim(),
          modelId: model['model_id'].toString(),
          revision: revisionController.text.trim(),
        );
        if (!mounted) return;
        _refresh();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Téléchargement démarré sur le serveur.')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
    tokenController.dispose();
    revisionController.dispose();
  }

  Future<void> _configure(
    Map<String, dynamic> model,
    List<Map<String, dynamic>> providers,
  ) async {
    final nameController = TextEditingController(
      text: model['name'].toString(),
    );
    final revisionController = TextEditingController(text: 'main');
    final tokenController = TextEditingController();
    String? selectedProvider = providers.isEmpty
        ? null
        : providers.first['provider_id'].toString();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Configurer un profil'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nom du profil'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedProvider,
                  decoration: const InputDecoration(labelText: 'Runtime'),
                  items: providers
                      .map(
                        (provider) => DropdownMenuItem(
                          value: provider['provider_id'].toString(),
                          child: Text(provider['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedProvider = value;
                    });
                  },
                ),
                TextField(
                  controller: revisionController,
                  decoration: const InputDecoration(labelText: 'Révision'),
                ),
                TextField(
                  controller: tokenController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Jeton administrateur serveur',
                  ),
                ),
                const Text(
                  'Le jeton sert uniquement à cette requête et '
                  'n’est pas enregistré dans l’application.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: selectedProvider == null
                  ? null
                  : () async {
                      try {
                        await _api.createProfile(
                          token: tokenController.text.trim(),
                          name: nameController.text.trim(),
                          modelId: model['model_id'].toString(),
                          providerId: selectedProvider!,
                          revision: revisionController.text.trim(),
                        );
                        if (!mounted) {
                          return;
                        }
                        navigator.pop();
                        _refresh();
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Profil enregistré.')),
                        );
                      } catch (error) {
                        if (!mounted) {
                          return;
                        }
                        messenger.showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                    },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    revisionController.dispose();
    tokenController.dispose();
  }
}

class _ManagerData {
  const _ManagerData(this.models, this.profiles, this.providers, this.installations, this.registry, this.monitoring);

  final List<Map<String, dynamic>> models;
  final List<Map<String, dynamic>> profiles;
  final List<Map<String, dynamic>> providers;
  final List<Map<String, dynamic>> installations;
  final Map<String, dynamic> registry;
  final Map<String, dynamic> monitoring;
}

class _RuntimeStatusCard extends StatelessWidget {
  const _RuntimeStatusCard({required this.registry, required this.monitoring});

  final Map<String, dynamic> registry;
  final Map<String, dynamic> monitoring;

  @override
  Widget build(BuildContext context) {
    final active = registry['active_model'] as Map<String, dynamic>?;
    final installation = active?['installation'] as Map<String, dynamic>?;
    final resources = monitoring['resources'] as Map<String, dynamic>? ?? {};
    final memory = resources['memory_available_bytes'] as num?;
    final disk = resources['disk_free_bytes'] as num?;
    final models = registry['models'] as List? ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Surveillance et registre multimodèle', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(installation == null ? 'Aucun modèle actif' : 'Modèle actif : ${installation['model_id']}'),
            Text('Modèles enregistrés : ${models.length}'),
            Text('Mémoire disponible : ${memory == null ? 'Non détectée' : '${(memory / 1024 / 1024).round()} Mo'}'),
            Text('Espace disque libre : ${disk == null ? 'Non détecté' : '${(disk / 1024 / 1024 / 1024).toStringAsFixed(1)} Go'}'),
            const SizedBox(height: 8),
            const Text('Les capacités vision/audio sont affichées selon la configuration du modèle ; leur exécution nécessite encore un moteur multimodal dédié.'),
          ],
        ),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.modelCount,
    required this.profileCount,
    required this.providerCount,
  });

  final int modelCount;
  final int profileCount;
  final int providerCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Metric(value: '$modelCount', label: 'Modèles'),
            _Metric(value: '$profileCount', label: 'Profils'),
            _Metric(value: '$providerCount', label: 'Providers'),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(label),
      ],
    );
  }
}

class _ProviderTile extends StatelessWidget {
  const _ProviderTile({required this.provider});

  final Map<String, dynamic> provider;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.dns_outlined,
          color: provider['configured'] == true ? Colors.green : null,
        ),
        title: Text(provider['name'].toString()),
        subtitle: Text(provider['status_message'].toString()),
        trailing: Chip(
          label: Text(
            provider['configured'] == true ? 'Configuré' : 'À configurer',
          ),
        ),
      ),
    );
  }
}

class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.model,
    required this.onConfigure,
    required this.onInstall,
  });

  final Map<String, dynamic> model;
  final VoidCallback onConfigure;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    model['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(label: Text(model['family'].toString())),
              ],
            ),
            Text(
              model['model_id'].toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(model['description'].toString()),
            Text(
              'Licence : ${model['license_status']}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: onConfigure,
                  icon: const Icon(Icons.tune),
                  label: const Text('Configurer'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onInstall,
                  icon: const Icon(Icons.download),
                  label: const Text('Installer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            const Text('Impossible de charger le Model Manager.'),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
