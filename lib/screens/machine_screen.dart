import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/machine.dart';
import 'editor_screen.dart';

class MachineScreen extends StatelessWidget {
  final Uint8List photo;
  const MachineScreen({super.key, required this.photo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('What will you use?')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 200,
              child: Image.memory(photo, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 24),
          for (final p in [MachineProfile.cricut, MachineProfile.laser])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: ListTile(
                  key: Key('machine-${p.type.name}'),
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(
                    p.type == MachineType.cricut
                        ? Icons.content_cut
                        : Icons.flare_outlined,
                    size: 36,
                  ),
                  title: Text(
                    p.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(p.blurb),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) =>
                          EditorScreen(photo: photo, machine: p.type),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
