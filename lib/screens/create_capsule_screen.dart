import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../models/capsule.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import '../services/storage_service.dart';

class CreateCapsuleScreen extends StatefulWidget {
  final Capsule? capsule; // For editing existing capsule
  
  const CreateCapsuleScreen({super.key, this.capsule});

  @override
  State<CreateCapsuleScreen> createState() => _CreateCapsuleScreenState();
}

class _CreateCapsuleScreenState extends State<CreateCapsuleScreen>
    with SingleTickerProviderStateMixin {
  int _currentStep = 0;
  late AnimationController _animationController;

  // Step 1 controllers
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'Personal';

  // Step 2 controllers
  DateTime _unlockDate = DateTime.now().add(const Duration(days: 365));
  TimeOfDay _unlockTime = const TimeOfDay(hour: 9, minute: 0);
  final List<String> _recipients = [];
  bool _notifyOnUnlock = true;
  
  // Validation states
  String? _nameError;
  String? _descriptionError;

  // Step 3 state
  final List<XFile> _photos = [];
  final List<XFile> _videos = [];
  bool _hasVoiceRecording = false;
  final ImagePicker _picker = ImagePicker();
  
  // Existing media from database (when editing)
  final List<Map<String, dynamic>> _existingPhotos = [];
  final List<Map<String, dynamic>> _existingVideos = [];
  final List<String> _mediaToDelete = []; // IDs of media to delete

  final List<Map<String, dynamic>> _categories = [
    {'icon': 'assets/icons/cake.svg', 'label': 'Personal'},
    {'icon': 'assets/icons/school.svg', 'label': 'Education'},
    {'icon': 'assets/icons/work.svg', 'label': 'Career'},
    {'icon': 'assets/icons/favorite.svg', 'label': 'Relationships'},
    {'icon': 'assets/icons/target.svg', 'label': 'Goals'},
    {'icon': 'assets/icons/celebration.svg', 'label': 'Celebration'},
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    // If editing, load full capsule data from database
    if (widget.capsule != null) {
      _loadCapsuleData();
    }
  }

  Future<void> _loadCapsuleData() async {
    if (widget.capsule == null) return;

    try {
      // Fetch full capsule details from database
      final capsuleData = await DatabaseService.getCapsuleWithDetails(widget.capsule!.id);
      
      if (capsuleData != null && mounted) {
        // Populate basic info
        _nameController.text = capsuleData['title'] ?? '';
        _descriptionController.text = capsuleData['description'] ?? '';
        
        // Parse unlock date and time
        final unlockDateTime = DateTime.parse(capsuleData['unlock_date']);
        _unlockDate = unlockDateTime;
        _unlockTime = TimeOfDay(
          hour: unlockDateTime.hour,
          minute: unlockDateTime.minute,
        );
        
        // Load existing media
        final media = capsuleData['media'] as List<dynamic>? ?? [];
        _existingPhotos.clear();
        _existingVideos.clear();
        
        for (final item in media) {
          final mediaType = item['media_type'] as String;
          if (mediaType == 'photo') {
            _existingPhotos.add(item);
          } else if (mediaType == 'video') {
            _existingVideos.add(item);
          }
        }
        
        debugPrint('✅ Loaded ${_existingPhotos.length} photos and ${_existingVideos.length} videos');
        
        // Load recipients
        try {
          final recipients = await DatabaseService.getCapsuleRecipients(widget.capsule!.id);
          _recipients.clear();
          
          for (final recipient in recipients) {
            // Get the recipient's email using the RPC function
            final recipientUserId = recipient['recipient_user_id'] as String;
            final email = await DatabaseService.getUserEmailById(recipientUserId);
            
            if (email != null && !_recipients.contains(email)) {
              _recipients.add(email);
              debugPrint('✅ Loaded recipient: $email');
            }
          }
          
          debugPrint('✅ Loaded ${_recipients.length} recipients total');
        } catch (e) {
          debugPrint('⚠️ Error loading recipients: $e');
          // Continue without recipients
        }
        
        setState(() {});
        
        debugPrint('✅ Loaded capsule data for editing');
      }
    } catch (e) {
      debugPrint('❌ Error loading capsule data: $e');
      // Still allow editing with basic info from widget.capsule
      setState(() {
        _nameController.text = widget.capsule!.title;
        _unlockDate = widget.capsule!.unlockDate;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() {
    setState(() {
      _nameError = null;
      _descriptionError = null;
    });

    if (_currentStep == 0) {
      // Validate Step 1
      bool isValid = true;
      
      if (_nameController.text.trim().isEmpty) {
        setState(() {
          _nameError = 'Please enter a capsule name';
        });
        isValid = false;
      } else if (_nameController.text.trim().length < 3) {
        setState(() {
          _nameError = 'Name must be at least 3 characters';
        });
        isValid = false;
      }
      
      if (_descriptionController.text.trim().isEmpty) {
        setState(() {
          _descriptionError = 'Please enter a description';
        });
        isValid = false;
      } else if (_descriptionController.text.trim().length < 10) {
        setState(() {
          _descriptionError = 'Description must be at least 10 characters';
        });
        isValid = false;
      }
      
      return isValid;
    } else if (_currentStep == 1) {
      // Validate Step 2
      final now = DateTime.now();
      final selectedDateTime = DateTime(
        _unlockDate.year,
        _unlockDate.month,
        _unlockDate.day,
        _unlockTime.hour,
        _unlockTime.minute,
      );
      
      if (selectedDateTime.isBefore(now)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Unlock date must be in the future'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
      
      return true;
    }
    
    return true;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) {
      return;
    }
    
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
      _animationController.forward(from: 0);
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  Future<void> _pickPhotos() async {
    try {
      final totalPhotos = _photos.length + _existingPhotos.length;
      if (totalPhotos >= 20) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maximum 20 photos allowed')),
        );
        return;
      }

      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          final remaining = 20 - totalPhotos;
          _photos.addAll(images.take(remaining));
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking photos: $e')),
      );
    }
  }

  void _removeExistingMedia(String mediaId, bool isVideo) {
    setState(() {
      _mediaToDelete.add(mediaId);
      if (isVideo) {
        _existingVideos.removeWhere((m) => m['id'] == mediaId);
      } else {
        _existingPhotos.removeWhere((m) => m['id'] == mediaId);
      }
    });
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final XFile? video = await _picker.pickVideo(source: source);
      if (video != null) {
        setState(() {
          _videos.add(video);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking video: $e')),
      );
    }
  }

  void _showVideoSourceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        title: const Text(
          'Add Video',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: SvgPicture.asset(
                'assets/icons/video.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF9D7FEA),
                  BlendMode.srcIn,
                ),
              ),
              title: const Text(
                'Record Video',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.camera);
              },
            ),
            ListTile(
              leading: SvgPicture.asset(
                'assets/icons/video.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF9D7FEA),
                  BlendMode.srcIn,
                ),
              ),
              title: const Text(
                'Choose from Gallery',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickVideo(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddRecipientDialog() {
    final emailController = TextEditingController();
    String? emailError;
    bool isVerifying = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1a1a2e),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.white.withOpacity(0.2)),
            ),
            title: const Text(
              'Add Recipient',
              style: TextStyle(color: Colors.white),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter email address of a registered TimeVault user:',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: emailController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.emailAddress,
                  enabled: !isVerifying,
                  decoration: InputDecoration(
                    hintText: 'friend@example.com',
                    hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.3),
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SvgPicture.asset(
                        'assets/icons/email.svg',
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                          Colors.white.withOpacity(0.5),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    suffixIcon: isVerifying
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF6B4CE6),
                              ),
                            ),
                          )
                        : null,
                    errorText: emailError,
                  ),
                  onChanged: (value) {
                    setDialogState(() {
                      emailError = null;
                    });
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isVerifying ? null : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                ),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isVerifying
                    ? null
                    : () async {
                        final email = emailController.text.trim();
                        
                        // Validate email format
                        if (email.isEmpty) {
                          setDialogState(() {
                            emailError = 'Please enter an email';
                          });
                          return;
                        }
                        
                        if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
                          setDialogState(() {
                            emailError = 'Please enter a valid email';
                          });
                          return;
                        }
                        
                        // Check if current user's email
                        final currentUserEmail = SupabaseService.currentUser?.email;
                        if (email == currentUserEmail) {
                          setDialogState(() {
                            emailError = 'You cannot add yourself as a recipient';
                          });
                          return;
                        }
                        
                        if (_recipients.contains(email)) {
                          setDialogState(() {
                            emailError = 'This email is already added';
                          });
                          return;
                        }
                        
                        // Verify email exists in Supabase
                        setDialogState(() {
                          isVerifying = true;
                          emailError = null;
                        });
                        
                        try {
                          // Since we can't directly query auth.users, we'll just add the email
                          // and let the backend handle validation when sealing the capsule
                          // For now, we'll accept any valid email format
                          
                          setState(() {
                            _recipients.add(email);
                          });
                          
                          if (!mounted) return;
                          Navigator.pop(context);
                          
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ Added $email as recipient'),
                              backgroundColor: const Color(0xFF6B4CE6),
                            ),
                          );
                        } catch (e) {
                          debugPrint('Error verifying email: $e');
                          setDialogState(() {
                            isVerifying = false;
                            emailError = 'Could not verify email. Please try again.';
                          });
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6B4CE6),
                  foregroundColor: Colors.white,
                ),
                child: isVerifying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _removeRecipient(String email) {
    setState(() {
      _recipients.remove(email);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed $email'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Future<void> _sealCapsule() async {
    // Final validation
    if (!_validateCurrentStep()) {
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        title: const Text(
          'Seal Capsule?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Once sealed, you cannot modify this capsule until it unlocks.',
          style: TextStyle(color: Colors.white.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Capture navigator and scaffold messenger before async operations
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              
              navigator.pop(); // Close confirmation dialog
              
              // Show loading dialog
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF6B4CE6),
                  ),
                ),
              );
              
              try {
                final userId = SupabaseService.currentUser?.id;
                if (userId == null) {
                  throw Exception('User not authenticated');
                }
                
                // Combine date and time
                final unlockDateTime = DateTime(
                  _unlockDate.year,
                  _unlockDate.month,
                  _unlockDate.day,
                  _unlockTime.hour,
                  _unlockTime.minute,
                );
                
                // Create or update capsule
                Map<String, dynamic> capsuleData;
                
                if (widget.capsule != null) {
                  // Update existing capsule
                  await DatabaseService.updateCapsule(
                    capsuleId: widget.capsule!.id,
                    title: _nameController.text.trim(),
                    description: _descriptionController.text.trim(),
                    unlockDate: unlockDateTime,
                  );
                  capsuleData = {'id': widget.capsule!.id};
                } else {
                  // Create new capsule
                  capsuleData = await DatabaseService.createCapsule(
                    userId: userId,
                    title: _nameController.text.trim(),
                    description: _descriptionController.text.trim(),
                    unlockDate: unlockDateTime,
                  );
                }
                
                final capsuleId = capsuleData['id'];
                
                debugPrint('✅ Capsule created/updated: $capsuleId');
                
                // Delete marked media
                if (_mediaToDelete.isNotEmpty) {
                  debugPrint('🗑️ Deleting ${_mediaToDelete.length} media items...');
                  for (final mediaId in _mediaToDelete) {
                    try {
                      await DatabaseService.deleteCapsuleMedia(mediaId);
                    } catch (e) {
                      debugPrint('❌ Error deleting media $mediaId: $e');
                    }
                  }
                }
                
                // Upload new photos to storage
                if (_photos.isNotEmpty) {
                  debugPrint('📸 Uploading ${_photos.length} new photos...');
                  final photoPaths = await StorageService.uploadMultipleFiles(
                    userId: userId,
                    capsuleId: capsuleId,
                    files: _photos,
                    fileType: 'photo',
                  );
                  
                  // Save photo paths to database
                  for (final path in photoPaths) {
                    await DatabaseService.addCapsuleMedia(
                      capsuleId: capsuleId,
                      mediaType: 'photo',
                      fileUrl: path, // Store file path, not URL
                    );
                  }
                  debugPrint('✅ Uploaded ${photoPaths.length} photos');
                }
                
                // Upload new videos to storage
                if (_videos.isNotEmpty) {
                  debugPrint('🎥 Uploading ${_videos.length} new videos...');
                  final videoPaths = await StorageService.uploadMultipleFiles(
                    userId: userId,
                    capsuleId: capsuleId,
                    files: _videos,
                    fileType: 'video',
                  );
                  
                  // Save video paths to database
                  for (final path in videoPaths) {
                    await DatabaseService.addCapsuleMedia(
                      capsuleId: capsuleId,
                      mediaType: 'video',
                      fileUrl: path, // Store file path, not URL
                    );
                  }
                  debugPrint('✅ Uploaded ${videoPaths.length} videos');
                }
                
                // Add recipients
                if (_recipients.isNotEmpty) {
                  debugPrint('👥 Adding ${_recipients.length} recipients...');
                  try {
                    await DatabaseService.addCapsuleRecipients(
                      capsuleId: capsuleId,
                      sharedByUserId: userId,
                      recipientEmails: _recipients,
                    );
                    debugPrint('✅ Added recipients successfully');
                  } catch (e) {
                    debugPrint('❌ Error adding recipients: $e');
                    // Don't fail the whole operation if recipients fail
                  }
                }
                
                if (!mounted) return;
                
                // Close loading dialog
                navigator.pop();
                
                // Show success message
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(widget.capsule != null 
                        ? 'Capsule updated successfully! ✨' 
                        : 'Capsule sealed successfully! 🎉'),
                    backgroundColor: const Color(0xFF6B4CE6),
                  ),
                );
                
                // Return to dashboard with success flag
                navigator.pop(true);
              } catch (e) {
                debugPrint('❌ Error sealing capsule: $e');
                
                if (!mounted) return;
                
                // Close loading dialog
                navigator.pop();
                
                // Show error message
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text('Error: ${e.toString()}'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B4CE6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Seal It'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _getGradientColors(),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildProgressIndicator(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _buildCurrentStep(),
                ),
              ),
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  List<Color> _getGradientColors() {
    switch (_currentStep) {
      case 0:
        return [
          const Color(0xFF1a0033),
          const Color(0xFF2d1b4e),
          const Color(0xFF1a0033),
        ];
      case 1:
        return [
          const Color(0xFF2d1b4e),
          const Color(0xFF1a0033),
          const Color(0xFF2d1b4e),
        ];
      case 2:
        return [
          const Color(0xFF1a0033),
          const Color(0xFF2d1b4e),
          const Color(0xFF1a0033),
        ];
      default:
        return [
          const Color(0xFF1a0033),
          const Color(0xFF2d1b4e),
        ];
    }
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: SvgPicture.asset(
              'assets/icons/close.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
          ),
          const Spacer(),
          Text(
            'Step ${_currentStep + 1} of 3',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: List.generate(3, (index) {
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: index <= _currentStep
                          ? const LinearGradient(
                              colors: [Color(0xFF6B4CE6), Color(0xFF9D7FEA)],
                            )
                          : null,
                      color: index > _currentStep
                          ? Colors.white.withOpacity(0.2)
                          : null,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (index < 2) const SizedBox(width: 8),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildStep1();
      case 1:
        return _buildStep2();
      case 2:
        return _buildStep3();
      default:
        return _buildStep1();
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Center(
          child: SvgPicture.asset(
            'assets/icons/edit_note.svg',
            width: 64,
            height: 64,
            colorFilter: const ColorFilter.mode(
              Color(0xFF9D7FEA),
              BlendMode.srcIn,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            widget.capsule != null ? 'Edit Capsule' : 'Capsule Details',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'What are you preserving?',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ),
        const SizedBox(height: 40),
        _buildLabel('Capsule Name *'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _nameController,
          hintText: 'My Future Self',
          iconPath: 'assets/icons/label.svg',
          errorText: _nameError,
        ),
        const SizedBox(height: 24),
        _buildLabel('Description *'),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _descriptionController,
          hintText: 'A letter to my future self with goals and dreams...',
          iconPath: 'assets/icons/description.svg',
          maxLines: 4,
          maxLength: 500,
          errorText: _descriptionError,
        ),
        const SizedBox(height: 8),
        Text(
          '${_descriptionController.text.length}/500 characters',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 32),
        _buildLabel('Category'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _categories.map((category) {
            final isSelected = _selectedCategory == category['label'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = category['label'];
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFF6B4CE6), Color(0xFF9D7FEA)],
                        )
                      : null,
                  color: isSelected ? null : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF9D7FEA)
                        : Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      category['icon'],
                      width: 20,
                      height: 20,
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      category['label'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Center(
          child: SvgPicture.asset(
            'assets/icons/time.svg',
            width: 64,
            height: 64,
            colorFilter: const ColorFilter.mode(
              Color(0xFF9D7FEA),
              BlendMode.srcIn,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'Unlock Timing',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'When should this capsule open?',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ),
        const SizedBox(height: 40),
        _buildLabel('Unlock Date'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _unlockDate,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 3650)),
              builder: (context, child) {
                return Theme(
                  data: ThemeData.dark().copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: Color(0xFF6B4CE6),
                      surface: Color(0xFF1a1a2e),
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (date != null) {
              setState(() {
                _unlockDate = date;
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/calendar.svg',
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9D7FEA),
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_unlockDate.day}/${_unlockDate.month}/${_unlockDate.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        _buildLabel('Unlock Time'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            final time = await showTimePicker(
              context: context,
              initialTime: _unlockTime,
              builder: (context, child) {
                return Theme(
                  data: ThemeData.dark().copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: Color(0xFF6B4CE6),
                      surface: Color(0xFF1a1a2e),
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (time != null) {
              setState(() {
                _unlockTime = time;
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/time.svg',
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9D7FEA),
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _unlockTime.format(context),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        _buildLabel('Recipients (Optional)'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_recipients.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'No recipients added yet. The capsule will only be visible to you.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 13,
                    ),
                  ),
                )
              else
                ..._recipients.map((email) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6B4CE6).withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: SvgPicture.asset(
                              'assets/icons/person.svg',
                              width: 18,
                              height: 18,
                              colorFilter: const ColorFilter.mode(
                                Color(0xFF9D7FEA),
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              email,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: SvgPicture.asset(
                              'assets/icons/close.svg',
                              width: 20,
                              height: 20,
                              colorFilter: const ColorFilter.mode(
                                Colors.red,
                                BlendMode.srcIn,
                              ),
                            ),
                            onPressed: () => _removeRecipient(email),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    )),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _showAddRecipientDialog,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/group_add.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Add Recipient'),
                    ],
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: const Color(0xFF9D7FEA).withOpacity(0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: _notifyOnUnlock,
                onChanged: (value) {
                  setState(() {
                    _notifyOnUnlock = value ?? true;
                  });
                },
                activeColor: const Color(0xFF6B4CE6),
              ),
              const SizedBox(width: 8),
              SvgPicture.asset(
                'assets/icons/notification.svg',
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  Colors.white.withOpacity(0.9),
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Notify me when capsule unlocks',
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
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Center(
          child: SvgPicture.asset(
            'assets/icons/capsule_box.svg',
            width: 64,
            height: 64,
            colorFilter: const ColorFilter.mode(
              Color(0xFF9D7FEA),
              BlendMode.srcIn,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'Capsule Contents',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Fill your capsule with memories',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ),
        const SizedBox(height: 40),
        _buildContentOption(
          iconPath: 'assets/icons/edit_note.svg',
          title: 'Add Text Message',
          subtitle: 'Write a letter...',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Text editor coming soon')),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildContentOption(
          iconPath: 'assets/icons/photo_library.svg',
          title: 'Add Photos',
          subtitle: 'Upload up to 20 photos',
          trailing: (_photos.isNotEmpty || _existingPhotos.isNotEmpty)
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B4CE6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_photos.length + _existingPhotos.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
          onTap: _pickPhotos,
        ),
        if (_photos.isNotEmpty || _existingPhotos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _existingPhotos.length + _photos.length + 1,
              itemBuilder: (context, index) {
                // Show existing photos first
                if (index < _existingPhotos.length) {
                  return _buildExistingMediaPreview(
                    _existingPhotos[index],
                    isVideo: false,
                  );
                }
                // Then new photos
                final newPhotoIndex = index - _existingPhotos.length;
                if (newPhotoIndex < _photos.length) {
                  return _buildMediaPreview(
                    _photos[newPhotoIndex],
                    newPhotoIndex,
                    isVideo: false,
                  );
                }
                // Add button at the end
                return _buildAddMediaBox(onTap: _pickPhotos);
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildContentOption(
          iconPath: 'assets/icons/videocam.svg',
          title: 'Add Videos',
          subtitle: 'Record or upload videos',
          trailing: (_videos.isNotEmpty || _existingVideos.isNotEmpty)
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B4CE6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_videos.length + _existingVideos.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
          onTap: () => _showVideoSourceDialog(),
        ),
        if (_videos.isNotEmpty || _existingVideos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _existingVideos.length + _videos.length + 1,
              itemBuilder: (context, index) {
                // Show existing videos first
                if (index < _existingVideos.length) {
                  return _buildExistingMediaPreview(
                    _existingVideos[index],
                    isVideo: true,
                  );
                }
                // Then new videos
                final newVideoIndex = index - _existingVideos.length;
                if (newVideoIndex < _videos.length) {
                  return _buildMediaPreview(
                    _videos[newVideoIndex],
                    newVideoIndex,
                    isVideo: true,
                  );
                }
                // Add button at the end
                return _buildAddMediaBox(onTap: _showVideoSourceDialog);
              },
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildContentOption(
          iconPath: 'assets/icons/mic.svg',
          title: 'Add Voice Recording',
          subtitle: 'Record 3:00 minute message',
          trailing: _hasVoiceRecording
              ? SvgPicture.asset(
                  'assets/icons/check_circle.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(
                    Colors.green,
                    BlendMode.srcIn,
                  ),
                )
              : null,
          onTap: () {
            setState(() {
              _hasVoiceRecording = true;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Voice recorder coming soon')),
            );
          },
        ),
      ],
    );
  }

  Widget _buildContentOption({
    required String iconPath,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B4CE6), Color(0xFF9D7FEA)],
                ),
                borderRadius: BorderRadius.circular(12),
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
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing,
            const SizedBox(width: 8),
            SvgPicture.asset(
              'assets/icons/arrow_forward_ios.svg',
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                Colors.white.withOpacity(0.5),
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaPreview(XFile file, int index, {bool isVideo = false}) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: isVideo
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: Colors.black87,
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/videocam.svg',
                            width: 30,
                            height: 30,
                            colorFilter: const ColorFilter.mode(
                              Colors.white54,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                          ),
                          child: SvgPicture.asset(
                            'assets/icons/play_arrow.svg',
                            width: 24,
                            height: 24,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                      // Badge to show it's a new video
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'New',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Image.file(
                    File(file.path),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return SvgPicture.asset(
                        'assets/icons/image.svg',
                        width: 40,
                        height: 40,
                        colorFilter: ColorFilter.mode(
                          Colors.white.withOpacity(0.5),
                          BlendMode.srcIn,
                        ),
                      );
                    },
                  ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (isVideo) {
                    _videos.removeAt(index);
                  } else {
                    _photos.removeAt(index);
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: SvgPicture.asset(
                  'assets/icons/close.svg',
                  width: 16,
                  height: 16,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddMediaBox({VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF6B4CE6).withOpacity(0.5),
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: SvgPicture.asset(
          'assets/icons/add.svg',
          width: 40,
          height: 40,
          colorFilter: const ColorFilter.mode(
            Color(0xFF9D7FEA),
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }

  Widget _buildExistingMediaPreview(Map<String, dynamic> media, {bool isVideo = false}) {
    final fileUrl = media['file_url'] as String;
    final mediaId = media['id'] as String;
    
    debugPrint('🔍 Loading media: $fileUrl');
    
    // Check if it's a full URL or a file path
    final isFullUrl = fileUrl.startsWith('http');
    final filePath = isFullUrl 
        ? fileUrl.split('/').sublist(fileUrl.split('/').indexOf('capsule-media') + 1).join('/')
        : fileUrl;
    
    debugPrint('📁 Extracted path: $filePath');
    
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: isVideo
                ? FutureBuilder<String>(
                    future: StorageService.getSignedUrl(filePath),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF6B4CE6),
                            ),
                          ),
                        );
                      }
                      
                      if (snapshot.hasError || !snapshot.hasData) {
                        debugPrint('❌ Error loading video from path: $filePath');
                        
                        // If it's a full URL, show video icon with URL
                        if (isFullUrl) {
                          return Container(
                            color: Colors.black54,
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/icons/play_arrow.svg',
                                width: 40,
                                height: 40,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          );
                        }
                        
                        return Container(
                          color: Colors.black54,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset(
                                'assets/icons/videocam.svg',
                                width: 30,
                                height: 30,
                                colorFilter: ColorFilter.mode(
                                  Colors.white.withOpacity(0.5),
                                  BlendMode.srcIn,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Not found',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      
                      // For video, show a black background with play icon
                      // In a full implementation, you'd generate a thumbnail
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            color: Colors.black87,
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/icons/videocam.svg',
                                width: 30,
                                height: 30,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white54,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.6),
                                shape: BoxShape.circle,
                              ),
                              child: SvgPicture.asset(
                                'assets/icons/play_arrow.svg',
                                width: 24,
                                height: 24,
                                colorFilter: const ColorFilter.mode(
                                  Colors.white,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  )
                : FutureBuilder<String>(
                    future: StorageService.getSignedUrl(filePath),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF6B4CE6),
                          ),
                        );
                      }
                      
                      if (snapshot.hasError || !snapshot.hasData) {
                        debugPrint('❌ Error loading image from path: $filePath');
                        debugPrint('❌ Original URL: $fileUrl');
                        debugPrint('❌ Error: ${snapshot.error}');
                        
                        // If it's a full URL, try to display it directly
                        if (isFullUrl) {
                          debugPrint('🔄 Trying direct URL access...');
                          return Image.network(
                            fileUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SvgPicture.asset(
                                    'assets/icons/broken_image.svg',
                                    width: 30,
                                    height: 30,
                                    colorFilter: ColorFilter.mode(
                                      Colors.white.withOpacity(0.5),
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '404',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }
                        
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              'assets/icons/image.svg',
                              width: 30,
                              height: 30,
                              colorFilter: ColorFilter.mode(
                                Colors.white.withOpacity(0.5),
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Not found',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        );
                      }
                      
                      return Image.network(
                        snapshot.data!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF6B4CE6),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          debugPrint('❌ Error displaying image: $error');
                          return SvgPicture.asset(
                            'assets/icons/broken_image.svg',
                            width: 40,
                            height: 40,
                            colorFilter: ColorFilter.mode(
                              Colors.white.withOpacity(0.5),
                              BlendMode.srcIn,
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          if (isVideo)
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: SvgPicture.asset(
                  'assets/icons/play_arrow.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          // Badge to indicate it's existing media
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF6B4CE6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Saved',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: () => _removeExistingMedia(mediaId, isVideo),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: SvgPicture.asset(
                  'assets/icons/close.svg',
                  width: 16,
                  height: 16,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a2e),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _previousStep,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(
                      color: Colors.white.withOpacity(0.3),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6B4CE6), Color(0xFF9D7FEA)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B4CE6).withOpacity(0.5),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _currentStep < 2 ? _nextStep : _sealCapsule,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentStep < 2 
                            ? 'Next' 
                            : (widget.capsule != null ? 'Update Capsule' : 'Seal Capsule'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SvgPicture.asset(
                        _currentStep < 2
                            ? 'assets/icons/arrow_forward.svg'
                            : 'assets/icons/lock.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.white.withOpacity(0.9),
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required String iconPath,
    int maxLines = 1,
    int? maxLength,
    String? errorText,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: Colors.white.withOpacity(0.3),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: errorText != null ? Colors.red : Colors.white.withOpacity(0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: errorText != null ? Colors.red : Colors.white.withOpacity(0.2),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: errorText != null ? Colors.red : const Color(0xFF6B4CE6),
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: SvgPicture.asset(
            iconPath,
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              errorText != null ? Colors.red : Colors.white.withOpacity(0.5),
              BlendMode.srcIn,
            ),
          ),
        ),
        errorText: errorText,
        errorStyle: const TextStyle(
          color: Colors.red,
          fontSize: 12,
        ),
        counterStyle: TextStyle(
          color: Colors.white.withOpacity(0.6),
        ),
      ),
      onChanged: (value) {
        setState(() {
          // Clear error when user starts typing
          if (controller == _nameController) {
            _nameError = null;
          } else if (controller == _descriptionController) {
            _descriptionError = null;
          }
        });
      },
    );
  }
}
