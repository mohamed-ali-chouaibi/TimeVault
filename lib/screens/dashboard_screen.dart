import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/capsule.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import 'create_capsule_screen.dart';
import 'capsule_details_screen.dart';
import 'unlocked_capsule_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool isInMainNav;

  const DashboardScreen({
    super.key,
    this.isInMainNav = false,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fabController;
  String _userName = 'User';
  List<Capsule> _capsules = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _loadCapsules();
  }

  Future<void> _loadCapsules() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      debugPrint('🔄 Loading capsules...');

      final userId = SupabaseService.currentUser?.id;
      if (userId == null) {
        debugPrint('❌ User not authenticated');
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      debugPrint('✅ User ID: $userId');

      // Fetch user profile for name
      final profile = await DatabaseService.getProfile(userId);
      if (profile != null && profile['full_name'] != null) {
        setState(() {
          _userName = profile['full_name'];
        });
      } else {
        // Fallback to email username
        final email = SupabaseService.currentUser?.email;
        if (email != null) {
          setState(() {
            _userName = email.split('@')[0];
          });
        }
      }

      // Fetch capsules from Supabase with timeout
      final capsulesData = await DatabaseService.getCapsules(userId)
          .timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Request timed out. Check your internet connection.');
        },
      );

      debugPrint('📦 Fetched ${capsulesData.length} capsules from database');

      // Convert to Capsule model
      final capsules = capsulesData.map((data) {
        return Capsule(
          id: data['id'],
          title: data['title'] ?? 'Untitled',
          icon: Icons.inventory_2_rounded,
          unlockDate: DateTime.parse(data['unlock_date']),
          color: _getColorForCapsule(data['title'] ?? ''),
          emoji: _getEmojiForCapsule(data['title'] ?? ''),
        );
      }).toList();

      debugPrint('✅ Converted to ${capsules.length} Capsule objects');

      setState(() {
        _capsules = capsules;
        _isLoading = false;
      });

      debugPrint('✅ Dashboard loaded successfully');
    } catch (e) {
      debugPrint('❌ Error loading capsules: $e');
      setState(() {
        _error = 'Failed to load capsules: ${e.toString()}';
        _isLoading = false;
        _capsules = []; // Empty list on error
      });

      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadCapsules,
            ),
          ),
        );
      }
    }
  }

  Color _getColorForCapsule(String title) {
    final colors = [
      const Color(0xFFFF6B9D),
      const Color(0xFF4ECDC4),
      const Color(0xFFFF6B6B),
      const Color(0xFF9D7FEA),
      const Color(0xFFFFB347),
      const Color(0xFF6B4CE6),
    ];
    return colors[title.hashCode % colors.length];
  }

  String _getEmojiForCapsule(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('birthday') || lowerTitle.contains('birth')) {
      return '🎂';
    } else if (lowerTitle.contains('graduation') || lowerTitle.contains('grad')) {
      return '🎓';
    } else if (lowerTitle.contains('love') || lowerTitle.contains('heart')) {
      return '💌';
    } else if (lowerTitle.contains('secret') || lowerTitle.contains('private')) {
      return '🔒';
    } else if (lowerTitle.contains('travel') || lowerTitle.contains('trip')) {
      return '✈️';
    } else if (lowerTitle.contains('wedding') || lowerTitle.contains('marry')) {
      return '💍';
    } else if (lowerTitle.contains('baby') || lowerTitle.contains('child')) {
      return '👶';
    } else if (lowerTitle.contains('memory') || lowerTitle.contains('memories')) {
      return '📸';
    }
    return '📦';
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a0033),
              Color(0xFF2d1b4e),
              Color(0xFF1a0033),
            ],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF6B4CE6),
                  ),
                )
              : _error != null && _capsules.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/error.svg',
                            width: 80,
                            height: 80,
                            colorFilter: const ColorFilter.mode(
                              Colors.red,
                              BlendMode.srcIn,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Failed to Load',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          ElevatedButton.icon(
                            onPressed: _loadCapsules,
                            icon: SvgPicture.asset(
                              'assets/icons/refresh.svg',
                              width: 20,
                              height: 20,
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                            ),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6B4CE6),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                  onRefresh: _loadCapsules,
                  color: const Color(0xFF6B4CE6),
                  backgroundColor: const Color(0xFF1a1a2e),
                  child: CustomScrollView(
                    slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/waving_hand.svg',
                                  width: 28,
                                  height: 28,
                                  colorFilter: const ColorFilter.mode(
                                    Color(0xFFFFB347),
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: 'Welcome back, ',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        TextSpan(
                                          text: _userName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFCD7F32), // Bronze
                                  Color(0xFFE6A85C), // Light Bronze
                                  Color(0xFFFFB347), // Warm Amber
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFFCD7F32).withOpacity(0.5),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/capsule_box.svg',
                                  width: 20,
                                  height: 20,
                                  colorFilter: const ColorFilter.mode(
                                    Colors.white,
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_capsules.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFFFB347).withOpacity(0.2), // Warm Amber
                              const Color(0xFFCD7F32).withOpacity(0.2), // Bronze
                            ],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFFFB347).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFCD7F32), // Bronze
                                    Color(0xFFFFB347), // Warm Amber
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: SvgPicture.asset(
                                'assets/icons/capsule_box.svg',
                                width: 20,
                                height: 20,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '✨ ${_capsules.where((c) => !c.isUnlocked).length} precious memories waiting to be unlocked',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Section title
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Row(
                    children: [
                      const Text(
                        'My Time Capsules',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B4CE6).withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF9D7FEA).withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          '${_capsules.length}',
                          style: const TextStyle(
                            color: Color(0xFF9D7FEA),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Capsule grid or empty state
              _capsules.isEmpty
                  ? SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF6B4CE6).withValues(alpha: 0.3),
                                    const Color(0xFF9D7FEA).withValues(alpha: 0.1),
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: SvgPicture.asset(
                                  'assets/icons/capsule_box.svg',
                                  width: 60,
                                  height: 60,
                                  colorFilter: const ColorFilter.mode(
                                    Color(0xFF9D7FEA),
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'No Capsules Yet',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Create your first time capsule\nto preserve your memories',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                            const SizedBox(height: 32),
                            ElevatedButton.icon(
                              onPressed: () async {
                                final result = await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => const CreateCapsuleScreen(),
                                  ),
                                );
                                if (result == true) {
                                  _loadCapsules(); // Reload after creating
                                }
                              },
                              icon: SvgPicture.asset(
                                'assets/icons/add.svg',
                                width: 24,
                                height: 24,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              ),
                              label: const Text('Create First Capsule'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6B4CE6),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverGrid(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.85,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            return _buildCapsuleCard(_capsules[index]);
                          },
                          childCount: _capsules.length,
                        ),
                      ),
                    ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 100),
              ),
            ],
          ),
                ),
        ),
      ),
      floatingActionButton: _capsules.isEmpty
          ? null
          : Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFCD7F32), // Bronze
                    Color(0xFFE6A85C), // Light Bronze
                    Color(0xFFFFB347), // Warm Amber
                  ],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFB347).withValues(alpha: 0.6),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: FloatingActionButton.extended(
                onPressed: () async {
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const CreateCapsuleScreen(),
                    ),
                  );
                  if (result == true) {
                    _loadCapsules(); // Reload after creating
                  }
                },
                backgroundColor: Colors.transparent,
                elevation: 0,
                icon: SvgPicture.asset(
                  'assets/icons/add.svg',
                  width: 28,
                  height: 28,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
                label: const Text(
                  'Create Capsule',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: widget.isInMainNav ? null : Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a2e),
          border: Border(
            top: BorderSide(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: const SafeArea(
          child: SizedBox(height: 60),
        ),
      ),
    );
  }

  Widget _buildCapsuleCard(Capsule capsule) {
    return GestureDetector(
      onTap: () async {
        if (capsule.isUnlocked) {
          // Show unlock animation for unlocked capsules
          _showUnlockAnimation(capsule);
        } else {
          // Navigate to details for locked capsules
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => CapsuleDetailsScreen(capsule: capsule),
            ),
          );
          // Reload if capsule was deleted or modified
          if (result == true) {
            _loadCapsules();
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: capsule.color.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background pattern
            Positioned(
              right: -20,
              top: -20,
              child: Opacity(
                opacity: 0.05,
                child: Icon(
                  capsule.icon,
                  size: 100,
                  color: Colors.white,
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Capsule box icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          capsule.color.withOpacity(0.3),
                          capsule.color.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: capsule.color.withOpacity(0.5),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icons/capsule_box.svg',
                        width: 32,
                        height: 32,
                        colorFilter: ColorFilter.mode(
                          capsule.color,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Title
                  Text(
                    capsule.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 8),

                  // Unlock date
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/calendar.svg',
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
                          Colors.white.withOpacity(0.6),
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Unlocks: ${capsule.unlockDate.year}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Countdown
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: capsule.isAlmostReady
                            ? [
                                Colors.orange.withOpacity(0.3),
                                Colors.deepOrange.withOpacity(0.3),
                              ]
                            : [
                                capsule.color.withOpacity(0.3),
                                capsule.color.withOpacity(0.1),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: capsule.isAlmostReady
                            ? Colors.orange.withOpacity(0.5)
                            : capsule.color.withOpacity(0.5),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          capsule.isAlmostReady || capsule.daysUntilUnlock <= 1
                              ? 'assets/icons/hourglass.svg'
                              : 'assets/icons/calendar.svg',
                          width: 11,
                          height: 11,
                          colorFilter: ColorFilter.mode(
                            capsule.isAlmostReady
                                ? Colors.orange[200]!
                                : capsule.color.withOpacity(0.9),
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          capsule.countdownText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: capsule.isAlmostReady
                                ? Colors.orange[200]
                                : capsule.color.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Lock status indicator
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: capsule.isUnlocked
                        ? [Colors.green, Colors.green.shade700]
                        : capsule.isAlmostReady
                            ? [Colors.orange, Colors.deepOrange]
                            : [Colors.grey.shade600, Colors.grey.shade700],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (capsule.isUnlocked
                              ? Colors.green
                              : capsule.isAlmostReady
                                  ? Colors.orange
                                  : Colors.grey)
                          .withOpacity(0.5),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: SvgPicture.asset(
                  capsule.isUnlocked
                      ? 'assets/icons/capsule_unlocked.svg'
                      : 'assets/icons/capsule_locked.svg',
                  width: 16,
                  height: 16,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showUnlockAnimation(Capsule capsule) {
    // Show unlock animation dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (context) => _UnlockAnimationDialog(capsule: capsule),
    );
  }

  void _showCapsuleDetails(Capsule capsule) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1a1a2e),
                Color(0xFF16213e),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      capsule.color.withOpacity(0.3),
                      capsule.color.withOpacity(0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: capsule.color.withOpacity(0.5),
                    width: 2,
                  ),
                ),
                child: Text(
                  capsule.emoji,
                  style: const TextStyle(fontSize: 64),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                capsule.title,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Unlocks on ${capsule.unlockDate.day}/${capsule.unlockDate.month}/${capsule.unlockDate.year}',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: capsule.color.withOpacity(0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/time_capsule.svg',
                      width: 28,
                      height: 28,
                      colorFilter: ColorFilter.mode(
                        capsule.color,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      capsule.countdownText,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: capsule.color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: capsule.isUnlocked
                        ? const LinearGradient(
                            colors: [
                              Color(0xFF6B4CE6),
                              Color(0xFF9D7FEA),
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: capsule.isUnlocked
                        ? [
                            BoxShadow(
                              color: const Color(0xFF6B4CE6).withOpacity(0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : null,
                  ),
                  child: ElevatedButton(
                    onPressed: capsule.isUnlocked
                        ? () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Opening capsule... 🎉'),
                                backgroundColor: Color(0xFF6B4CE6),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          capsule.isUnlocked ? Colors.transparent : null,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      disabledBackgroundColor: Colors.white.withOpacity(0.1),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          capsule.isUnlocked
                              ? 'assets/icons/capsule_unlocked.svg'
                              : 'assets/icons/capsule_locked.svg',
                          width: 24,
                          height: 24,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          capsule.isUnlocked ? 'Open Capsule' : 'Locked',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}


class _UnlockAnimationDialog extends StatefulWidget {
  final Capsule capsule;

  const _UnlockAnimationDialog({required this.capsule});

  @override
  State<_UnlockAnimationDialog> createState() => _UnlockAnimationDialogState();
}

class _UnlockAnimationDialogState extends State<_UnlockAnimationDialog>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _rotateController;
  late AnimationController _glowController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _rotateController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _glowController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rotateController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Start animations
    _scaleController.forward();
    _rotateController.repeat();
    _glowController.repeat(reverse: true);

    // Navigate after animation
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        Navigator.of(context).pop(); // Close dialog
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                UnlockedCapsuleScreen(capsule: widget.capsule),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOut,
                    ),
                  ),
                  child: child,
                ),
              );
            },
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _rotateController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _scaleController,
          _rotateController,
          _glowController,
        ]),
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotateAnimation.value * 0.5,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.capsule.color,
                      widget.capsule.color.withOpacity(0.5),
                      Colors.transparent,
                    ],
                    stops: const [0.3, 0.6, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.capsule.color.withOpacity(_glowAnimation.value * 0.8),
                      blurRadius: 60 * _glowAnimation.value,
                      spreadRadius: 20 * _glowAnimation.value,
                    ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 800),
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Text(
                              widget.capsule.emoji,
                              style: const TextStyle(fontSize: 80),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.easeOut,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: const Text(
                              'Unlocking...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
