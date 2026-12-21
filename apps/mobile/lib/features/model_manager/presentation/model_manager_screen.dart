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
    return _ManagerData(models, profiles, providers);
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
                  'Phase 1 configure les profils et le catalogue. '
                  'Le téléchargement, l’installation et les tests réels '
                  'seront ajoutés dans les phases suivantes.',
                ),
              ],
            ),
          );
        },
      ),
    );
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
  const _ManagerData(this.models, this.profiles, this.providers);

  final List<Map<String, dynamic>> models;
  final List<Map<String, dynamic>> profiles;
  final List<Map<String, dynamic>> providers;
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
  const _ModelTile({required this.model, required this.onConfigure});

  final Map<String, dynamic> model;
  final VoidCallback onConfigure;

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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onConfigure,
                icon: const Icon(Icons.tune),
                label: const Text('Configurer'),
              ),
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
