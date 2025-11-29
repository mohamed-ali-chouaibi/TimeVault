import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:async';
import 'dart:math' as math;
import '../models/capsule.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import 'unlocked_capsule_screen.dart';
import 'create_capsule_screen.dart';

class CapsuleDetailsScreen extends StatefulWidget {
  final Capsule capsule;

  const CapsuleDetailsScreen({super.key, required this.capsule});

  @override
  State<CapsuleDetailsScreen> createState() => _CapsuleDetailsScreenState();
}

class _CapsuleDetailsScreenState extends State<CapsuleDetailsScreen>
    with TickerProviderStateMixin {
  late Timer _countdownTimer;
  late AnimationController _lockAnimationController;
  late AnimationController _pulseController;
  
  int _days = 0;
  int _hours = 0;
  int _minutes = 0;
  int _seconds = 0;

  // Real content data from Supabase
  int _letterCount = 0;
  int _photoCount = 0;
  int _videoCount = 0;
  int _voiceCount = 0;
  bool _isLoadingContent = true;
  
  // Ownership check
  bool _isOwner = true;
  bool _isCheckingOwnership = true;

  @override
  void initState() {
    super.initState();
    
    _lockAnimationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateCountdown();
    });
    
    _checkOwnership();
    _loadCapsuleContent();
  }

  Future<void> _checkOwnership() async {
    try {
      final currentUserId = SupabaseService.currentUser?.id;
      if (currentUserId == null) {
        setState(() {
          _isOwner = false;
          _isCheckingOwnership = false;
        });
        return;
      }

      // Get capsule details to check owner
      final capsuleData = await DatabaseService.getCapsule(widget.capsule.id);
      final ownerId = capsuleData?['user_id'] as String?;
      
      setState(() {
        _isOwner = (ownerId == currentUserId);
        _isCheckingOwnership = false;
      });
      
      debugPrint('🔍 Ownership check: isOwner=$_isOwner, currentUser=$currentUserId, owner=$ownerId');
    } catch (e) {
      debugPrint('❌ Error checking ownership: $e');
      setState(() {
        _isOwner = false;
        _isCheckingOwnership = false;
      });
    }
  }

  Future<void> _loadCapsuleContent() async {
    try {
      setState(() {
        _isLoadingContent = true;
      });

      // Fetch media and notes from Supabase
      final media = await DatabaseService.getCapsuleMedia(widget.capsule.id);
      final notes = await DatabaseService.getCapsuleNotes(widget.capsule.id);

      // Count media types
      int photos = 0;
      int videos = 0;
      int audio = 0;

      for (var item in media) {
        final mediaType = item['media_type']?.toString().toLowerCase() ?? '';
        if (mediaType == 'photo') {
          photos++;
        } else if (mediaType == 'video') {
          videos++;
        } else if (mediaType == 'audio') {
          audio++;
        }
      }

      setState(() {
        _photoCount = photos;
        _videoCount = videos;
        _voiceCount = audio;
        _letterCount = notes.length;
        _isLoadingContent = false;
      });

      debugPrint('✅ Loaded capsule content: $photos photos, $videos videos, $audio audio, ${notes.length} notes');
    } catch (e) {
      debugPrint('❌ Error loading capsule content: $e');
      setState(() {
        _isLoadingContent = false;
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    _lockAnimationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final difference = widget.capsule.unlockDate.difference(now);

    if (difference.isNegative) {
      setState(() {
        _days = 0;
        _hours = 0;
        _minutes = 0;
        _seconds = 0;
      });
      return;
    }

    setState(() {
      _days = difference.inDays;
      _hours = difference.inHours % 24;
      _minutes = difference.inMinutes % 60;
      _seconds = difference.inSeconds % 60;
    });
  }

  void _showShareDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        title: const Text(
          'Share Capsule Preview',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Share a preview of "${widget.capsule.title}" with:',
              style: TextStyle(color: Colors.white.withOpacity(0.8)),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: SvgPicture.asset(
                'assets/icons/message.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4ECDC4),
                  BlendMode.srcIn,
                ),
              ),
              title: const Text('Message', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Shared via Message!')),
                );
              },
            ),
            ListTile(
              leading: SvgPicture.asset(
                'assets/icons/email.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4ECDC4),
                  BlendMode.srcIn,
                ),
              ),
              title: const Text('Email', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Shared via Email!')),
                );
              },
            ),
            ListTile(
              leading: SvgPicture.asset(
                'assets/icons/link.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4ECDC4),
                  BlendMode.srcIn,
                ),
              ),
              title: const Text('Copy Link', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Link copied to clipboard!')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        title: const Text(
          'Delete Capsule?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'This action cannot be undone. All contents will be permanently deleted.',
          style: TextStyle(color: Colors.white.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                // Delete from Supabase
                await DatabaseService.deleteCapsule(widget.capsule.id);
                
                if (!mounted) return;
                
                Navigator.pop(context); // Close dialog
                Navigator.pop(context, true); // Go back to dashboard with refresh flag
                
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Capsule deleted successfully'),
                    backgroundColor: Colors.red,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error deleting capsule: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = !widget.capsule.isUnlocked;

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
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: SvgPicture.asset(
                    'assets/icons/back_arrow.svg',
                    width: 24,
                    height: 24,
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  IconButton(
                    icon: SvgPicture.asset(
                      'assets/icons/more_vert.svg',
                      width: 24,
                      height: 24,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                    onPressed: () {
                      _showOptionsMenu();
                    },
                  ),
                ],
              ),

              // Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Lock Animation
                      if (isLocked) ...[
                        AnimatedBuilder(
                          animation: _lockAnimationController,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(
                                0,
                                math.sin(_lockAnimationController.value * 
                                    2 * math.pi) * 10,
                              ),
                              child: AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: 1.0 + (_pulseController.value * 0.1),
                                    child: Container(
                                      width: 120,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            widget.capsule.color,
                                            widget.capsule.color.withOpacity(0.6),
                                          ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: widget.capsule.color
                                                .withOpacity(0.5),
                                            blurRadius: 30,
                                            spreadRadius: 10,
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: SvgPicture.asset(
                                          'assets/icons/lock.svg',
                                          width: 60,
                                          height: 60,
                                          colorFilter: const ColorFilter.mode(
                                            Colors.white,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Title
                      Text(
                        isLocked ? 'SECURED CAPSULE' : 'UNLOCKED',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white.withOpacity(0.7),
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '"${widget.capsule.title}"',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      
                      // Shared badge
                      if (!_isCheckingOwnership && !_isOwner) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF4ECDC4),
                                Color(0xFF44A08D),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF4ECDC4).withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture.asset(
                                'assets/icons/group_add.svg',
                                width: 16,
                                height: 16,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Shared with you',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 40),

                      // Countdown Timer
                      if (isLocked) ...[
                        Text(
                          'UNLOCKS IN:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withOpacity(0.7),
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildCountdownBox(_days.toString(), 'Days'),
                            const SizedBox(width: 12),
                            _buildCountdownBox(
                                _hours.toString().padLeft(2, '0'), 'Hours'),
                            const SizedBox(width: 12),
                            _buildCountdownBox(
                                _minutes.toString().padLeft(2, '0'), 'Minutes'),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],

                      // Unlock Date
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/calendar.svg',
                              width: 24,
                              height: 24,
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _formatDate(widget.capsule.unlockDate),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Contents Section
                      _buildSectionTitle('CONTENTS'),
                      const SizedBox(height: 16),
                      _isLoadingContent
                          ? Container(
                              padding: const EdgeInsets.all(40),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                ),
                              ),
                              child: const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF6B4CE6),
                                ),
                              ),
                            )
                          : Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                ),
                              ),
                              child: (_letterCount + _photoCount + _videoCount + _voiceCount) == 0
                                  ? Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        children: [
                                          SvgPicture.asset(
                                            'assets/icons/capsule_box.svg',
                                            width: 48,
                                            height: 48,
                                            colorFilter: ColorFilter.mode(
                                              Colors.white.withOpacity(0.3),
                                              BlendMode.srcIn,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'No content yet',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.7),
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Column(
                                      children: [
                                        if (_letterCount > 0) ...[
                                          _buildContentItem('📝', '$_letterCount ${_letterCount == 1 ? 'note' : 'notes'}'),
                                          const SizedBox(height: 12),
                                        ],
                                        if (_photoCount > 0) ...[
                                          _buildContentItem('🖼️', '$_photoCount ${_photoCount == 1 ? 'photo' : 'photos'}'),
                                          const SizedBox(height: 12),
                                        ],
                                        if (_videoCount > 0) ...[
                                          _buildContentItem('🎥', '$_videoCount ${_videoCount == 1 ? 'video' : 'videos'}'),
                                          const SizedBox(height: 12),
                                        ],
                                        if (_voiceCount > 0) ...[
                                          _buildContentItem('🎤', '$_voiceCount voice ${_voiceCount == 1 ? 'message' : 'messages'}'),
                                        ],
                                      ],
                                    ),
                            ),

                      const SizedBox(height: 40),

                      // Action Buttons
                      if (isLocked) ...[
                        // Owner-only actions
                        if (_isOwner) ...[
                          _buildActionButton(
                            iconPath: 'assets/icons/edit.svg',
                            label: 'Edit Capsule',
                            color: const Color(0xFF6B4CE6),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => CreateCapsuleScreen(
                                    capsule: widget.capsule,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildActionButton(
                            iconPath: 'assets/icons/share.svg',
                            label: 'Share Preview',
                            color: const Color(0xFF4ECDC4),
                            onTap: () {
                              _showShareDialog();
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildActionButton(
                            iconPath: 'assets/icons/delete.svg',
                            label: 'Delete',
                            color: Colors.red,
                            onTap: _showDeleteDialog,
                          ),
                        ] else ...[
                          // Recipient view - read-only message
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFF4ECDC4).withOpacity(0.5),
                              ),
                            ),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/info.svg',
                                  width: 24,
                                  height: 24,
                                  colorFilter: const ColorFilter.mode(
                                    Color(0xFF4ECDC4),
                                    BlendMode.srcIn,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'This capsule was shared with you. Only the owner can edit or delete it.',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ] else ...[
                        _buildActionButton(
                          iconPath: 'assets/icons/capsule_unlocked.svg',
                          label: 'Open Capsule',
                          color: Colors.green,
                          onTap: _showUnlockAnimation,
                        ),
                      ],

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountdownBox(String value, String label) {
    return Container(
      constraints: const BoxConstraints(minWidth: 90),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.capsule.color.withOpacity(0.3),
            widget.capsule.color.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.capsule.color.withOpacity(0.5),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.capsule.color.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.white.withOpacity(0.7),
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildContentItem(String emoji, String text) {
    // Map emoji to SVG icon
    String iconPath;
    if (emoji == '📝') {
      iconPath = 'assets/icons/note.svg';
    } else if (emoji == '🖼️') {
      iconPath = 'assets/icons/photo.svg';
    } else if (emoji == '🎥') {
      iconPath = 'assets/icons/video.svg';
    } else if (emoji == '🎤') {
      iconPath = 'assets/icons/microphone.svg';
    } else {
      iconPath = 'assets/icons/capsule_box.svg';
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF6B4CE6).withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SvgPicture.asset(
            iconPath,
            width: 24,
            height: 24,
            colorFilter: const ColorFilter.mode(
              Colors.white,
              BlendMode.srcIn,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String iconPath,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color,
              color.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              iconPath,
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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
              
              // Show ownership status if not owner
              if (!_isOwner) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4ECDC4).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF4ECDC4).withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/group_add.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Color(0xFF4ECDC4),
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Shared capsule (view only)',
                          style: TextStyle(
                            color: Color(0xFF4ECDC4),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              ListTile(
                leading: SvgPicture.asset(
                  'assets/icons/notification.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9D7FEA),
                    BlendMode.srcIn,
                  ),
                ),
                title: const Text(
                  'Notification Settings',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Settings coming soon')),
                  );
                },
              ),
              
              // Only show export for owner
              if (_isOwner)
                ListTile(
                  leading: SvgPicture.asset(
                    'assets/icons/download.svg',
                    width: 24,
                    height: 24,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF9D7FEA),
                      BlendMode.srcIn,
                    ),
                  ),
                  title: const Text(
                    'Export Capsule',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Export coming soon')),
                    );
                  },
                ),
              
              ListTile(
                leading: SvgPicture.asset(
                  'assets/icons/info.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9D7FEA),
                    BlendMode.srcIn,
                  ),
                ),
                title: const Text(
                  'Capsule Info',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Info coming soon')),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUnlockAnimation() {
    // Show unlock animation dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (context) => _UnlockAnimationDialog(capsule: widget.capsule),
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
        Navigator.of(context).pushReplacement(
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
                    stops: [0.3, 0.6, 1.0],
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
