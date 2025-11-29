import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/activity.dart';
import '../utils/app_colors.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import 'create_capsule_screen.dart';

class ActivityTimelineScreen extends StatefulWidget {
  const ActivityTimelineScreen({super.key});

  @override
  State<ActivityTimelineScreen> createState() => _ActivityTimelineScreenState();
}

class _ActivityTimelineScreenState extends State<ActivityTimelineScreen> {
  String selectedFilter = 'All';
  final List<String> filters = ['All', 'Capsules', 'Unlocks', 'Memories', 'Social'];

  List<Activity> activities = [];
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final userId = SupabaseService.currentUser?.id;
      if (userId == null) {
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      // Fetch activities and stats in parallel
      final results = await Future.wait([
        DatabaseService.getActivityLog(userId, limit: 100),
        DatabaseService.getUserStats(userId),
      ]);

      final activitiesData = results[0] as List<Map<String, dynamic>>;
      final stats = results[1] as Map<String, dynamic>;

      // Convert to Activity model
      final loadedActivities = activitiesData.map((data) {
        return Activity.fromSupabase(data);
      }).toList();

      setState(() {
        activities = loadedActivities;
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading activities: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadData,
            ),
          ),
        );
      }
    }
  }

  List<Activity> get filteredActivities {
    if (selectedFilter == 'All') return activities;
    
    return activities.where((activity) {
      switch (selectedFilter) {
        case 'Capsules':
          return activity.type == ActivityType.created || 
                 activity.type == ActivityType.updated ||
                 activity.type == ActivityType.deleted;
        case 'Unlocks':
          return activity.type == ActivityType.unlocked;
        case 'Memories':
          return activity.type == ActivityType.unlocked;
        case 'Social':
          return activity.type == ActivityType.created || 
                 activity.type == ActivityType.unlocked;
        default:
          return true;
      }
    }).toList();
  }

  Map<String, List<Activity>> get groupedActivities {
    final Map<String, List<Activity>> grouped = {};
    final now = DateTime.now();
    
    for (var activity in filteredActivities) {
      String groupKey;
      final difference = now.difference(activity.timestamp);
      
      if (difference.inHours < 24) {
        groupKey = 'TODAY';
      } else if (difference.inDays == 1) {
        groupKey = 'YESTERDAY';
      } else if (difference.inDays < 7) {
        groupKey = 'THIS WEEK';
      } else if (difference.inDays < 30) {
        groupKey = 'LAST MONTH';
      } else {
        groupKey = 'EARLIER';
      }
      
      grouped.putIfAbsent(groupKey, () => []);
      grouped[groupKey]!.add(activity);
    }
    
    return grouped;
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
                    color: Colors.white,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  color: Colors.white,
                  backgroundColor: AppColors.primaryPurple,
                  child: Column(
                    children: [
                      _buildHeader(),
                      if (activities.isNotEmpty) ...[
                        _buildStatsCard(),
                        _buildFilterButtons(),
                      ],
                      Expanded(
                        child: activities.isNotEmpty
                            ? _buildTimeline()
                            : _buildEmptyState(),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/chart.svg',
                width: 32,
                height: 32,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFFFB347),
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Activity Timeline',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Your capsule journey',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    final totalCapsules = _stats?['total_capsules'] ?? 0;
    final lockedCapsules = _stats?['locked_capsules'] ?? 0;
    final unlockedCapsules = _stats?['unlocked_capsules'] ?? 0;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/chart.svg',
                width: 18,
                height: 18,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Your Preservation Stats',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('assets/icons/capsule_locked.svg', '$lockedCapsules', 'capsules\nwaiting'),
              _buildStatItem('assets/icons/capsule_box.svg', '$totalCapsules', 'total\ncapsules'),
              _buildStatItem('assets/icons/capsule_unlocked.svg', '$unlockedCapsules', 'capsules\nunlocked'),
              _buildStatItem('assets/icons/edit.svg', '${activities.length}', 'total\nactivities'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String iconPath, String value, String label) {
    return Column(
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
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withOpacity(0.7),
            height: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterButtons() {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = selectedFilter == filter;
          
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilterChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  selectedFilter = filter;
                });
              },
              backgroundColor: Colors.white.withOpacity(0.1),
              selectedColor: Colors.white.withOpacity(0.3),
              labelStyle: TextStyle(
                color: Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              side: BorderSide(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimeline() {
    final grouped = groupedActivities;
    
    if (grouped.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(40),
        children: [
          Center(
            child: Column(
              children: [
                SvgPicture.asset(
                  'assets/icons/capsule_box.svg',
                  width: 60,
                  height: 60,
                  colorFilter: ColorFilter.mode(
                    Colors.white.withOpacity(0.5),
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'No activities match this filter',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: grouped.length * 2, // Headers + activities
      itemBuilder: (context, index) {
        if (index.isEven) {
          // Date header
          final groupKey = grouped.keys.elementAt(index ~/ 2);
          return _buildDateHeader(groupKey);
        } else {
          // Activities for this group
          final groupKey = grouped.keys.elementAt(index ~/ 2);
          final groupActivities = grouped[groupKey]!;
          return Column(
            children: groupActivities.map((activity) {
              return _buildActivityCard(activity);
            }).toList(),
          );
        }
      },
    );
  }

  Widget _buildDateHeader(String date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/arrow_right.svg',
            width: 20,
            height: 20,
            colorFilter: const ColorFilter.mode(
              Colors.white,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            date,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1,
              color: Colors.white.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(Activity activity) {
    return GestureDetector(
      onTap: () {
        // Navigate to capsule details - would need actual capsule data
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('View capsule: ${activity.description}'),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _getActivityColor(activity.type),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _getActivityColor(activity.type),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SvgPicture.asset(
                    activity.iconPath ?? _getIconPathForType(activity.type),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                      _getIconColor(activity.type),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    activity.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              activity.description,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            if (activity.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                activity.subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ],
            if (activity.details != null && activity.details!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                activity.details!,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.8),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              _formatTimestamp(activity.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getActivityColor(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return Colors.blue.withOpacity(0.3);
      case ActivityType.unlocked:
        return Colors.green.withOpacity(0.3);
      case ActivityType.updated:
        return Colors.purple.withOpacity(0.3);
      case ActivityType.deleted:
        return Colors.red.withOpacity(0.3);
    }
  }

  String _getIconPathForType(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return 'assets/icons/add_circle.svg';
      case ActivityType.unlocked:
        return 'assets/icons/capsule_unlocked.svg';
      case ActivityType.updated:
        return 'assets/icons/edit.svg';
      case ActivityType.deleted:
        return 'assets/icons/delete.svg';
    }
  }

  Color _getIconColor(ActivityType type) {
    switch (type) {
      case ActivityType.created:
        return const Color(0xFF4ECDC4);
      case ActivityType.unlocked:
        return const Color(0xFFFFB347);
      case ActivityType.updated:
        return const Color(0xFF6B4CE6);
      case ActivityType.deleted:
        return const Color(0xFFFF6B6B);
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
  }

  Widget _buildEmptyState() {
    return ListView(
      padding: const EdgeInsets.all(40),
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 60),
            SvgPicture.asset(
              'assets/icons/capsule_box.svg',
              width: 80,
              height: 80,
              colorFilter: ColorFilter.mode(
                Colors.white.withOpacity(0.5),
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Activity Yet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your timeline will fill up as you create and unlock capsules. Start your first one!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.8),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateCapsuleScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryPurple,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                'Create My First Capsule',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
