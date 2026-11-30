import 'package:flutter/material.dart';
import 'input_data_screen.dart';
import 'display_data_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  final String nim;
  final String nama;

  const MainScreen({
    super.key,
    this.nim = 'A22.2025.03094',
    this.nama = 'Oktavia Ramadhani',
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      InputDataScreen(nim: widget.nim, nama: widget.nama),
      DisplayDataScreen(nim: widget.nim),
      ProfileScreen(nim: widget.nim, nama: widget.nama),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF1565C0),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle, color: Colors.white),
            label: 'Input Data',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books, color: Colors.white),
            label: 'Data Buku',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Colors.white),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
