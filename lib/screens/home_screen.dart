import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'message_board_screen.dart';

class MessageBoard {
  final String name;
  final IconData icon;
  final Color color;
  final String imagePath;

  MessageBoard({
    required this.name,
    required this.icon,
    required this.color,
    required this.imagePath,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isFirstLogin = false;
  Color _themeColor = Colors.deepPurple;

  final Map<String, Color> _themeColors = {
    'Purple': Colors.deepPurple,
    'Blue': Colors.blue,
    'Green': Colors.green,
    'Red': Colors.red,
    'Orange': Colors.orange,
    'Teal': Colors.teal,
    'Pink': Colors.pink,
    'Indigo': Colors.indigo,
  };

  final List<MessageBoard> _messageBoards = [
    MessageBoard(
      name: 'Music',
      icon: Icons.music_note,
      color: Colors.purple,
      imagePath: 'assets/images/music.jpg',
    ),
    MessageBoard(
      name: 'Conversing',
      icon: Icons.chat_bubble,
      color: Colors.blue,
      imagePath: 'assets/images/conversing.jpg',
    ),
    MessageBoard(
      name: 'Games',
      icon: Icons.sports_esports,
      color: Colors.green,
      imagePath: 'assets/images/games.jpg',
    ),
    MessageBoard(
      name: 'Business',
      icon: Icons.business_center,
      color: Colors.orange,
      imagePath: 'assets/images/business.jpg',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>?;

          // Check if lastLoginDateTime exists to determine if this is first login
          final isFirstLogin = data?['lastLoginDateTime'] == null;

          // Update lastLoginDateTime
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({'lastLoginDateTime': FieldValue.serverTimestamp()});

          // Load theme color
          final themeColorName = data?['themeColor'] as String?;
          final userThemeColor = themeColorName != null
              ? _themeColors[themeColorName] ?? Colors.deepPurple
              : Colors.deepPurple;

          setState(() {
            _userData = data;
            _isFirstLogin = isFirstLogin;
            _themeColor = userThemeColor;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading user data: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error logging out: ${e.toString()}')),
      );
    }
  }

  void _showChangePersonalInfo() {
    final firstNameController = TextEditingController(
      text: _userData?['firstName'] ?? '',
    );
    final lastNameController = TextEditingController(
      text: _userData?['lastName'] ?? '',
    );
    Color? selectedColor = _themeColor;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Change Personal Info'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: firstNameController,
                  decoration: const InputDecoration(
                    labelText: 'First Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: lastNameController,
                  decoration: const InputDecoration(
                    labelText: 'Last Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'App Theme Color',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _themeColors.entries.map((entry) {
                    final isSelected = selectedColor == entry.value;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          selectedColor = entry.value;
                        });
                      },
                      child: Column(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: entry.value,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey[300]!,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 28,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected
                                  ? Colors.black
                                  : Colors.grey[600],
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  User? user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    final colorName = selectedColor != null
                        ? _themeColors.entries
                              .firstWhere(
                                (entry) => entry.value == selectedColor,
                              )
                              .key
                        : null;

                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .update({
                          'firstName': firstNameController.text.trim(),
                          'lastName': lastNameController.text.trim(),
                          'themeColor': colorName,
                        });

                    if (!mounted) return;
                    Navigator.pop(context);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Personal info updated successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );

                    // Reload user data
                    _loadUserData();
                  }
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating info: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _themeColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeLoginInfo() {
    final emailController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.email ?? '',
    );
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Login Info'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'New Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: currentPasswordController,
                decoration: const InputDecoration(
                  labelText: 'Current Password (required)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newPasswordController,
                decoration: const InputDecoration(
                  labelText: 'New Password (optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: confirmPasswordController,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                User? user = FirebaseAuth.instance.currentUser;
                if (user == null) return;

                if (currentPasswordController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Current password is required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // Reauthenticate user
                final credential = EmailAuthProvider.credential(
                  email: user.email!,
                  password: currentPasswordController.text,
                );
                await user.reauthenticateWithCredential(credential);

                // Update email if changed
                if (emailController.text.trim() != user.email) {
                  await user.verifyBeforeUpdateEmail(
                    emailController.text.trim(),
                  );
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .update({'email': emailController.text.trim()});
                }

                // Update password if provided
                if (newPasswordController.text.isNotEmpty) {
                  if (newPasswordController.text !=
                      confirmPasswordController.text) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('New passwords do not match'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  await user.updatePassword(newPasswordController.text);
                }

                if (!mounted) return;
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Login info updated successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                String message = 'Error updating login info';
                if (e is FirebaseAuthException) {
                  if (e.code == 'wrong-password') {
                    message = 'Current password is incorrect';
                  } else if (e.code == 'weak-password') {
                    message = 'New password is too weak';
                  } else if (e.code == 'email-already-in-use') {
                    message = 'Email is already in use';
                  } else if (e.code == 'invalid-email') {
                    message = 'Invalid email format';
                  }
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(message), backgroundColor: Colors.red),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final greeting = _isFirstLogin ? 'Hello' : 'Welcome back';

    return Scaffold(
      appBar: AppBar(
        title: Text('$greeting, ${_userData?['firstName'] ?? 'User'}'),
        backgroundColor: _themeColor,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onSelected: (value) {
              switch (value) {
                case 'logout':
                  _logout();
                  break;
                case 'change_login':
                  _showChangeLoginInfo();
                  break;
                case 'change_personal':
                  _showChangePersonalInfo();
                  break;
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'change_personal',
                child: Row(
                  children: [
                    Icon(Icons.person, color: _themeColor),
                    const SizedBox(width: 12),
                    const Text('Change Personal Info'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'change_login',
                child: Row(
                  children: [
                    Icon(Icons.lock, color: _themeColor),
                    const SizedBox(width: 12),
                    const Text('Change Login Info'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 12),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userData == null
          ? const Center(child: Text('No user data found'))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select a Message Board',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _messageBoards.length,
                      itemBuilder: (context, index) {
                        final board = _messageBoards[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: _buildMessageBoardCard(board),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildMessageBoardCard(MessageBoard board) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => MessageBoardScreen(
                boardName: board.name,
                boardColor: board.color,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Top section with gradient and text
            Container(
              height: 100,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                gradient: LinearGradient(
                  colors: [board.color.withOpacity(0.7), board.color],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 24),
                  Icon(board.icon, size: 50, color: Colors.white),
                  const SizedBox(width: 24),
                  Text(
                    board.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            // Bottom section with image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: Image.asset(
                board.imagePath,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 150,
                    color: Colors.grey[300],
                    child: const Center(
                      child: Icon(Icons.image_not_supported, size: 50),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
