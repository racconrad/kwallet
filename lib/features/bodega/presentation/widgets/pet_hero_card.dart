import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:knotes/core/models/pet_species.dart';
import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/kitty_companion.dart';
import 'package:knotes/features/bodega/view_models/home_view_model.dart';
import 'package:knotes/features/bodega/presentation/widgets/pet_dialogue_bubble.dart';

part 'pet_hero_stage.dart';

class PetHeroCard extends StatefulWidget {
  final HomeViewModel controller;
  final ValueChanged<bool>? onHoldChanged;

  const PetHeroCard({super.key, required this.controller, this.onHoldChanged});

  @override
  State<PetHeroCard> createState() => _PetHeroCardState();
}

class _PetHeroCardState extends State<PetHeroCard>
    with TickerProviderStateMixin {
  Timer? _roamTimer;
  Timer? _walkStepTimer;
  Timer? _annoyedTimer;
  Timer? _celebrateTimer;

  // The sprite box rests on the stage floor; its feet sit just inside the
  // ground bar because the art leaves 3 of 32 rows empty below them.
  static const double _groundY = 1;
  static const double _spriteSize = 92;
  static const double _stageHeight = 168;
  // Height of the feet above the stage floor: ground bar and shadow centre here.
  static const double _feetPx = _spriteSize * 3 / 32;
  static const double _hopPx = 22;
  static const _feet = Alignment(0, .8125);
  double _xPos = 0.0;
  double _yPos = _groundY; // ground level
  double _targetX = 0.0;
  bool _movingRight = true;
  PetActivity _currentActivity = PetActivity.idle;
  bool _isCelebrating = false;
  bool _isGrabbed = false;
  bool _isAnnoyed = false;
  bool _pressed = false;
  double _tilt = 0;
  double _pingX = 0;
  Timer? _tiltTimer;
  String? _lastWidgetState;
  PetActivity? _spriteActivity;
  bool _earnedXpThisPet = false;
  bool _showStatus = false;
  Timer? _statusTimer;
  late final AnimationController _squashAnim;
  late final AnimationController _hopAnim;
  late final AnimationController _pingAnim;

  bool get _moving =>
      _currentActivity == PetActivity.walk ||
      _currentActivity == PetActivity.run;

  // Particle animations
  late final AnimationController _particleAnim;
  late final AnimationController _annoyedAnim;
  final List<
    ({double x, double delay, double scale, Color color, IconData icon})
  >
  _particles = [];
  final List<
    ({double x, double delay, double scale, double rotation, Color color})
  >
  _annoyedParticles = [];

  @override
  void initState() {
    super.initState();
    _particleAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1400),
        )..addListener(() {
          if (mounted) setState(() {});
        });

    _annoyedAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1300),
        )..addListener(() {
          if (mounted) setState(() {});
        });

    _squashAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1,
    );

    _hopAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _pingAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scheduleNextRoam();
  }

  void _squash() {
    if (!MediaQuery.disableAnimationsOf(context)) _squashAnim.forward(from: 0);
  }

  /// A small jump of joy; the landing squash closes it.
  void _hop() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _hopAnim.forward(from: 0).whenComplete(() {
      if (mounted) _squash();
    });
  }

  /// Marks where the user tapped the ground, then sends the pet there.
  void _callPet(double dx, double stageWidth) {
    _pingX = dx;
    if (!MediaQuery.disableAnimationsOf(context)) _pingAnim.forward(from: 0);
    _walkTo((dx - _spriteSize / 2) / (stageWidth - _spriteSize) * 2 - 1);
  }

  void _scheduleNextRoam() {
    _roamTimer?.cancel();
    _walkStepTimer?.cancel();
    if (!mounted || _isGrabbed || _isAnnoyed || _isCelebrating) return;

    final random = math.Random();
    final delay = 3500 + random.nextInt(3500);

    _roamTimer = Timer(Duration(milliseconds: delay), () {
      if (!mounted || _isGrabbed || _isAnnoyed || _isCelebrating) return;

      final now = DateTime.now();
      if (now.hour >= 22 || now.hour < 6) {
        setState(() {
          _currentActivity = PetActivity.sleep;
        });
        _scheduleNextRoam();
        return;
      }

      // Pick next activity: walk, idle, curious (play), sleep, relax
      final choice = random.nextDouble();
      if (choice < 0.45) {
        _walkTo(random.nextDouble() * 2 - 1);
      } else if (choice < 0.70) {
        setState(() {
          _currentActivity = PetActivity.curious;
        });
        _scheduleNextRoam();
      } else if (choice < 0.88) {
        setState(() {
          _currentActivity = PetActivity.relax;
        });
        _scheduleNextRoam();
      } else {
        setState(() {
          _currentActivity = PetActivity.idle;
        });
        _scheduleNextRoam();
      }
    });
  }

  /// Walks to [target]; long distances turn into a run. Also the answer to a
  /// tap on the ground, so it interrupts whatever the pet was doing.
  void _walkTo(double target) {
    if (_isGrabbed) return;
    _roamTimer?.cancel();
    _annoyedTimer?.cancel();
    _celebrateTimer?.cancel();
    _walkStepTimer?.cancel();
    _targetX = target.clamp(-1.0, 1.0);
    final run = (_targetX - _xPos).abs() > 0.9;
    final step = run ? 0.045 : 0.02;
    setState(() {
      _isAnnoyed = false;
      _isCelebrating = false;
      _currentActivity = run ? PetActivity.run : PetActivity.walk;
      _movingRight = _targetX > _xPos;
    });
    _walkStepTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      if (!mounted || _isGrabbed || _isAnnoyed || _isCelebrating) {
        timer.cancel();
        return;
      }
      final diff = _targetX - _xPos;
      final arrived = diff.abs() <= step;
      if (arrived) timer.cancel();
      setState(() {
        _xPos = arrived ? _targetX : _xPos + diff.sign * step;
        if (arrived) {
          _currentActivity = math.Random().nextBool()
              ? PetActivity.idle
              : PetActivity.curious;
        }
      });
      if (arrived) _scheduleNextRoam();
    });
  }

  Future<void> _giveAffection() async {
    HapticFeedback.lightImpact();
    _hop();
    _annoyedTimer?.cancel();
    _celebrateTimer?.cancel();

    final awarded = await widget.controller.petCompanion(2);
    if (!mounted) return;
    _walkStepTimer?.cancel();

    // Generate affection particles: hearts and sparkles
    _particles.clear();
    final random = math.Random();
    final colors = [
      const Color(0xFFF1B3C7),
      const Color(0xFFFFA726),
      const Color(0xFFB2D39C),
      const Color(0xFFFFCC80),
      const Color(0xFFE57373),
    ];

    final particleCount = awarded ? 7 : 4;
    for (int i = 0; i < particleCount; i++) {
      _particles.add((
        x: (random.nextDouble() - 0.5) * 65,
        delay: i * 0.10,
        scale: 0.65 + random.nextDouble() * 0.5,
        color: colors[i % colors.length],
        icon: (awarded && i.isEven)
            ? Icons.auto_awesome_rounded
            : Icons.favorite_rounded,
      ));
    }
    _particleAnim.forward(from: 0.0);

    setState(() {
      _isCelebrating = true;
      _isAnnoyed = false;
      _earnedXpThisPet = awarded;
      _showStatus = true;
      if (_moving) _currentActivity = PetActivity.idle;
    });

    // One bubble at a time: repeated taps only restart its timer.
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _showStatus = false);
    });

    _celebrateTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() {
          _isCelebrating = false;
          _earnedXpThisPet = false;
        });
        _scheduleNextRoam();
      }
    });
  }

  void _handlePetDropped(bool wasMoved) {
    widget.onHoldChanged?.call(false);
    wasMoved ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    _tiltTimer?.cancel();
    _roamTimer?.cancel();
    _walkStepTimer?.cancel();
    _annoyedTimer?.cancel();

    _squash();
    setState(() {
      _isGrabbed = false;
      _pressed = false;
      _tilt = 0;
      _yPos = _groundY; // return to ground level
      if (wasMoved) {
        _isAnnoyed = true;
        _isCelebrating = false;
      }
    });

    if (wasMoved) {
      _annoyedParticles.clear();
      final random = math.Random();
      final redShades = [
        const Color(0xFFEF4444),
        const Color(0xFFE53935),
        const Color(0xFFFF5252),
        const Color(0xFFDC2626),
      ];
      for (int i = 0; i < 5; i++) {
        _annoyedParticles.add((
          x: (random.nextDouble() - 0.5) * 60,
          delay: i * 0.10,
          scale: 0.7 + random.nextDouble() * 0.45,
          rotation: (random.nextDouble() - 0.5) * 0.4,
          color: redShades[i % redShades.length],
        ));
      }
      _annoyedAnim.forward(from: 0.0);
    }

    _annoyedTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) {
        setState(() {
          _isAnnoyed = false;
        });
        _scheduleNextRoam();
      }
    });
  }

  @override
  void dispose() {
    _roamTimer?.cancel();
    _walkStepTimer?.cancel();
    _annoyedTimer?.cancel();
    _celebrateTimer?.cancel();
    _statusTimer?.cancel();
    _tiltTimer?.cancel();
    _hopAnim.dispose();
    _pingAnim.dispose();
    _squashAnim.dispose();
    _particleAnim.dispose();
    _annoyedAnim.dispose();
    super.dispose();
  }

  // Lets the part-file extension rebuild without touching protected setState.
  void _update(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final petName = controller.settings['pet_name'] ?? 'Mishi';
    final level = controller.xp ~/ 100 + 1;
    final growthStage = PetGrowthStage.fromXp(controller.xp);
    final xpInCurrentLevel = controller.xp % 100;
    final xpProgress = (xpInCurrentLevel / 100).clamp(0.0, 1.0);
    final now = DateTime.now();
    final hour = now.hour;
    final allHabitsDone =
        controller.totalHabitsToday > 0 && controller.pendingHabitsCount == 0;
    final isSleepingTime = hour >= 22 || hour < 7 || (hour >= 14 && hour < 16);

    final defaultActivity = _moving
        ? _currentActivity
        : isSleepingTime
        ? PetActivity.sleep
        : (allHabitsDone ? PetActivity.celebrate : _currentActivity);

    final effectiveActivity = _isGrabbed
        ? PetActivity.grabbed
        : (_isCelebrating
              ? PetActivity.celebrate
              : (_isAnnoyed ? PetActivity.curious : defaultActivity));

    final mood = _isAnnoyed
        ? 'annoyed'
        : _isCelebrating || allHabitsDone
        ? 'happy'
        : 'normal';
    final widgetState = '${effectiveActivity.name}:$mood:$_movingRight';
    if (_lastWidgetState != widgetState) {
      _lastWidgetState = widgetState;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          controller.syncPetState(
            (_spriteActivity ?? effectiveActivity).name,
            mood,
            _movingRight,
          );
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stage(
          controller: controller,
          effectiveActivity: effectiveActivity,
          growthStage: growthStage,
          allHabitsDone: allHabitsDone,
          xpProgress: xpProgress,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Flexible(
              child: Text(
                petName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KnotesTheme.fontTitle.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: KnotesTheme.popLight,
                borderRadius: BorderRadius.circular(KnotesTheme.radiusSm),
              ),
              child: Text(
                '${growthStage.title} · Nv. $level',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: KnotesTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${100 - xpInCurrentLevel} XP para subir',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 11,
                  color: KnotesTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
