import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import 'account_screen.dart';
import 'bookmarks_screen.dart';
import 'feed_screen.dart';
import 'note_editor_screen.dart';
import 'notes_screen.dart';

/// Responsive authenticated navigation shell for CloudPulse.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  Future<void> _openNewNote() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NoteEditorScreen()),
    );
  }

  Widget _buildActiveTab() {
    switch (_selectedIndex) {
      case 0:
        return const FeedScreen();
      case 1:
        return const NotesScreen();
      case 2:
        return const BookmarksScreen();
      case 3:
      default:
        return const AccountScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                extended: MediaQuery.sizeOf(context).width >= 1100,
                backgroundColor: CloudTheme.surface,
                indicatorColor: CloudTheme.primary.withValues(alpha: 0.14),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: FloatingActionButton.small(
                    heroTag: 'cloudpulse_rail_fab',
                    backgroundColor: CloudTheme.primary,
                    foregroundColor: Colors.white,
                    tooltip: 'New Cloud Note',
                    onPressed: _openNewNote,
                    child: const Icon(Icons.add),
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.public_outlined),
                    selectedIcon: Icon(Icons.public, color: CloudTheme.primary),
                    label: Text('Live API'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.note_alt_outlined),
                    selectedIcon:
                        Icon(Icons.note_alt, color: CloudTheme.primary),
                    label: Text('Notes'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.bookmarks_outlined),
                    selectedIcon:
                        Icon(Icons.bookmarks, color: CloudTheme.primary),
                    label: Text('Bookmarks'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person, color: CloudTheme.primary),
                    label: Text('Account'),
                  ),
                ],
              ),
            if (isWide)
              const VerticalDivider(width: 1, color: CloudTheme.border),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: _buildActiveTab(),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: (!isWide && _selectedIndex == 1)
          ? FloatingActionButton.extended(
              heroTag: 'cloudpulse_mobile_fab',
              backgroundColor: CloudTheme.primary,
              foregroundColor: Colors.white,
              onPressed: _openNewNote,
              icon: const Icon(Icons.add),
              label: const Text('New Note'),
            )
          : null,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.public_outlined),
                  selectedIcon: Icon(Icons.public),
                  label: 'Live API',
                ),
                NavigationDestination(
                  icon: Icon(Icons.note_alt_outlined),
                  selectedIcon: Icon(Icons.note_alt),
                  label: 'Notes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmarks_outlined),
                  selectedIcon: Icon(Icons.bookmarks),
                  label: 'Bookmarks',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Account',
                ),
              ],
            ),
    );
  }
}
