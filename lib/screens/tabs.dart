import 'package:catering_app/screens/filters.dart';
import 'package:catering_app/screens/orders_screen.dart';
import 'package:catering_app/screens/chef_screen.dart';
import 'package:flutter/material.dart';
import 'package:catering_app/data/menu-items_repository.dart';
import 'package:catering_app/models/menu-item.dart';
import 'package:catering_app/screens/menu_items.dart';
import 'package:catering_app/screens/plates.dart';
import 'package:catering_app/widgets/main_drawer.dart';

// const kInitialFilters = {
//   Filter.glutenFree: false,
//   Filter.lactoseFree: false,
//   Filter.vegetarian: false,
//   Filter.vegan: false,
// };

class TabsScreen extends StatefulWidget {
  const TabsScreen({super.key});

  @override
  State<TabsScreen> createState() {
    return _TabsScreenState();
  }
}

class _TabsScreenState extends State<TabsScreen> {
  int _selectedPageIndex = 0;
  final List<MenuItem> _favoriteMenuItems = [];
  // Map<Filter, bool> _selectedFilters = kInitialFilters;
  
  // Use Stream for real-time updates
  late Stream<List<MenuItem>> _menuItemsStream;

  @override
  void initState() {
    super.initState();
    _menuItemsStream = MenuItemsRepository.instance.watchMenuItems();
  }

  void _showInfoMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  void _toggleMenuItemFavoriteStatus(MenuItem menuItem) {
    final isExisting = _favoriteMenuItems.contains(menuItem);

    if (isExisting) {
      setState(() {
        _favoriteMenuItems.remove(menuItem);
      });
      _showInfoMessage('MenuItem is no longer a favorite.');
    } else {
      setState(() {
        _favoriteMenuItems.add(menuItem);
        _showInfoMessage('Marked as a favorite!');
      });
    }
  }

  void _selectPage(int index) {
    setState(() {
      _selectedPageIndex = index;
    });
  }

  void _setScreen(String identifier) async {
    Navigator.of(context).pop(); // close drawer first

    if (identifier == 'menuItems') {
      // go to Plates tab - menuItems auto-update via stream
      setState(() {
        _selectedPageIndex = 0;
      });
      return;
    }

    if (identifier == 'orders') {
      Navigator.of(context).pushNamed(OrdersScreen.routeName);
      return;
    }

    if (identifier == 'chef') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (ctx) => const ChefScreen(),
        ),
      );
      return;
    }

    // if (identifier == 'filters') {
    //   final result = await Navigator.of(context).push<Map<Filter, bool>>(
    //     MaterialPageRoute(
    //       builder: (ctx) => FiltersScreen(
    //         currentFilters: _selectedFilters,
    //       ),
    //     ),
    //   );
    //
    //   setState(() {
    //     _selectedFilters = result ?? kInitialFilters;
    //   });
    // }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MenuItem>>(
      stream: _menuItemsStream,
      builder: (context, snapshot) {
        // Handle loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Plates'),
            ),
            drawer: MainDrawer(
              onSelectScreen: _setScreen,
            ),
            body: const Center(child: CircularProgressIndicator()),
            // bottomNavigationBar: BottomNavigationBar(
            //   onTap: _selectPage,
            //   currentIndex: _selectedPageIndex,
            //   items: const [
            //     BottomNavigationBarItem(
            //       icon: Icon(Icons.restaurant_menu),
            //       label: 'Plates',
            //     ),
            //     BottomNavigationBarItem(
            //       icon: Icon(Icons.star),
            //       label: 'Favorites',
            //     ),
            //   ],
            // ),
          );
        }

        // Handle error state
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Error'),
            ),
            drawer: MainDrawer(
              onSelectScreen: _setScreen,
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error loading menu items: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _menuItemsStream = MenuItemsRepository.instance.watchMenuItems();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            // bottomNavigationBar: BottomNavigationBar(
            //   onTap: _selectPage,
            //   currentIndex: _selectedPageIndex,
            //   items: const [
            //     BottomNavigationBarItem(
            //       icon: Icon(Icons.restaurant_menu),
            //       label: 'Plates',
            //     ),
            //     BottomNavigationBarItem(
            //       icon: Icon(Icons.star),
            //       label: 'Favorites',
            //     ),
            //   ],
            // ),
          );
        }

        // Get menu items from snapshot
        final allMenuItems = snapshot.data ?? [];

        // Apply filters to loaded menu items
        final availableMenuItems = allMenuItems.where((menuItem) {
          // if (_selectedFilters[Filter.glutenFree]! && !menuItem.isGlutenFree) {
          //   return false;
          // }
          // if (_selectedFilters[Filter.lactoseFree]! && !menuItem.isLactoseFree) {
          //   return false;
          // }
          // if (_selectedFilters[Filter.vegetarian]! && !menuItem.isVegetarian) {
          //   return false;
          // }
          // if (_selectedFilters[Filter.vegan]! && !menuItem.isVegan) {
          //   return false;
          // }
          return true;
        }).toList();

        Widget activePage;
        var activePageTitle = 'Plates';

        if (_selectedPageIndex == 0) {
          activePage = PlatesScreen(
            onToggleFavorite: _toggleMenuItemFavoriteStatus,
            availableMenuItems: availableMenuItems,
          );
        } else {
          activePage = MenuItemsScreen(
            menuItems: _favoriteMenuItems,
            onToggleFavorite: _toggleMenuItemFavoriteStatus,
          );
          activePageTitle = 'Your Favorites';
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(activePageTitle),
          ),
          drawer: MainDrawer(
            onSelectScreen: _setScreen,
          ),
          body: activePage,
          // bottomNavigationBar: BottomNavigationBar(
          //   onTap: _selectPage,
          //   currentIndex: _selectedPageIndex,
          //   items: const [
          //     BottomNavigationBarItem(
          //       icon: Icon(Icons.restaurant_menu),
          //       label: 'Plates',
          //     ),
          //     BottomNavigationBarItem(
          //       icon: Icon(Icons.star),
          //       label: 'Favorites',
          //     ),
          //   ],
          // ),
        );
      },
    );
  }
}