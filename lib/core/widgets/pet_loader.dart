import 'package:flutter/material.dart';

import 'package:knotes/core/theme/knotes_theme.dart';
import 'package:knotes/core/widgets/kitty_companion.dart';

/// The companion walking on a progress bar: the app's loading indicator.
class PetLoader extends StatelessWidget {
  final Map<String, String> settings;
  final double size;
  const PetLoader({super.key, this.settings = const {}, this.size = 88});

  @override
  Widget build(BuildContext context) {
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    return Center(
      child: Semantics(
        label: 'Cargando',
        child: SizedBox(
          width: size * 1.5,
          height: size,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              LinearProgressIndicator(
                value: still ? .6 : null,
                minHeight: 10,
                borderRadius: BorderRadius.circular(5),
                color: KnotesTheme.pop,
                backgroundColor: KnotesTheme.surfaceContainer,
              ),
              IgnorePointer(
                child: KittyCompanionWidget(
                  settings: settings,
                  size: size,
                  activity: PetActivity.walk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
