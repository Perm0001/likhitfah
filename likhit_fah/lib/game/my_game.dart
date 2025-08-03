// lib/game/my_game.dart
import 'dart:math'; // For Random
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/events.dart'; // For TapCallbacks and KeyboardEvents
import 'package:flutter/material.dart'; // For TextPaint and Colors
import 'package:flutter/foundation.dart'; // For debugPrint
import 'package:flutter/painting.dart' as painting; // Import painting to use TextPainter
import 'package:flutter/services.dart'; // ✅ Import สำหรับ LogicalKeyboardKey, KeyEvent, KeyDownEvent, KeyUpEvent

// Import Components that are created manually
import 'package:likhit_fah/game/dialog_box_component.dart';
import 'package:likhit_fah/game/shimmering_particles_component.dart';
import 'package:likhit_fah/game/player_component.dart'; // ✅ Import PlayerComponent
import 'package:likhit_fah/game/basic_enemy_component.dart'; // ✅ Import BasicEnemyComponent
// Removed: import 'package:likhit_fah/game/control_button.dart'; // ❌ ถูกนำออก

// Enum สำหรับสถานะของเกม
enum GameState {
  storytelling, // กำลังแสดงเนื้อเรื่อง
  gameplay, // กำลังเล่นเกม (ควบคุมตัวละคร, สำรวจ)
  battle, // กำลังต่อสู้
  // อาจมีสถานะอื่น ๆ เช่น paused, gameOver, menu
}

// Main game class, using TapCallbacks for screen tapping and KeyboardEvents for keyboard input
class MyGame extends FlameGame with TapCallbacks, KeyboardEvents { // ✅ ใช้ TapCallbacks และ KeyboardEvents
  // Variables for main characters
  PlayerComponent? _player; // พระเอก
  SpriteComponent? heroine; // นางเอก

  // Variables for the three supporting characters
  PositionComponent? rival1; // คู่แข่ง 1
  PositionComponent? rival2; // คู่แข่ง 2
  PositionComponent? rival3; // คู่แข่ง 3

  // Background related variables
  SpriteComponent? _currentBackgroundSprite; // Current background image sprite
  RectangleComponent? _fallbackBackground; // Fallback gradient background if image fails

  // Asset loading status variable
  bool _isLoaded = false;
  GameState _currentGameState = GameState.storytelling; // ✅ เพิ่มสถานะเกมปัจจุบัน

  // Story system
  int _currentStoryChapter = 0; // Current chapter of the story
  bool _showingStory = false; // Status: currently showing story
  TextComponent? _storyText; // Component for story text
  RectangleComponent? _storyBackground; // Component for story text background
  RectangleComponent? _storyBorder; // Component for story text border
  TextComponent? _instructionText; // For instruction text in gameplay mode

  // Variables for effects (e.g., flash, darkening screen)
  final List<Component> _activeEffects = [];

  // ✅ Gameplay elements (control buttons removed, now keyboard based)
  BasicEnemyComponent? _currentEnemy; // ศัตรูตัวปัจจุบันในฉาก

  // Story data - based on your input
  final List<Map<String, String>> _storyChapters = [
    {
      'title': 'บทที่ 1: จุดเริ่มต้นแห่งรักแท้',
      'content': 'ในดินแดนอันสงบสุขของจีนโบราณ\nพระเอกและนางเอกได้พบรักกัน\nความรักของพวกเขางดงามจนเป็นที่อิจฉา\nของเหล่าเซียนและมนุษย์ทั่วไป...',
      'emotion': 'happy',
      'background_image': 'chapter1_background.jpg',
      'action_type': 'story', // ✅ Type of action to take after this story segment
    },
    {
      'title': 'บทที่ 2: เงาของโชคชะตา',
      'content': 'แต่แล้วคำทำนายโบราณก็ปรากฏขึ้น\nนางเอกจะต้องเผชิญกับโชคชะตาอันโหดร้าย\nและมีมือจากสวรรค์ที่จะมาพรากเธอไป\nพระเอกรู้สึกกังวลและตกใจอย่างมาก',
      'emotion': 'worried',
      'background_image': 'chapter2_background.jpg',
      'action_type': 'story',
    },
    {
      'title': 'บทที่ 3: ผู้รักในเงา',
      'content': 'ทั้งสามคนที่รักนางเอกแอบแฝงมาเป็นเวลานาน\nพวกเขาทั้งหมดต้องการปกป้องนางเอก\nแต่ทุกคนก็รู้ดีว่านางเอกรักเพียงพระเอกเท่านั้น\nความรักที่เศร้าและไม่มีทางตอบแทน...',
      'emotion': 'sad',
      'background_image': 'chapter3_background.jpg',
      'action_type': 'story',
    },
    {
      'title': 'บทที่ 4: วันแห่งโศกเศร้า',
      'content': 'วันหนึ่ง นางเอกถูกคนร้ายทำร้าย\nเธอป่วยหนักและใกล้จะเสียชีวิต\nพระเอกและเหล่าคู่แข่งต่างพยายามหาทางรักษา\nแต่ดูเหมือนจะไม่มีทางช่วยเหลือได้...',
      'emotion': 'despair',
      'background_image': 'chapter4_background.jpg',
      'action_type': 'battle', // ✅ Change to battle in this chapter
    },
    {
      'title': 'บทที่ 5: ทูตจากสวรรค์',
      'content': 'ขณะที่นางเอกใกล้จะตาย\nเหล่าเซียนจากสวรรค์ส่งทูตมาพาเธอไป\nพวกเขาอ้างว่านี่คือโชคชะตาที่หลีกเลี่ยงไม่ได้\nและนางเอกต้องไปกับพวกเขา',
      'emotion': 'mysterious',
      'background_image': 'chapter5_background.jpg',
      'action_type': 'story',
    },
    {
      'title': 'บทที่ 6: การต่อสู้ครั้งสุดท้าย',
      'content': 'พระเอกไม่ยอมปล่อยให้นางเอกไป\nเขาและเหล่าคู่แข่งต่างยืนหยัดต่อสู้กับกฎของสวรรค์\nเพื่อปกป้องความรักที่แท้จริง\nการต่อสู้_อันดุเดือดเริ่มขึ้น!',
      'emotion': 'battle',
      'background_image': 'chapter6_background.jpg',
      'action_type': 'battle', // ✅ เปลี่ยนเป็น battle ในบทนี้
    },
    {
      'title': 'บทที่ 7: การเสียสละอันยิ่งใหญ่',
      'content': 'ในที่สุด นางเอกตื่นขึ้นมาเพื่อทำการตัดสินใจครั้งสุดท้าย\nเธอต้องเลือกระหว่างการอยู่กับคนที่รัก\nหรือเสียสละตนเองเพื่อปกป้องทุกคน\nนี่คือบททดสอบความรักที่แท้จริง...',
      'emotion': 'sacrifice',
      'background_image': 'chapter7_background.jpg',
      'action_type': 'story',
    },
  ];

  // Character dialog data
  final Map<String, List<String>> _characterDialogs = {
    'hero': [
      'ข้าจะไม่ยอมปล่อยให้เจ้าไปไหน!',
      'ข้าจะต่อสู้กับโชคชะตาเพื่อเจ้า',
      'ไม่มีอะไรในโลกนี้ที่จะแยกเราออกจากกันได้!',
      'ข้าจะปกป้องเจ้าด้วยชีวิต!'
    ],
    'heroine': [
      'ข้ารักเจ้า แต่ข้าต้องเสียสละ...',
      'เพื่อปกป้องทุกคนที่ข้ารัก',
      'โปรดจำไว้ว่าข้ารักเจ้าเสมอ',
      'นี่อาจเป็นครั้งสุดท้ายที่เราได้อยู่ด้วยกัน'
    ],
    'rival1': [
      'ข้าจะปกป้องนางเอกด้วยชีวิต',
      'แม้ว่าเธอจะไม่ได้รักข้า',
      'ข้าเป็นเพื่อนสนิทเธอมาตั้งแต่เด็ก',
      'ข้าจะไม่ปล่อยให้ใครทำร้ายเธอ!'
    ],
    'rival2': [
      'ข้าเคยเป็นศัตรู แต่ตอนนี้ข้าจะยืนเคียงข้างพวกเจ้า',
      'เพื่อต่อสู้กับสวรรค์',
      'ความรักทำให้ข้าเปลี่ยนแปลง',
      'ข้าจะใช้พลังทั้งหมดเพื่อปกป้องเธอ!'
    ],
    'rival3': [
      'ข้าจะเฝ้ามองและปกป้องจากเบื้องหลัง',
      'ความรักของข้าไม่เรียกร้องสิ่งตอบแทน',
      'เพียงเห็นเธอมีความสุขก็เพียงพอแล้ว',
      'ข้าจะอยู่ในเงามืดเพื่อเธอเสมอ...'
    ]
  };

  @override
  Future<void> onLoad() async {
    debugPrint('MyGame: onLoad started.');

    // Add ShimmeringParticlesComponent for particle effect
    add(ShimmeringParticlesComponent(gameSize: size)); // Pass gameSize to particle component

    try {
      // Load main character images
      final heroSprite = await loadSprite('พระเอก2D.jpg');
      final heroineSprite = await loadSprite('นางเอก2D.jpg');

      // Create PlayerComponent for hero
      _player = PlayerComponent(
        sprite: heroSprite,
        size: Vector2(size.x * 0.2, size.y * 0.45), // Hero size 20% width, 45% height
        position: Vector2(size.x * 0.5, size.y * 0.8), // Position at center-bottom
      );
      add(_player!); // Add player to the game

      // Create component for heroine
      heroine = SpriteComponent(
        sprite: heroineSprite,
        size: Vector2(size.x * 0.2, size.y * 0.45), // Heroine size (same as hero)
        anchor: Anchor.bottomCenter,
        position: Vector2(size.x * 0.8, size.y * 0.95), // Position at 80% horizontal, near bottom
      );
      add(heroine!);

      // Try loading supporting characters
      await _loadRivalCharacters(); // ✅ จะเรียกใช้การโหลดรูปภาพคู่แข่งที่แก้ไขแล้ว

      // Create UI for story display (but not yet shown)
      _createStoryUI();

      _isLoaded = true; // Set status as loaded

      // Start showing the first story chapter after loading
      Future.delayed(Duration.zero, () {
        _showStory(0);
      });

      debugPrint('MyGame: onLoad completed. All characters and UI loaded.');
    } catch (e) {
      debugPrint('❌ Error during onLoad (loading assets or setup): $e');
      _isLoaded = true; // Allow game to run even if image loading fails
      _createPlaceholderCharacters(); // Create placeholder characters if images fail to load
      debugPrint('MyGame: Falling back to placeholder characters.');

      // If assets fail to load, try showing Story UI in case the problem is with character display
      Future.delayed(Duration.zero, () {
        _showStory(0);
      });
    }
  }

  // Load supporting characters (Rival 1, 2, 3)
  Future<void> _loadRivalCharacters() async {
    // ✅ แก้ไขชื่อไฟล์รูปภาพคู่แข่งให้ตรงกับที่คุณมีในโฟลเดอร์ assets/images/
    final List<String> rivalFileNames = [
      'rival1.jpg', // Image file for Rival 1
      'rival2.jpg', // Image file for Rival 2
      'rival3.jpg', // Image file for Rival 3
    ];

    for (int i = 0; i < rivalFileNames.length; i++) {
      try {
        final rivalSprite = await loadSprite(rivalFileNames[i]);
        final rivalComponent = SpriteComponent(
          sprite: rivalSprite,
          size: Vector2(size.x * 0.15, size.y * 0.4), // Size: 15% width, 40% height
          anchor: Anchor.bottomCenter,
          // Position supporting characters in the middle of hero and heroine
          // rival1: at 35%
          // rival2: at 50%
          // rival3: at 65%
          position: Vector2(size.x * (0.35 + (i * 0.15)), size.y * 0.95), // Near bottom
        );

        // Assign to the relevant variable
        if (i == 0) rival1 = rivalComponent;
        else if (i == 1) rival2 = rivalComponent;
        else if (i == 2) rival3 = rivalComponent;

        add(rivalComponent);
      } catch (e) {
        debugPrint('❌ Rival ${i + 1} sprite (${rivalFileNames[i]}) not found or failed to load, creating placeholder: $e');
        _createRivalPlaceholder(i + 1); // Create placeholder if image fails to load
      }
    }
  }

  // Create placeholder characters for supporting characters
  void _createRivalPlaceholder(int rivalNumber) {
    final colors = [Colors.brown, Colors.purple, Colors.grey]; // Colors for placeholder
    final rival = RectangleComponent(
      size: Vector2(size.x * 0.15, size.y * 0.4),
      position: Vector2(size.x * (0.35 + (rivalNumber - 1) * 0.15), size.y * 0.95), // Same position as Sprite
      paint: Paint()..color = colors[rivalNumber - 1].withOpacity(0.7),
      anchor: Anchor.bottomCenter,
    );

    // Add text to placeholder character
    final text = TextComponent(
      text: 'คู่แข่ง\n#$rivalNumber',
      position: Vector2(rival.size.x * 0.5, rival.size.y * 0.4), // Text position inside box
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          fontSize: 10,
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontFamily: 'Kanit', // Use Kanit for Placeholder text
        ),
      ),
    );
    rival.add(text);

    // Assign to the relevant variable (adjusted to support PositionComponent)
    if (rivalNumber == 1) rival1 = rival;
    else if (rivalNumber == 2) rival2 = rival;
    else if (rivalNumber == 3) rival3 = rival;

    add(rival);
  }

  // Create placeholder characters for main characters (if images fail to load)
  void _createPlaceholderCharacters() {
    if (_player == null) { // Use _player instead of hero
      _player = PlayerComponent( // Create PlayerComponent directly
        size: Vector2(size.x * 0.2, size.y * 0.45),
        position: Vector2(size.x * 0.5, size.y * 0.8), // Position at center-bottom
      );
      final heroText = TextComponent(
        text: 'พระเอก',
        position: Vector2(_player!.size.x * 0.5, _player!.size.y * 0.5),
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Kanit'),
        ),
      );
      _player!.add(heroText);
      add(_player!);
    }

    if (heroine == null) {
      heroine = SpriteComponent( // Change from RectangleComponent to SpriteComponent
        size: Vector2(size.x * 0.2, size.y * 0.45),
        position: Vector2(size.x * 0.8, size.y * 0.95), // Same position as Sprite
        // paint: Paint()..color = Colors.pink.withOpacity(0.7), // No paint if SpriteComponent
        anchor: Anchor.bottomCenter,
      );
      // If no sprite, use placeholder color
      heroine!.paint = Paint()..color = Colors.pink.withOpacity(0.7);
      final heroineText = TextComponent(
        text: 'นางเอก',
        position: Vector2(heroine!.size.x * 0.5, heroine!.size.y * 0.5),
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Kanit'),
        ),
      );
      heroine!.add(heroineText);
      add(heroine!);
    }
  }

  // Create UI for story display (text box and TextComponent)
  void _createStoryUI() {
    // Create background for story text
    _storyBackground = RectangleComponent(
      size: Vector2(size.x * 0.9, size.y * 0.35), // 90% width, 35% height
      position: Vector2(size.x * 0.05, size.y * 0.05), // Position at top-left
      paint: Paint()..color = Colors.black.withOpacity(0.85),
    );

    // Create gold border for story text
    _storyBorder = RectangleComponent(
      size: Vector2(size.x * 0.9, size.y * 0.35),
      position: Vector2(size.x * 0.05, size.y * 0.05),
      paint: Paint()
        ..color = Colors.amber.shade700 // Gold color
        ..style = PaintingStyle.stroke // Border only
        ..strokeWidth = 3, // Border thickness
    );

    // Create TextComponent for story
    _storyText = TextComponent(
      text: '',
      position: Vector2(size.x * 0.07, size.y * 0.07), // Position text inside box
      textRenderer: TextPaint( // Use normal TextPaint
        style: const TextStyle(
          fontSize: 14,
          color: Colors.white,
          fontFamily: 'Kanit', // Use Kanit font for story
          height: 1.5, // Line spacing
        ),
      ),
    );
  }

  // Show story based on specified chapter
  void _showStory(int chapterIndex) async { // Make it async to await loadSprite
    if (chapterIndex >= _storyChapters.length) {
      _hideStory(); // If all chapters are finished, hide story box
      _showGameplayMode(); // Start gameplay mode (or ending scene)
      return;
    }

    _currentStoryChapter = chapterIndex;
    _showingStory = true; // Set status to currently showing story
    _currentGameState = GameState.storytelling; // ✅ Set game state

    // Hide keyboard controls when in storytelling mode
    _player?.stopMoving(); // หยุดการเคลื่อนที่ของตัวละคร

    _removeEnemy(); // Remove enemy first (if any)

    final chapter = _storyChapters[chapterIndex];

    // --- Dynamic Background Logic ---
    final String? backgroundImageName = chapter['background_image'];
    if (backgroundImageName != null) {
      try {
        final newBackgroundSprite = await loadSprite(backgroundImageName);
        if (_currentBackgroundSprite != null) {
          remove(_currentBackgroundSprite!); // Remove old background if exists
        }
        if (_fallbackBackground != null) {
          remove(_fallbackBackground!); // Remove fallback if exists
        }
        _currentBackgroundSprite = SpriteComponent(
          sprite: newBackgroundSprite,
          size: size, // Cover the entire game size
          position: Vector2.zero(),
          priority: -1, // Set lower priority to be behind other components
        );
        add(_currentBackgroundSprite!); // Add new background
        debugPrint('Background image ($backgroundImageName) loaded and set successfully for chapter $chapterIndex.');
      } catch (e) {
        debugPrint('❌ Background image ($backgroundImageName) not found or failed to load for chapter $chapterIndex: $e');
        // Fallback to gradient if image fails to load
        if (_currentBackgroundSprite != null) {
          remove(_currentBackgroundSprite!);
          _currentBackgroundSprite = null;
        }
        if (_fallbackBackground == null) { // Only create if not already existing
          _fallbackBackground = RectangleComponent(
            size: size,
            position: Vector2.zero(),
            paint: Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.blueGrey.shade900,
                  Colors.indigo.shade900,
                  Colors.black,
                ],
              ).createShader(Rect.fromLTWH(0, 0, size.x, size.y)),
            priority: -1,
          );
          add(_fallbackBackground!);
        } else {
            // Update shader if it already exists and size might have changed
            _fallbackBackground!.paint = Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.blueGrey.shade900,
                  Colors.indigo.shade900,
                  Colors.black,
                ],
              ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
        }
        debugPrint('Falling back to gradient background for chapter $chapterIndex.');
      }
    } else {
      // If no background image specified for the chapter, use fallback
      if (_currentBackgroundSprite != null) {
        remove(_currentBackgroundSprite!);
        _currentBackgroundSprite = null;
      }
      if (_fallbackBackground == null) {
        _fallbackBackground = RectangleComponent(
          size: size,
          position: Vector2.zero(),
          paint: Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blueGrey.shade900,
                Colors.indigo.shade900,
                Colors.black,
              ],
            ).createShader(Rect.fromLTWH(0, 0, size.x, size.y)),
          priority: -1,
        );
        add(_fallbackBackground!);
      } else {
          _fallbackBackground!.paint = Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.blueGrey.shade900,
                Colors.indigo.shade900,
                Colors.black,
              ],
            ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
      }
      debugPrint('No background image specified, using gradient for chapter $chapterIndex.');
    }
    // --- End Dynamic Background Logic ---


    // Update story text with title and instruction
    _storyText?.text = '${chapter['title']}\n\n${chapter['content']}\n\n[แตะหน้าจอเพื่อดำเนินเรื่องต่อ]';

    // Change background color of story box based on emotion
    Color bgColor = _getEmotionColor(chapter['emotion'] ?? 'normal');
    _storyBackground?.paint = Paint()
      ..color = bgColor.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    // Add UI Components for story to the game
    // Check if not already added to prevent duplicates
    if (_storyBackground != null && !children.contains(_storyBackground!)) {
      add(_storyBackground!);
    }
    if (_storyBorder != null && !children.contains(_storyBorder!)) {
      add(_storyBorder!);
    }
    if (_storyText != null && !children.contains(_storyText!)) {
      add(_storyText!);
    }

    // Add effects based on emotion
    _addEmotionEffect(chapter['emotion'] ?? 'normal');
  }

  // Get background color of story box based on emotion
  Color _getEmotionColor(String emotion) {
    switch (emotion) {
      case 'happy': return Colors.green.shade800; // Happy: Green
      case 'worried': return Colors.orange.shade800; // Worried: Orange
      case 'sad': return Colors.indigo.shade800; // Sad: Dark Indigo
      case 'despair': return Colors.red.shade900; // Despair: Very Dark Red
      case 'mysterious': return Colors.purple.shade800; // Mysterious: Purple
      case 'battle': return Colors.red.shade800; // Battle: Red
      case 'sacrifice': return Colors.blueGrey.shade900; // Sacrifice: Dark Blue Grey
      default: return Colors.black.withOpacity(0.85); // Normal: Black
    }
  }

  // Add special effects based on story emotion
  void _addEmotionEffect(String emotion) {
    // Remove old effects first
    for (var effect in _activeEffects.toList()) {
      if (effect.isMounted) {
        remove(effect);
      }
    }
    _activeEffects.clear();

    Component? newEffect;
    Duration? effectDuration;

    switch (emotion) {
      case 'battle':
        newEffect = RectangleComponent(
          size: Vector2(size.x, size.y),
          position: Vector2.zero(),
          paint: Paint()..color = Colors.red.withOpacity(0.2), // Red flash
        );
        effectDuration = const Duration(milliseconds: 300);
        break;
      case 'sacrifice':
        newEffect = RectangleComponent(
          size: Vector2(size.x, size.y),
          position: Vector2.zero(),
          paint: Paint()..color = Colors.white.withOpacity(0.3), // Soft white glow
        );
        effectDuration = const Duration(milliseconds: 700);
        break;
      case 'despair':
        newEffect = RectangleComponent(
          size: Vector2(size.x, size.y),
          position: Vector2.zero(),
          paint: Paint()..color = Colors.black.withOpacity(0.6), // Darken screen
        );
        effectDuration = const Duration(seconds: 1);
        break;
      default:
        break;
    }

    if (newEffect != null) {
      add(newEffect);
      _activeEffects.add(newEffect); // Store active effect
      if (effectDuration != null) {
        Future.delayed(effectDuration, () {
          if (newEffect!.isMounted) {
            remove(newEffect!);
            _activeEffects.remove(newEffect);
          }
        });
      }
    }
  }

  // Hide story UI
  void _hideStory() {
    _showingStory = false;
    if (_storyBackground != null && _storyBackground!.isMounted) {
      remove(_storyBackground!);
    }
    if (_storyBorder != null && _storyBorder!.isMounted) {
      remove(_storyBorder!);
    }
    if (_storyText != null && _storyText!.isMounted) {
      remove(_storyText!);
    }
  }

  // Go to next story chapter
  void _nextStoryChapter() {
    // Determine action based on current chapter's action_type
    final currentChapterData = _storyChapters[_currentStoryChapter];
    final actionType = currentChapterData['action_type'];

    if (actionType == 'story') {
      _showStory(_currentStoryChapter + 1);
    } else if (actionType == 'battle') {
      _startBattle(); // ✅ Start battle mode
    } else if (actionType == 'gameplay') {
      _showGameplayMode(); // If there is an exploration mode
    }
  }

  // ✅ New: Start battle mode
  void _startBattle() {
    debugPrint('Starting battle mode!');
    _currentGameState = GameState.battle;
    _hideStory(); // Hide story UI

    // Create a basic enemy for battle
    _currentEnemy = BasicEnemyComponent(
      position: Vector2(size.x * 0.5, size.y * 0.3), // Position enemy at top center
      size: Vector2(size.x * 0.2, size.y * 0.2), // Smaller enemy size
      maxHealth: 10, // Example health
    );
    add(_currentEnemy!);

    // Update instruction text for battle mode
    final instructionBg = RectangleComponent(
      size: Vector2(size.x * 0.8, size.y * 0.15),
      position: Vector2(size.x * 0.1, size.y * 0.05),
      paint: Paint()..color = Colors.deepOrange.shade800.withOpacity(0.85),
    );
    if (_instructionText == null) {
      _instructionText = TextComponent(
        text: '⚔️ โหมดต่อสู้ ⚔️\n\nใช้ WASD เพื่อเคลื่อนที่\nกด J เพื่อโจมตี, กด K เพื่อใช้สกิล\nโจมตีศัตรูเพื่อดำเนินเรื่องต่อ!', // ✅ อัปเดตข้อความแนะนำ
        position: Vector2(size.x * 0.12, size.y * 0.07),
        textRenderer: TextPaint(
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontFamily: 'Kanit',
            height: 1.2,
          ),
        ),
      );
    } else {
      _instructionText!.text = '⚔️ โหมดต่อสู้ ⚔️\n\nใช้ WASD เพื่อเคลื่อนที่\nกด J เพื่อโจมตี, กด K เพื่อใช้สกิล\nโจมตีศัตรูเพื่อดำเนินเรื่องต่อ!'; // ✅ อัปเดตข้อความแนะนำ
    }
    add(instructionBg);
    add(_instructionText!);
    Future.delayed(const Duration(seconds: 5), () {
      if (instructionBg.isMounted) remove(instructionBg);
      if (_instructionText != null && _instructionText!.isMounted) remove(_instructionText!);
    });
  }

  // ✅ New: End battle mode and proceed
  void _endBattle() {
    debugPrint('Battle ended!');
    _removeEnemy();
    _showStory(_currentStoryChapter + 1); // Proceed to next story chapter
  }

  // ✅ New: Remove current enemy
  void _removeEnemy() {
    if (_currentEnemy != null && _currentEnemy!.isMounted) {
      remove(_currentEnemy!);
      _currentEnemy = null;
    }
  }

  // Start gameplay mode (after story ends)
  void _showGameplayMode() {
    debugPrint('Starting gameplay mode - player can interact with characters');
    _currentGameState = GameState.gameplay; // ✅ Set game state

    // Update instruction text for gameplay mode
    final instructionBg = RectangleComponent(
      size: Vector2(size.x * 0.8, size.y * 0.15),
      position: Vector2(size.x * 0.1, size.y * 0.05),
      paint: Paint()
        ..color = Colors.green.shade800.withOpacity(0.85),
    );

    if (_instructionText == null) {
      _instructionText = TextComponent(
        text: '🎮 โหมดเกมเพลย์ 🎮\n\nใช้ WASD เพื่อเคลื่อนที่\nแตะตัวละครเพื่อฟังบทสนทนา\nแตะพื้นที่ว่างเพื่อเริ่มเนื้อเรื่องใหม่', // ✅ อัปเดตข้อความแนะนำ
        position: Vector2(size.x * 0.12, size.y * 0.07),
        textRenderer: TextPaint(
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontFamily: 'Kanit',
            height: 1.2,
          ),
        ),
      );
    } else {
      _instructionText!.text = '🎮 โหมดเกมเพลย์ 🎮\n\nใช้ WASD เพื่อเคลื่อนที่\nแตะตัวละครเพื่อฟังบทสนทนา\nแตะพื้นที่ว่างเพื่อเริ่มเนื้อเรื่องใหม่'; // ✅ อัปเดตข้อความแนะนำ
    }
    add(instructionBg);
    add(_instructionText!);

    // Remove instruction text after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (instructionBg.isMounted) {
        remove(instructionBg);
      }
      if (_instructionText != null && _instructionText!.isMounted) {
        remove(_instructionText!);
      }
    });
  }

  // Handle screen taps
  @override
  void onTapDown(TapDownEvent event) {
    // ถ้าอยู่ในโหมดเนื้อเรื่อง ให้ดำเนินการตามเนื้อเรื่อง
    if (_currentGameState == GameState.storytelling) {
      _nextStoryChapter();
      return;
    }

    // ถ้าอยู่ในโหมดเกมเพลย์ (ไม่ใช้สำหรับ Battle เพราะควบคุมด้วยคีย์บอร์ด)
    if (_currentGameState == GameState.gameplay) {
      final tapPosition = event.localPosition;

      // ตรวจสอบว่าแตะตัวละครหรือไม่ (ในโหมด Gameplay)
      if (_player != null && _player!.containsPoint(tapPosition)) {
        _showCharacterDialog('พระเอก', _getRandomDialog('hero'));
        return;
      }
      if (heroine != null && heroine!.containsPoint(tapPosition)) {
        _showCharacterDialog('นางเอก', _getRandomDialog('heroine'));
        return;
      }
      // เพิ่มการตรวจสอบ null ให้กับ rival1, rival2, rival3 ก่อนใช้ containsPoint
      if (rival1 != null && rival1!.containsPoint(tapPosition)) {
        _showCharacterDialog('เพื่อนสนิท', _getRandomDialog('rival1'));
        return;
      }
      if (rival2 != null && rival2!.containsPoint(tapPosition)) {
        _showCharacterDialog('คู่ปรับ', _getRandomDialog('rival2'));
        return;
      }
      if (rival3 != null && rival3!.containsPoint(tapPosition)) {
        _showCharacterDialog('ผู้ลึกลับ', _getRandomDialog('rival3'));
        return;
      }

      // หากแตะพื้นที่ว่าง (ไม่ได้แตะตัวละคร) ให้เริ่มเนื้อเรื่องใหม่ (เป็นตัวอย่าง)
      _restartStory();
    }
    // ในโหมด Battle ไม่ต้องทำอะไรกับการแตะหน้าจอ (ควบคุมด้วยคีย์บอร์ดทั้งหมด)
  }

  // ✅ Override onKeyEvent for keyboard input (Corrected parameter type and return type)
  @override
  KeyEventResult onKeyEvent(
    KeyEvent event, // ✅ เปลี่ยนจาก RawKeyEvent เป็น KeyEvent
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    // ถ้าเกมอยู่ในโหมดเนื้อเรื่อง, คีย์บอร์ดจะไม่ทำงาน ยกเว้นสำหรับ story progression (ถ้าต้องการ)
    if (_currentGameState == GameState.storytelling) {
      if (event is KeyDownEvent) { // ✅ ใช้ KeyDownEvent
        // หากต้องการให้กดปุ่มใดๆ เพื่อดำเนินเรื่องต่อในโหมด storytelling
        if (event.logicalKey == LogicalKeyboardKey.space || event.logicalKey == LogicalKeyboardKey.enter) { // เพิ่ม Enter ด้วย
          _nextStoryChapter();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.handled; // หรือ .ignored หากไม่ต้องการให้จัดการใดๆ
    }

    // สำหรับโหมด Gameplay และ Battle
    final isKeyDown = event is KeyDownEvent; // ✅ ใช้ KeyDownEvent
    // final isKeyUp = event is KeyUpEvent;     // ✅ ใช้ KeyUpEvent (แต่ไม่ได้ใช้โดยตรงใน PlayerComponent)

    // ตรวจสอบการเคลื่อนที่ WASD
    if (_player != null) {
      if (event.logicalKey == LogicalKeyboardKey.keyA) {
        _player!.isMovingLeft = isKeyDown;
      } else if (event.logicalKey == LogicalKeyboardKey.keyD) {
        _player!.isMovingRight = isKeyDown;
      } else if (event.logicalKey == LogicalKeyboardKey.keyW) { // ✅ W สำหรับขึ้น
        _player!.isMovingUp = isKeyDown;
      } else if (event.logicalKey == LogicalKeyboardKey.keyS) { // ✅ S สำหรับลง
        _player!.isMovingDown = isKeyDown;
      }
    }

    // ตรวจสอบปุ่มโจมตี/สกิล (เฉพาะ KeyDownEvent เพื่อไม่ให้ทำงานซ้ำๆ เมื่อกดค้าง)
    if (isKeyDown) {
      if (event.logicalKey == LogicalKeyboardKey.keyJ) { // ✅ ปุ่ม J สำหรับโจมตี
        _player?.attack();
        // โลจิกดาเมจศัตรูในโหมด Battle
        if (_currentGameState == GameState.battle && _currentEnemy != null) {
          _currentEnemy!.takeDamage(1); // ตัวอย่างดาเมจ 1
          if (_currentEnemy!.health <= 0) {
            _endBattle();
          }
        }
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.keyK) { // ✅ ปุ่ม K สำหรับสกิล
        _player?.useInternalPower();
        // โลจิกดาเมจสกิลศัตรูในโหมด Battle
        if (_currentGameState == GameState.battle && _currentEnemy != null) {
          _currentEnemy!.takeDamage(3); // ตัวอย่างดาเมจ 3 (สูงกว่าโจมตีปกติ)
          if (_currentEnemy!.health <= 0) {
            _endBattle();
          }
        }
        return KeyEventResult.handled;
      }
    }

    // ให้ Flutter จัดการคีย์อื่นๆ ตามปกติ
    return KeyEventResult.handled;
  }

  // Get random character dialog
  String _getRandomDialog(String character) {
    final dialogs = _characterDialogs[character] ?? ['...'];
    final randomIndex = Random().nextInt(dialogs.length);
    return dialogs[randomIndex];
  }

  // Restart story from beginning
  void _restartStory() {
    _currentStoryChapter = 0;
    Future.delayed(const Duration(milliseconds: 300), () {
      _showStory(0);
    });
  }

  // Show character dialog box
  void _showCharacterDialog(String characterName, String message) {
    // Remove old dialog first
    children.whereType<DialogBoxComponent>().forEach((dialog) => remove(dialog));

    // Create new dialog box
    final dialogBox = DialogBoxComponent(
      characterName: characterName,
      message: message,
      gameSize: size, // Pass current game size to DialogBoxComponent
      duration: const Duration(seconds: 4),
    );
    add(dialogBox);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // คุณสามารถเพิ่มลอจิกการอัปเดตเกมที่นี่
    // ตรวจสอบสถานะเกมเพื่ออัปเดต logic ที่เกี่ยวข้อง
    if (_currentGameState == GameState.gameplay || _currentGameState == GameState.battle) {
      // อัปเดต logic ที่เกี่ยวข้องกับ gameplay/battle
    }
  }

  // Used to control character size to adapt to screen size
  @override
  void onGameResize(Vector2 gameSize) {
    super.onGameResize(gameSize);
    // Adjust size and position of characters when game screen is resized
    if (_player != null) {
      _player!.size = Vector2(gameSize.x * 0.2, gameSize.y * 0.45);
      // ตำแหน่งของ PlayerComponent ควรจะอยู่กึ่งกลางด้านล่างของหน้าจอ
      _player!.position = Vector2(gameSize.x * 0.5, gameSize.y - (_player!.size.y / 2) - (gameSize.y * 0.05)); // ปรับตำแหน่ง y ให้คงที่อยู่ที่ด้านล่าง
    }
    if (heroine != null) {
      heroine!.size = Vector2(gameSize.x * 0.2, gameSize.y * 0.45);
      heroine!.position = Vector2(gameSize.x * 0.8, gameSize.y * 0.95);
    }
    // เพิ่มการตรวจสอบ null ให้กับ rival1, rival2, rival3 ก่อนใช้ size และ position
    if (rival1 != null) {
      rival1!.size = Vector2(gameSize.x * 0.15, gameSize.y * 0.4);
      rival1!.position = Vector2(gameSize.x * 0.35, gameSize.y * 0.95);
    }
    if (rival2 != null) {
      rival2!.size = Vector2(gameSize.x * 0.15, gameSize.y * 0.4);
      rival2!.position = Vector2(gameSize.x * 0.50, gameSize.y * 0.95);
    }
    if (rival3 != null) {
      rival3!.size = Vector2(gameSize.x * 0.15, gameSize.y * 0.4);
      rival3!.position = Vector2(gameSize.x * 0.65, gameSize.y * 0.95);
    }

    // Adjust size and position of Story UI
    _storyBackground?.size = Vector2(gameSize.x * 0.9, gameSize.y * 0.35);
    _storyBackground?.position = Vector2(gameSize.x * 0.05, gameSize.y * 0.05);

    _storyBorder?.size = Vector2(gameSize.x * 0.9, gameSize.y * 0.35);
    _storyBorder?.position = Vector2(gameSize.x * 0.05, gameSize.y * 0.05);

    _storyText?.position = Vector2(gameSize.x * 0.07, gameSize.y * 0.07);

    // Update position for _instructionText
    if (_instructionText != null && _instructionText!.isMounted) {
      _instructionText!.position = Vector2(gameSize.x * 0.12, gameSize.y * 0.07);
    }

    // Update background size and shader if using fallback
    _currentBackgroundSprite?.size = gameSize; // Update dynamic background sprite size
    if (_fallbackBackground != null) {
        _fallbackBackground!.size = gameSize;
        _fallbackBackground!.paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blueGrey.shade900,
              Colors.indigo.shade900,
              Colors.black,
            ],
          ).createShader(Rect.fromLTWH(0, 0, gameSize.x, gameSize.y));
    }

    // ✅ Update enemy position if exists
    if (_currentEnemy != null) {
      _currentEnemy!.position = Vector2(gameSize.x * 0.5, gameSize.y * 0.3);
      _currentEnemy!.size = Vector2(gameSize.x * 0.2, gameSize.y * 0.2);
    }
  }

  // Override render to display loading text if not loaded yet
  @override
  void render(Canvas canvas) {
    super.render(canvas); // Call render of other components first

    if (!_isLoaded) {
      // Display "Loading..." text in the center of the screen
      final painting.TextPainter textPainter = painting.TextPainter(
        text: painting.TextSpan(
          text: 'Loading...',
          style: const TextStyle(
            fontSize: 24.0,
            color: Colors.white,
            fontFamily: 'Kanit', // Use Kanit font
          ),
        ),
        textDirection: TextDirection.ltr, // Must specify textDirection
      )..layout(); // Must call layout for textPainter to calculate size

      final textWidth = textPainter.width;
      final textHeight = textPainter.height;

      textPainter.paint(
        canvas,
        Offset(size.x / 2 - textWidth / 2, size.y / 2 - textHeight / 2), // Center position
      );
    }
  }
}
