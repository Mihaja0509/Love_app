import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:love_app/models/memory.dart';
import 'package:love_app/screens/add_memory_screen.dart';
import 'package:love_app/screens/view_memory_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translator/translator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Memory> _memories = [];
  bool _isLoading = true;
  String? _fact;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadMemories(),
      _loadFact(),
    ]);
  }

  Future<void> _loadFact() async {
    final prefs = await SharedPreferences.getInstance();
    final lastFetch = prefs.getInt('lastFactTimestamp');
    final savedFact = prefs.getString('lastFact');

    if (lastFetch != null &&
        savedFact != null &&
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastFetch)).inHours < 24) {
      if (mounted) setState(() => _fact = savedFact);
    } else {
      await _fetchAndTranslateFact();
    }
  }

  Future<void> _fetchAndTranslateFact() async {
    try {
      final response = await http.get(Uri.parse('https://uselessfacts.jsph.pl/api/v2/facts/random?language=en'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final englishFact = data['text'];

        final translator = GoogleTranslator();
        final translation = await translator.translate(englishFact, from: 'en', to: 'fr');
        final frenchFact = translation.text;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('lastFact', frenchFact);
        await prefs.setInt('lastFactTimestamp', DateTime.now().millisecondsSinceEpoch);

        if (mounted) setState(() => _fact = frenchFact);
      } else {
        if (mounted) setState(() => _fact = "Impossible de charger l'anecdote du jour.");
      }
    } catch (e) {
      if (mounted) setState(() => _fact = "Vérifiez votre connexion internet pour voir l'anecdote.");
    }
  }

  Future<File> _getMemoriesFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/memories.json');
  }

  Future<void> _loadMemories() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final file = await _getMemoriesFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.isNotEmpty) {
          final List<dynamic> jsonData = jsonDecode(content);
          if (mounted) {
            setState(() {
              _memories = jsonData.map((json) => Memory.fromJson(json)).toList();
            });
          }
        }
      }
    } catch (e) {
      print("Error loading memories: $e");
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveMemories() async {
    try {
      final file = await _getMemoriesFile();
      final List<Map<String, dynamic>> jsonData = _memories.map((m) => m.toJson()).toList();
      await file.writeAsString(jsonEncode(jsonData));
    } catch (e) {
      print("Error saving memories: $e");
    }
  }

  void _navigateToAddScreen({Memory? memoryToEdit}) async {
    final result = await Navigator.of(context).push<Memory>(
      MaterialPageRoute(builder: (ctx) => AddMemoryScreen(memoryToEdit: memoryToEdit)),
    );

    if (result != null) {
      setState(() {
        final index = _memories.indexWhere((m) => m.id == result.id);
        if (index != -1) {
          _memories[index] = result;
        } else {
          _memories.add(result);
        }
      });
      await _saveMemories();
    }
  }

  void _navigateToViewScreen(Memory memory) async {
    final result = await Navigator.of(context).push<Memory>(
      MaterialPageRoute(builder: (ctx) => ViewMemoryScreen(memory: memory)),
    );

    if (result != null) {
      setState(() {
        final index = _memories.indexWhere((m) => m.id == result.id);
        if (index != -1) {
          _memories[index] = result;
        }
      });
      await _saveMemories();
    }
  }

  Future<void> _deleteMemory(String memoryId) async {
    setState(() {
      _memories.removeWhere((m) => m.id == memoryId);
    });
    await _saveMemories();
  }

  void _showDeleteConfirmationDialog(String memoryId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Supprimer ce souvenir ?"),
        content: const Text("Cette action est irréversible."),
        actions: [
          TextButton(
            child: const Text("Annuler"),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Supprimer"),
            onPressed: () {
              Navigator.of(ctx).pop();
              _deleteMemory(memoryId);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Nos Souvenirs', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.pink.shade800)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      backgroundColor: const Color(0xFFFFF5F8),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddScreen(),
        backgroundColor: Colors.pinkAccent,
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Nouveau souvenir',
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildFactCard()),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(12.0),
                sliver: _buildMemoriesGrid(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFactCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.pink[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.pink.shade100, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, color: Colors.pink.shade700, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Le saviez-vous ?", style: GoogleFonts.lato(color: Colors.pink.shade800, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                _fact == null
                    ? const SizedBox(height: 15, width: 15, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        _fact!,
                        style: GoogleFonts.lato(color: Colors.pink.shade700, fontSize: 15, fontStyle: FontStyle.italic),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoriesGrid() {
    if (_memories.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Text(
            "Aucun souvenir pour l'instant...\nCliquez sur le bouton '+' pour en créer un !",
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(color: Colors.grey[600], fontSize: 16),
          ),
        ),
      );
    }

    return SliverMasonryGrid.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      itemBuilder: (context, index) {
        final memory = _memories[index];
        final firstImage = memory.images.isNotEmpty ? File(memory.images.first.path) : null;

        return InkWell(
          onTap: () => _navigateToViewScreen(memory),
          onLongPress: () => _showDeleteConfirmationDialog(memory.id),
          borderRadius: BorderRadius.circular(12),
          child: Card(
            elevation: 2.0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (firstImage != null && firstImage.existsSync())
                  Hero(
                    tag: 'memory_image_${memory.id}',
                    child: Image.file(firstImage, fit: BoxFit.cover, height: 120, width: double.infinity),
                  )
                else
                  Container(
                    height: 100,
                    color: Colors.pink[100],
                    padding: const EdgeInsets.all(8),
                    alignment: Alignment.center,
                    child: Text(
                      memory.text.isNotEmpty ? memory.text : memory.date,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.lato(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    memory.date,
                    style: GoogleFonts.lato(fontWeight: FontWeight.bold, color: Colors.grey[700]),
                  ),
                )
              ],
            ),
          ),
        );
      },
      childCount: _memories.length,
    );
  }
}
