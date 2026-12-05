import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import '../services/json_file_saver.dart';
import '../services/project_storage_service.dart';
import 'editor_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final ProjectStorageService _storage = ProjectStorageService();
  List<PatternProject> _projects = [];
  bool _loading = true;

  static const List<PaletteItem> _defaultPalette = [
    PaletteItem(id: '1', name: 'Tmavě modrá', color: Color(0xFF1E3A8A), symbol: '●'),
    PaletteItem(id: '2', name: 'Korálová', color: Color(0xFFF97316), symbol: '×'),
    PaletteItem(id: '3', name: 'Smaragdová', color: Color(0xFF059669), symbol: '▲'),
    PaletteItem(id: '4', name: 'Zlatá', color: Color(0xFFEAB308), symbol: '◆'),
    PaletteItem(id: '5', name: 'Vínová', color: Color(0xFF9F1239), symbol: '+'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final loaded = await _storage.loadProjects();
    if (!mounted) return;
    setState(() {
      _projects = loaded;
      _loading = false;
    });
  }

  String _gridTypeLabel(GridType type) {
    switch (type) {
      case GridType.square:
        return 'Čtverce (výšivka)';
      case GridType.knitting:
        return 'Pletení';
      case GridType.peyote:
        return 'Rokajl (peyote)';
    }
  }

  String _safeFileStem(String input) {
    final cleaned = input
        .trim()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^\w\-áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ]'), '');
    return cleaned.isEmpty ? 'vzor' : cleaned;
  }

  Future<void> _openHelpDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.help_outline),
              SizedBox(width: 8),
              Expanded(child: Text('Nápověda k aplikaci')),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stručný přehled ikon a funkcí, abys měla vše hned po ruce.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  const _HelpSectionHeader(title: 'Knihovna vzorů a zálohy'),
                  const _HelpItemRow(
                    icon: Icons.add,
                    title: 'Nový vzor',
                    description:
                        'Založí prázdný vzor zadané šířky, výšky a techniky mřížky.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.file_download_outlined,
                    title: 'Importovat zálohu (JSON)',
                    description:
                        'Načte uložené vzory ze souboru .json – u shodných vzorů si zvolíš, zda je přepsat nebo přidat jako kopie.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.file_upload_outlined,
                    title: 'Exportovat zálohu / vzor (JSON)',
                    description:
                        'Uloží všechny vzory najednou (v horní liště) nebo jen jeden vybraný vzor (v menu u karty vzoru).',
                  ),
                  const _HelpItemRow(
                    icon: Icons.grid_view,
                    title: 'Pattern a aktualizace podle vzoru',
                    description:
                        'Opakuje vzor do šířky i pod sebe (2×–6×). Pokud původní vzor upravíš, tlačítkem Aktualizovat (ikona synchronizace) pattern přepočítáš.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.more_vert,
                    title: 'Další akce u vzoru',
                    description:
                        'Umožní vzor přejmenovat, vyexportovat do JSONu, vytvořit z něj pattern nebo ho smazat.',
                  ),
                  const SizedBox(height: 12),
                  const _HelpSectionHeader(title: 'Nástroje na plátně v editoru'),
                  const _HelpItemRow(
                    icon: Icons.pan_tool,
                    title: 'Posun',
                    description:
                        'Bezpečný posun mřížky prstem nebo myší bez nechtěného kreslení do políček.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.brush,
                    title: 'Tužka a Guma (ikona gumy)',
                    description:
                        'Tužka kreslí aktivní barvou, guma maže políčka (nebo celý označený výběr, pokud nějaký existuje).',
                  ),
                  const _HelpItemRow(
                    icon: Icons.colorize,
                    title: 'Kapátko',
                    description:
                        'Klepnutím na políčko v mřížce převezme jeho barvu a přepne zpět na tužku.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.auto_awesome,
                    title: 'Kouzelná hůlka',
                    description:
                        'Označí všechna políčka stejné barvy ve vzoru. Výběr pak můžeš najednou přebarvit kbelíkem nebo smazat.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.format_color_fill,
                    title: 'Kbelík',
                    description:
                        'Vyplní souvislou plochu stejné barvy – nebo přebarví všechna aktuálně označená políčka.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.pentagon_outlined,
                    title: 'Obrysy tvarů',
                    description:
                        'Tažením po mřížce vykreslí obrys obdélníku, kruhu, elipsy, trojúhelníku nebo mnohoúhelníku (u mnohoúhelníku lze nastavit 3–12 stran).',
                  ),
                  const _HelpItemRow(
                    icon: Icons.bookmark,
                    title: 'Záložka',
                    description:
                        'Uloží aktuální pozici řádku a sloupce, kde jsi při tvoření skončila (dalším klepnutím na stejné místo ji schováš).',
                  ),
                  const SizedBox(height: 12),
                  const _HelpSectionHeader(title: 'Mřížka, barvy a symboly'),
                  const _HelpItemRow(
                    icon: Icons.grid_view,
                    title: 'Technika mřížky',
                    description:
                        'Přepíná tvar buněk mezi čtverci (výšivka), obdélníky (pletení) a posunutými řadami (rokajl / peyote).',
                  ),
                  const _HelpItemRow(
                    icon: Icons.tune,
                    title: 'Úprava mřížky a barev',
                    description:
                        'Umožní plátno oříznout/rozšířit nebo přepočítat jeho hrubost a změnit počet barev v paletě.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.inventory_2_outlined,
                    title: 'Materiály a spotřeba',
                    description:
                        'Zobrazí přehled barev, kódů materiálů, poznámek a přesný počet i procentuální podíl políček.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.add_circle_outline,
                    title: 'Přidání a úprava barvy v paletě',
                    description:
                        'Tlačítko + přidá novou barvu se symbolem; dlouhý stisk na barvě otevře její úpravu (včetně R/G/B posuvníků a náhledu) nebo smazání.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.abc,
                    title: 'Symboly v buňkách',
                    description:
                        'Zapíná nebo vypíná zobrazení symbolů v buňkách – stejný stav se použije i při exportu do PDF.',
                  ),
                  const SizedBox(height: 12),
                  const _HelpSectionHeader(title: 'Fotky, PDF, historie a řádky'),
                  const _HelpItemRow(
                    icon: Icons.photo_library,
                    title: 'Převést fotku na vzor',
                    description:
                        'Otevře převodník obrázku do mřížky s nastavením rozměrů, techniky a počtu barev.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.picture_as_pdf,
                    title: 'Export pracovního listu do PDF',
                    description:
                        'Vygeneruje přehledný pracovní list s mřížkou, číslováním řádků a sloupců a legendou spotřeby barev.',
                  ),
                  const _HelpItemRow(
                    icon: Icons.undo,
                    title: 'Zpět / Znovu a odškrtávání řad',
                    description:
                        'Šipky vlevo nahoře vrací nebo opakují kroky; klepnutím na čísla řádků či sloupců kolem mřížky si odškrtáváš hotové úseky.',
                  ),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Zavřít'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportProjects(List<PatternProject> list, {String? customName}) async {
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zatím tu nejsou žádné vzory k exportu.')),
      );
      return;
    }

    try {
      final now = DateTime.now();
      final dateTag =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final fileName = customName ?? 'albus_knitt_zaloha_$dateTag.json';
      final jsonStr = _storage.exportProjectsToJsonString(list);

      final savedInfo = await saveJsonText(
        jsonContent: jsonStr,
        fileName: fileName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedInfo == null
                ? 'Export zálohy dokončen.'
                : 'Záloha uložena: $savedInfo',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export se nezdařil: $e')),
      );
    }
  }

  Future<void> _importProjectsFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vybraný soubor se nepodařilo přečíst.')),
        );
        return;
      }

      final rawJson = utf8.decode(bytes, allowMalformed: true);
      final incoming = _storage.parseProjectsFromBackupJson(rawJson);

      final existingIds = _projects.map((p) => p.id).toSet();
      final duplicateCount =
          incoming.where((p) => p.id.isNotEmpty && existingIds.contains(p.id)).length;

      bool overwriteExisting = false;
      if (duplicateCount > 0 && mounted) {
        final choice = await showDialog<bool>(
          context: context,
          builder: (ctx) {
            return AlertDialog(
              title: const Text('Nalezeny existující vzory'),
              content: Text(
                'V souboru je ${incoming.length} vzorů, z toho $duplicateCount už v knihovně máš. '
                'Chceš je aktualizovat (přepsat), nebo přidat jako nové kopie?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(null),
                  child: const Text('Zrušit'),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Přidat jako kopie'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Aktualizovat existující'),
                ),
              ],
            );
          },
        );

        if (choice == null) return;
        overwriteExisting = choice;
      }

      final outcome = await _storage.importProjects(
        incoming,
        overwriteExisting: overwriteExisting,
      );

      if (!mounted) return;
      setState(() => _projects = outcome.projects);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Import hotov: přidáno ${outcome.summary.addedCount}, aktualizováno ${outcome.summary.updatedCount}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import zálohy selhal: $e')),
      );
    }
  }

  Future<void> _openEditor(PatternProject project) async {
    final savedOrUpdated = await Navigator.of(context).push<PatternProject>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(initialProject: project),
      ),
    );

    if (savedOrUpdated != null) {
      final list = await _storage.upsertProject(savedOrUpdated);
      if (mounted) {
        setState(() => _projects = list);
      }
    } else {
      await _load();
    }
  }

  Future<void> _createNewProjectDialog() async {
    final titleController = TextEditingController(text: 'Nový vzor');
    final widthController = TextEditingController(text: '30');
    final heightController = TextEditingController(text: '30');
    GridType selectedType = GridType.square;

    final created = await showDialog<PatternProject>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Nový vzor'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Název vzoru'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GridType>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Technika / tvar'),
                      items: const [
                        DropdownMenuItem(
                          value: GridType.square,
                          child: Text('Čtverce (výšivka)'),
                        ),
                        DropdownMenuItem(
                          value: GridType.knitting,
                          child: Text('Pletení'),
                        ),
                        DropdownMenuItem(
                          value: GridType.peyote,
                          child: Text('Rokajl (peyote)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: widthController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Šířka (ok/stehů)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: heightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Výška (řad)'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Zrušit'),
                ),
                FilledButton(
                  onPressed: () {
                    final w = (int.tryParse(widthController.text) ?? 30).clamp(5, 200);
                    final h = (int.tryParse(heightController.text) ?? 30).clamp(5, 200);
                    final name = titleController.text.trim().isEmpty
                        ? 'Nový vzor'
                        : titleController.text.trim();

                    final proj = PatternProject.empty(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: name,
                      gridType: selectedType,
                      width: w,
                      height: h,
                      cellAspectRatio: selectedType == GridType.knitting ? 1.35 : 1.0,
                      palette: _defaultPalette,
                    );
                    Navigator.of(ctx).pop(proj);
                  },
                  child: const Text('Vytvořit'),
                ),
              ],
            );
          },
        );
      },
    );

    if (created != null) {
      await _openEditor(created);
    }
  }

  Future<void> _renameProjectDialog(PatternProject project) async {
    final controller = TextEditingController(text: project.title);

    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Přejmenovat vzor'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nový název'),
            onSubmitted: (value) {
              final trimmed = value.trim();
              if (trimmed.isNotEmpty) {
                Navigator.of(ctx).pop(trimmed);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Zrušit'),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.of(ctx).pop(trimmed);
                }
              },
              child: const Text('Uložit'),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty || newName == project.title) return;

    final updatedList = await _storage.upsertProject(
      project.copyWith(title: newName),
    );
    if (!mounted) return;
    setState(() => _projects = updatedList);
  }

  Future<void> _showPatternTooLargeDialog(PatternProject source) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Pattern nelze vytvořit'),
          content: Text(
            'Vzor „${source.title}“ má rozměr ${source.width}×${source.height}. '
            'Pattern lze vytvořit pouze ze vzorů do rozměru '
            '${PatternProject.maxSourceDimensionForPattern}×${PatternProject.maxSourceDimensionForPattern}, '
            'aby výsledný pattern nepřesáhl '
            '${PatternProject.maxPatternDimension}×${PatternProject.maxPatternDimension} a zůstal přehledný.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Rozumím'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createPatternDialog(PatternProject source) async {
    if (source.isGeneratedPattern) return;

    if (!PatternProject.isSourceSizeEligibleForPattern(
      source.width,
      source.height,
    )) {
      await _showPatternTooLargeDialog(source);
      return;
    }

    final maxX = PatternProject.maxAllowedRepeatForDimension(source.width);
    final maxY = PatternProject.maxAllowedRepeatForDimension(source.height);
    if (maxX < PatternProject.minRepeatPerAxis ||
        maxY < PatternProject.minRepeatPerAxis) {
      await _showPatternTooLargeDialog(source);
      return;
    }

    int repeatX = PatternProject.minRepeatPerAxis.clamp(1, maxX);
    int repeatY = PatternProject.minRepeatPerAxis.clamp(1, maxY);

    final titleController = TextEditingController(
      text: '${source.title} (${repeatX}×$repeatY)',
    );
    bool customNameEdited = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final safeX = repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
            final safeY = repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);
            final resultW = source.width * safeX;
            final resultH = source.height * safeY;

            return AlertDialog(
              title: const Text('Vytvořit pattern'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ze vzoru: ${source.title} (${source.width}×${source.height})',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Max. rozměr patternu: ${PatternProject.maxPatternDimension}×${PatternProject.maxPatternDimension} (max. $maxX×$maxY opakování)',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Název patternu'),
                      onChanged: (_) => customNameEdited = true,
                    ),
                    const SizedBox(height: 16),
                    Text('Opakování do šířky (2×–${maxX}×):'),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: [
                        for (int n = PatternProject.minRepeatPerAxis;
                            n <= PatternProject.maxRepeatPerAxis;
                            n++)
                          ButtonSegment<int>(
                            value: n,
                            enabled: n <= maxX,
                            label: Text('$n×'),
                          ),
                      ],
                      selected: {safeX},
                      onSelectionChanged: (sel) {
                        final chosen = sel.first;
                        if (chosen > maxX) return;
                        setDialogState(() {
                          repeatX = chosen;
                          if (!customNameEdited) {
                            titleController.text =
                                '${source.title} (${repeatX}×$safeY)';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Text('Opakování pod sebe (2×–${maxY}×):'),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: [
                        for (int n = PatternProject.minRepeatPerAxis;
                            n <= PatternProject.maxRepeatPerAxis;
                            n++)
                          ButtonSegment<int>(
                            value: n,
                            enabled: n <= maxY,
                            label: Text('$n×'),
                          ),
                      ],
                      selected: {safeY},
                      onSelectionChanged: (sel) {
                        final chosen = sel.first;
                        if (chosen > maxY) return;
                        setDialogState(() {
                          repeatY = chosen;
                          if (!customNameEdited) {
                            titleController.text =
                                '${source.title} ($safeX×${repeatY})';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Výsledný rozměr: $resultW × $resultH',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Zrušit'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Vytvořit pattern'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final finalX = repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
      final finalY = repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);
      final updatedList = await _storage.createPatternFromProject(
        source: source,
        repeatX: finalX,
        repeatY: finalY,
        customTitle: titleController.text,
      );
      if (!mounted) return;
      setState(() => _projects = updatedList);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Vytvořen pattern ${finalX}×$finalY ze vzoru „${source.title}“.',
          ),
        ),
      );
    }
  }

  Future<void> _refreshPattern(PatternProject pattern) async {
    final hadSource = _projects.any((p) => p.id == pattern.sourceProjectId);
    final updatedList = await _storage.refreshPatternFromSource(pattern.id);
    if (!mounted) return;
    setState(() => _projects = updatedList);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hadSource
              ? 'Pattern „${pattern.title}“ byl aktualizován podle původního vzoru.'
              : 'Původní vzor už nebyl nalezen – pattern zůstal zachován samostatně.',
        ),
      ),
    );
  }

  Future<void> _deleteProject(PatternProject project) async {
    final updated = await _storage.deleteProject(project.id);
    if (mounted) {
      setState(() => _projects = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moje vzory'),
        actions: [
          IconButton(
            tooltip: 'Nápověda',
            icon: const Icon(Icons.help_outline),
            onPressed: _openHelpDialog,
          ),
          IconButton(
            tooltip: 'Importovat zálohu (JSON)',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _importProjectsFromFile,
          ),
          IconButton(
            tooltip: 'Exportovat všechny vzory (JSON)',
            icon: const Icon(Icons.file_upload_outlined),
            onPressed: _projects.isEmpty ? null : () => _exportProjects(_projects),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewProjectDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nový vzor'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: const BorderSide(color: Color(0xFF6B7280), width: 1.0),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _projects.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Zatím tu nejsou žádné uložené vzory.'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _createNewProjectDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Vytvořit první vzor'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _importProjectsFromFile,
                        icon: const Icon(Icons.file_download_outlined),
                        label: const Text('Importovat ze zálohy (JSON)'),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 280,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: _projects.length,
                  itemBuilder: (context, index) {
                    final proj = _projects[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _openEditor(proj),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _ProjectThumbnail(project: proj),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          proj.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: 'Další akce',
                                        onSelected: (value) {
                                          if (value == 'rename') {
                                            _renameProjectDialog(proj);
                                          } else if (value == 'export') {
                                            _exportProjects(
                                              [proj],
                                              customName: '${_safeFileStem(proj.title)}.json',
                                            );
                                          } else if (value == 'pattern') {
                                            _createPatternDialog(proj);
                                          } else if (value == 'refresh') {
                                            _refreshPattern(proj);
                                          } else if (value == 'delete') {
                                            _deleteProject(proj);
                                          }
                                        },
                                        itemBuilder: (ctx) => [
                                          const PopupMenuItem(
                                            value: 'rename',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: Icon(Icons.edit_outlined),
                                              title: Text('Přejmenovat'),
                                            ),
                                          ),
                                          const PopupMenuItem(
                                            value: 'export',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: Icon(Icons.file_upload_outlined),
                                              title: Text('Exportovat vzor (JSON)'),
                                            ),
                                          ),
                                          if (!proj.isGeneratedPattern)
                                            const PopupMenuItem(
                                              value: 'pattern',
                                              child: ListTile(
                                                dense: true,
                                                contentPadding: EdgeInsets.zero,
                                                leading: Icon(Icons.grid_view),
                                                title: Text('Vytvořit pattern'),
                                              ),
                                            ),
                                          if (proj.isGeneratedPattern)
                                            const PopupMenuItem(
                                              value: 'refresh',
                                              child: ListTile(
                                                dense: true,
                                                contentPadding: EdgeInsets.zero,
                                                leading: Icon(Icons.sync),
                                                title: Text('Aktualizovat podle vzoru'),
                                              ),
                                            ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: Icon(Icons.delete_outline),
                                              title: Text('Smazat vzor'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_gridTypeLabel(proj.gridType)} • ${proj.width}×${proj.height}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    proj.isGeneratedPattern
                                        ? 'Pattern ${proj.repeatX}×${proj.repeatY} • ř. ${proj.activeRow + 1}, sl. ${proj.activeCol + 1}'
                                        : 'Záložka: ř. ${proj.activeRow + 1}, sl. ${proj.activeCol + 1}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (!proj.isGeneratedPattern)
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: const Icon(Icons.grid_view, size: 16),
                                          label: const Text('Pattern'),
                                          onPressed: () => _createPatternDialog(proj),
                                        ),
                                      if (proj.isGeneratedPattern)
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: const Icon(Icons.sync, size: 16),
                                          label: const Text('Aktualizovat'),
                                          onPressed: () => _refreshPattern(proj),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _HelpSectionHeader extends StatelessWidget {
  final String title;

  const _HelpSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _HelpItemRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _HelpItemRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6B7280), width: 0.9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: const Color(0xFF1F2937)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectThumbnail extends StatelessWidget {
  final PatternProject project;

  const _ProjectThumbnail({required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(8),
      child: Center(
        child: AspectRatio(
          aspectRatio: (project.width / project.height).clamp(0.4, 2.5),
          child: CustomPaint(
            painter: _ThumbnailPainter(project: project),
          ),
        ),
      ),
    );
  }
}

class _ThumbnailPainter extends CustomPainter {
  final PatternProject project;

  _ThumbnailPainter({required this.project});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    if (project.height <= 0 || project.width <= 0 || project.grid.isEmpty) {
      return;
    }

    final cellW = size.width / project.width;
    final cellH = size.height / project.height;
    final paint = Paint();

    for (int r = 0; r < project.height && r < project.grid.length; r++) {
      final row = project.grid[r];
      for (int c = 0; c < project.width && c < row.length; c++) {
        final idx = row[c];
        if (idx >= 0 && idx < project.palette.length) {
          paint.color = project.palette[idx].color;
          canvas.drawRect(
            Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.4, cellH + 0.4),
            paint,
          );
        }
      }
    }

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) {
    return oldDelegate.project != project;
  }
}