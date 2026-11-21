part of 'pet_hero_card.dart';

/// The interactive stage where the pet walks, gets picked up and reacts.
extension _PetStage on _PetHeroCardState {
  Widget _stage({
    required HomeViewModel controller,
    required PetActivity effectiveActivity,
    required PetGrowthStage growthStage,
    required bool allHabitsDone,
    required double xpProgress,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final stageWidth = constraints.maxWidth;
      const stageHeight = _PetHeroCardState._stageHeight;
      const size = _PetHeroCardState._spriteSize;
      const feetPx = _PetHeroCardState._feetPx;
      final follow = _isGrabbed
          ? Duration.zero
          : Duration(milliseconds: _moving ? 80 : 320);
      final followCurve = _moving ? Curves.linear : Curves.easeOutCubic;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: stageWidth <= size
            ? null
            : (details) => _callPet(details.localPosition.dx, stageWidth),
        child: SizedBox(
          height: stageHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // The ground doubles as the XP bar towards the next level; its
              // centre line is where the feet and the shadow stand.
              Positioned(
                left: 0,
                right: 0,
                bottom: feetPx - 6,
                child: LinearProgressIndicator(
                  value: xpProgress,
                  minHeight: 12,
                  borderRadius: BorderRadius.circular(6),
                  color: KnotesTheme.pop,
                  backgroundColor: KnotesTheme.surfaceContainer,
                  semanticsLabel: 'Experiencia del nivel',
                ),
              ),

              // Where the user tapped: the pet is on its way.
              AnimatedBuilder(
                animation: _pingAnim,
                builder: (context, _) {
                  if (!_pingAnim.isAnimating) return const SizedBox.shrink();
                  final t = Curves.easeOut.transform(_pingAnim.value);
                  final w = 14 + 30 * t;
                  return Positioned(
                    left: _pingX - w / 2,
                    bottom: feetPx - w / 4,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 1 - t,
                        child: Container(
                          width: w,
                          height: w / 2,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(
                              Radius.elliptical(w / 2, w / 4),
                            ),
                            border: Border.all(
                              color: KnotesTheme.textPrimary,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Shadow, bubble and pet share one box width so the same
              // alignment puts them at the same x.
              AnimatedAlign(
                duration: follow,
                curve: followCurve,
                alignment: Alignment(_xPos, 1),
                child: SizedBox(
                  width: size,
                  height: feetPx * 2,
                  child: Center(child: _shadow(growthStage)),
                ),
              ),

              // The bubble floats just above the head: babies are drawn
              // shorter, and a held pet carries it up.
              AnimatedAlign(
                duration: follow,
                curve: followCurve,
                alignment: Alignment(_xPos, 1),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom:
                        (size *
                                    (growthStage == PetGrowthStage.baby
                                        ? .47
                                        : .56) *
                                    growthStage.scale +
                                (_PetHeroCardState._groundY - _yPos) *
                                    (stageHeight - size) /
                                    2)
                            .clamp(0, stageHeight - 34),
                  ),
                  child: SizedBox(
                    width: size,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: IgnorePointer(
                        child: PetDialogueBubble(
                          controller: controller,
                          isAnnoyed: _isAnnoyed,
                          reward: _earnedXpThisPet ? '+2 XP' : null,
                          visible: _showStatus || _isAnnoyed,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              AnimatedAlign(
                duration: _isGrabbed
                    ? Duration.zero
                    : Duration(milliseconds: _moving ? 80 : 450),
                curve: _isGrabbed || _moving ? Curves.linear : Curves.bounceOut,
                alignment: Alignment(_xPos, _yPos),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _giveAffection,
                  onTapDown: (_) => _update(() => _pressed = true),
                  onTapUp: (_) => _update(() => _pressed = false),
                  onTapCancel: () => _update(() => _pressed = false),
                  onPanStart: (details) {
                    HapticFeedback.lightImpact();
                    widget.onHoldChanged?.call(true);
                    _roamTimer?.cancel();
                    _walkStepTimer?.cancel();
                    _annoyedTimer?.cancel();
                    _update(() {
                      _isGrabbed = true;
                      _pressed = false;
                      _isAnnoyed = false;
                    });
                  },
                  onPanUpdate: (details) {
                    if (stageWidth <= 0) return;
                    // One alignment unit is half the free space around the pet.
                    final dx = details.delta.dx / ((stageWidth - size) / 2);
                    final dy = details.delta.dy / ((stageHeight - size) / 2);
                    _tiltTimer?.cancel();
                    _tiltTimer = Timer(
                      const Duration(milliseconds: 90),
                      () => _update(() => _tilt = 0),
                    );
                    _update(() {
                      _xPos = (_xPos + dx).clamp(-1.0, 1.0);
                      _yPos = (_yPos + dy).clamp(
                        -1.0,
                        _PetHeroCardState._groundY,
                      );
                      // Hangs from the finger: lags opposite to the motion.
                      _tilt = (_tilt * .85 - details.delta.dx * .012).clamp(
                        -.3,
                        .3,
                      );
                      if (details.delta.dx > 0.3) _movingRight = true;
                      if (details.delta.dx < -0.3) _movingRight = false;
                    });
                  },
                  onPanEnd: (details) =>
                      // Only a real lift upsets the pet; moving it along the
                      // ground is just a ride.
                      _handlePetDropped(
                        _yPos < _PetHeroCardState._groundY - 0.9,
                      ),
                  onPanCancel: () {
                    widget.onHoldChanged?.call(false);
                    _handlePetDropped(false);
                  },
                  child: AnimatedRotation(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    alignment: const Alignment(0, -.3),
                    turns: _tilt / (2 * math.pi),
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 160),
                      alignment: _PetHeroCardState._feet,
                      scale:
                          (_isGrabbed
                              ? 1.10
                              : _pressed
                              ? .94
                              : 1.0) *
                          growthStage.scale,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_squashAnim, _hopAnim]),
                        builder: (context, child) {
                          final t =
                              1 -
                              Curves.elasticOut.transform(_squashAnim.value);
                          return Transform.translate(
                            offset: Offset(0, -_hopLift),
                            child: Transform(
                              alignment: _PetHeroCardState._feet,
                              transform: Matrix4.diagonal3Values(
                                1 + .16 * t,
                                1 - .16 * t,
                                1,
                              ),
                              child: child,
                            ),
                          );
                        },
                        child: Transform.flip(
                          flipX: !_movingRight,
                          child: KittyCompanionWidget(
                            size: size,
                            reward: controller.xp,
                            settings: controller.settings,
                            activity: effectiveActivity,
                            onPet: _giveAffection,
                            onActivityChanged: (activity) {
                              _spriteActivity = activity;
                              controller.syncPetState(
                                activity.name,
                                _isAnnoyed
                                    ? 'annoyed'
                                    : _isCelebrating || allHabitsDone
                                    ? 'happy'
                                    : 'normal',
                                _movingRight,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Affection particles
              if (_particleAnim.isAnimating && _particles.isNotEmpty)
                AnimatedAlign(
                  duration: Duration.zero,
                  alignment: Alignment(_xPos, _yPos - 0.2),
                  child: SizedBox(
                    width: size,
                    height: _PetHeroCardState._stageHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        for (final p in _particles)
                          Builder(
                            builder: (context) {
                              final t = (_particleAnim.value - p.delay).clamp(
                                0.0,
                                1.0,
                              );
                              if (t <= 0.0) {
                                return const SizedBox.shrink();
                              }
                              final yProgress = Curves.easeOutCubic.transform(
                                t,
                              );
                              final opacity = (1.0 - t).clamp(0.0, 1.0);
                              return Positioned(
                                bottom: yProgress * 65 + 30,
                                left: size / 2 + p.x - 10,
                                child: Opacity(
                                  opacity: opacity,
                                  child: Transform.scale(
                                    scale: p.scale * (0.8 + 0.4 * yProgress),
                                    child: Icon(
                                      p.icon,
                                      size: 17,
                                      color: p.color,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              // Annoyance cross particles
              if (_annoyedAnim.isAnimating && _annoyedParticles.isNotEmpty)
                AnimatedAlign(
                  duration: Duration.zero,
                  alignment: Alignment(_xPos, _yPos - 0.2),
                  child: SizedBox(
                    width: size,
                    height: _PetHeroCardState._stageHeight,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        for (final p in _annoyedParticles)
                          Builder(
                            builder: (context) {
                              final t = (_annoyedAnim.value - p.delay).clamp(
                                0.0,
                                1.0,
                              );
                              if (t <= 0.0) {
                                return const SizedBox.shrink();
                              }
                              final yProgress = Curves.easeOutCubic.transform(
                                t,
                              );
                              final opacity = (1.0 - t).clamp(0.0, 1.0);
                              return Positioned(
                                bottom: yProgress * 65 + 30,
                                left: size / 2 + p.x - 10,
                                child: Opacity(
                                  opacity: opacity,
                                  child: Transform.rotate(
                                    angle: p.rotation,
                                    child: Transform.scale(
                                      scale: p.scale * (0.8 + 0.4 * yProgress),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 20,
                                        color: p.color,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

extension _PetShadow on _PetHeroCardState {
  double get _hopLift =>
      4 * _hopAnim.value * (1 - _hopAnim.value) * _PetHeroCardState._hopPx;

  /// Shrinks and fades as the pet leaves the ground, by hand or by hop.
  Widget _shadow(PetGrowthStage stage) => AnimatedBuilder(
    animation: _hopAnim,
    builder: (context, _) {
      final liftPx =
          (_PetHeroCardState._groundY - _yPos) *
              (_PetHeroCardState._stageHeight - _PetHeroCardState._spriteSize) /
              2 +
          _hopLift;
      final lift = (liftPx / 70).clamp(0.0, 1.0);
      return AnimatedContainer(
        duration: _isGrabbed || _hopAnim.isAnimating
            ? Duration.zero
            : const Duration(milliseconds: 300),
        width: (56 - lift * 32) * stage.scale,
        height: (8 - lift * 4.5) * stage.scale,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.28 - lift * 0.2),
          borderRadius: BorderRadius.circular(KnotesTheme.radiusSm),
        ),
      );
    },
  );
}
