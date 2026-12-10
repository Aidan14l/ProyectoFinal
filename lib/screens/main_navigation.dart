import '../core/network/api_client.dart';
import 'package:flutter/material.dart';
import 'dashboard/dashboard_screen.dart';
import 'invoices/emit_invoice_screen.dart';
import 'invoices/invoice_list_screen.dart';
import 'clients/client_list_screen.dart';
import 'products/product_list_screen.dart';
import 'community/community_main_screen.dart';
import 'profile/profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      DashboardScreen(onNavigateToTab: _onTabSelected),
      const EmitInvoiceScreen(),
      const InvoiceListScreen(),
      const ClientListScreen(),
      const ProductListScreen(),
      const CommunityMainScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: Column(children: [
        ValueListenableBuilder<Set<String>>(valueListenable: ApiClient.cachedReads,
          builder: (context, cached, _) => cached.isEmpty ? const SizedBox.shrink() : SafeArea(bottom: false, child: MaterialBanner(content: const Text('Datos guardados sin conexión. Pueden estar desactualizados.'), actions: [TextButton(onPressed: () => ApiClient.cachedReads.value = {}, child: const Text('Cerrar'))]))),
        ValueListenableBuilder<bool>(valueListenable: ApiClient.networkUnavailable,
          builder: (context, unavailable, _) => unavailable
            ? Material(color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(padding: const EdgeInsets.all(8), child: Text(
                  'Sin conexión con el servidor. Las operaciones de guardado requieren internet.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer))))
            : const SizedBox.shrink()),
        Expanded(child: IndexedStack(index: _currentIndex, children: pages)),
      ]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.post_add_outlined),
            activeIcon: Icon(Icons.post_add),
            label: 'Emitir',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_outlined),
            activeIcon: Icon(Icons.receipt),
            label: 'Facturas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Clientes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag_outlined),
            activeIcon: Icon(Icons.shopping_bag),
            label: 'Productos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_outlined),
            activeIcon: Icon(Icons.forum),
            label: 'Comunidad',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
