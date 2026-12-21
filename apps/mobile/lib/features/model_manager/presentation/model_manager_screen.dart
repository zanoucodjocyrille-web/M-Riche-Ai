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
  late final ModelManagerApi api;
  late Future<_Data> data;
  String family = 'Toutes';
  @override
  void initState() { super.initState(); api = ModelManagerApi(baseUrl: widget.apiBaseUrl); data = load(); }
  Future<_Data> load() async {
    final models = await api.getModels(family: family == 'Toutes' ? null : family);
    final profiles = await api.getProfiles();
    final providers = await api.getProviders();
    return _Data(models, profiles, providers);
  }
  void refresh() => setState(() => data = load());
  @override
  void dispose() { api.close(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('M’RICHE AI Model Manager'), actions: [IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]),
    body: FutureBuilder<_Data>(future: data, builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snapshot.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off, size: 42), Text(snapshot.error.toString(), textAlign: TextAlign.center), FilledButton(onPressed: refresh, child: const Text('Réessayer'))])));
      final value = snapshot.data!;
      final families = <String>{'Toutes', ...value.models.map((m) => m['family'].toString())}.toList()..sort();
      families.remove('Toutes'); families.insert(0, 'Toutes');
      return RefreshIndicator(onRefresh: () async => refresh(), child: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_metric(value.models.length, 'Modèles'), _metric(value.profiles.length, 'Profils'), _metric(value.providers.length, 'Providers')]))),
        const SizedBox(height: 18),
        Text('Fournisseurs de runtime', style: Theme.of(context).textTheme.titleLarge),
        ...value.providers.map((p) => Card(child: ListTile(leading: const Icon(Icons.dns_outlined), title: Text(p['name'].toString()), subtitle: Text(p['status_message'].toString()), trailing: Chip(label: Text(p['configured'] == true ? 'Configuré' : 'À configurer'))))),
        const SizedBox(height: 16),
        Text('Catalogue de modèles', style: Theme.of(context).textTheme.titleLarge),
        DropdownButtonFormField<String>(value: family, decoration: const InputDecoration(labelText: 'Famille'), items: families.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(), onChanged: (v) { if (v != null) setState(() { family = v; data = load(); }); }),
        ...value.models.map((m) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(m['name'].toString(), style: const TextStyle(fontWeight: FontWeight.bold))), Chip(label: Text(m['family'].toString()))]), Text(m['model_id'].toString(), style: Theme.of(context).textTheme.bodySmall), Text(m['description'].toString()), Text('Licence : ${m['license_status']}', style: Theme.of(context).textTheme.bodySmall), Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => configure(m, value.providers), icon: const Icon(Icons.tune), label: const Text('Configurer')))])))),
        const SizedBox(height: 16),
        Text('Profils enregistrés', style: Theme.of(context).textTheme.titleLarge),
        if (value.profiles.isEmpty) const Text('Aucun profil enregistré.') else ...value.profiles.map((p) => Card(child: ListTile(leading: const Icon(Icons.settings), title: Text(p['name'].toString()), subtitle: Text('${p['model_id']} • ${p['runtime_provider_id']}'), trailing: const Chip(label: Text('Configuré'))))),
        const SizedBox(height: 16),
        const Text('Phase 1 configure les profils et le catalogue. Le téléchargement, l’installation et les tests réels seront ajoutés dans les phases suivantes.'),
      ]));
    }),
  );

  Widget _metric(int n, String label) => Column(children: [Text('$n', style: Theme.of(context).textTheme.headlineSmall), Text(label)]);

  Future<void> configure(Map<String, dynamic> model, List<Map<String, dynamic>> providers) async {
    final name = TextEditingController(text: model['name'].toString());
    final revision = TextEditingController(text: 'main');
    final token = TextEditingController();
    String? provider = providers.isEmpty ? null : providers.first['provider_id'].toString();
    await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(title: const Text('Configurer un profil'), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: const InputDecoration(labelText: 'Nom du profil')), DropdownButtonFormField<String>(value: provider, decoration: const InputDecoration(labelText: 'Runtime'), items: providers.map((p) => DropdownMenuItem(value: p['provider_id'].toString(), child: Text(p['name'].toString()))).toList(), onChanged: (v) => setDialogState(() => provider = v)), TextField(controller: revision, decoration: const InputDecoration(labelText: 'Révision')), TextField(controller: token, obscureText: true, decoration: const InputDecoration(labelText: 'Jeton administrateur serveur')), const Text('Le jeton est utilisé pour cette requête uniquement et n’est pas enregistré.', style: TextStyle(fontSize: 12))])), actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')), FilledButton(onPressed: provider == null ? null : () async { try { await api.createProfile(token: token.text.trim(), name: name.text.trim(), modelId: model['model_id'].toString(), providerId: provider!, revision: revision.text.trim()); if (!mounted || !dialogContext.mounted) return; Navigator.pop(dialogContext); refresh(); ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text('Profil enregistré.'))); } catch (e) { if (!mounted) return; ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(e.toString()))); } }, child: const Text('Enregistrer'))])));
    name.dispose(); revision.dispose(); token.dispose();
  }
}

class _Data {
  const _Data(this.models, this.profiles, this.providers);
  final List<Map<String, dynamic>> models;
  final List<Map<String, dynamic>> profiles;
  final List<Map<String, dynamic>> providers;
}
