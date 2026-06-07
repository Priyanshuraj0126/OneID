import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:digital_identity_demo/models/user_details.dart';
import 'package:digital_identity_demo/services/firebase_service.dart';
import 'package:digital_identity_demo/screens/identity/identity_screen.dart';
import 'package:digital_identity_demo/screens/profile/profile_screen.dart';
import 'package:digital_identity_demo/screens/scan/qr_scanner_screen.dart';
import 'package:digital_identity_demo/screens/identity/upload_id_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Get page title based on selected index
  String get _pageTitle {
    switch (_selectedIndex) {
      case 0:
        return 'OneId';
      case 1:
        return 'Scan QR Code';
      case 2:
        return 'Profile';
      default:
        return 'OneId';
    }
  }

  // Handle tab selection
  void _onItemTapped(int index) {
    // If Profile tab is selected, directly navigate to profile screen
    if (index == 2) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (context) => const ProfileScreen()));
      return;
    }

    // If Scan tab is selected, open the QR scanner
    if (index == 1) {
      Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const QRScannerScreen()));
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  // Get page widget based on selected index
  Widget _getPage() {
    switch (_selectedIndex) {
      case 0:
        return const IdentityScreen();
      case 1:
        // We're navigating directly to QRScannerScreen in _onItemTapped,
        // but keeping this as a fallback
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: 100,
                color: Colors.deepPurple,
              ),
              SizedBox(height: 20),
              Text(
                'QR Code Scanner',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Tap the tab again to scan QR codes',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        );
      default:
        return const Center(child: Text('Page not found'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // PRESENTATION MODE: Use hardcoded mock data

    // Mock user data for presentation
    final String displayName = 'Demo User';

    return Scaffold(
      appBar: AppBar(
        title: Text(_pageTitle),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            onPressed: () {
              // No-op in presentation mode
            },
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome header
              Text(
                'Welcome, $displayName!',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 24),

              // Identity card - use mock data
              _buildIdentityCard(context, null, null),

              const SizedBox(height: 32),

              // Feature buttons
              _buildFeatureButtons(context),
            ],
          ),
        ),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Text(
                      'D', // First letter of Demo User
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Demo User',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'demo@example.com',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.badge),
              title: const Text('OneId'),
              selected: _selectedIndex == 0,
              onTap: () {
                setState(() {
                  _selectedIndex = 0;
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Scan QR Code'),
              selected: _selectedIndex == 1,
              onTap: () {
                // Close drawer and navigate to scanner
                Navigator.pop(context);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => const QRScannerScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              selected: _selectedIndex == 2,
              onTap: () {
                // Close drawer and navigate to profile
                Navigator.pop(context);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => const ProfileScreen()));
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.exit_to_app),
              title: const Text('Sign Out'),
              onTap: () {
                // No-op in presentation mode
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.badge),
            label: 'Identity',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityCard(BuildContext context,
      PigeonUserDetails? userDetails, dynamic firebaseUser) {
    // PRESENTATION MODE: Use hardcoded mock data
    const String mockName = 'Demo User';
    const String mockEmail = 'demo@example.com';
    const String mockUid = 'mock-user-id-123456';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'OneId Card',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) => const ProfileScreen()));
                  },
                  child: const Text('View Profile'),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),

            // User information
            const ListTile(
              leading: Icon(Icons.person),
              title: Text('Name'),
              subtitle: Text(mockName),
            ),
            const ListTile(
              leading: Icon(Icons.email),
              title: Text('Email'),
              subtitle: Text(mockEmail),
            ),
            const ListTile(
              leading: Icon(Icons.fingerprint),
              title: Text('ID'),
              subtitle: Text(mockUid),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureButtons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),

        // Grid of feature buttons
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 1,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 4,
          children: [
            _buildFeatureButton(
              context,
              'Add Government ID',
              Icons.add_circle_outline,
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const UploadIdScreen(),
                  ),
                );
              },
            ),
            _buildFeatureButton(
              context,
              'Profile',
              Icons.person,
              () {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => const ProfileScreen()));
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureButton(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    Icon(icon, size: 28, color: Theme.of(context).primaryColor),
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

// Temporary implementation until we create the actual screens
class TemporaryScreenWidget extends StatelessWidget {
  final String title;
  final Color color;

  const TemporaryScreenWidget({
    Key? key,
    required this.title,
    required this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.construction,
            size: 80,
            color: color,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'This screen is under construction',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
