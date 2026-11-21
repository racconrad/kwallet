import 'package:flutter/material.dart';

/// Opens a form or editor as its own screen instead of a floating sheet.
Future<T?> showFullScreen<T>(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(context).push<T>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          appBar: AppBar(leading: const CloseButton()),
          body: SafeArea(top: false, child: builder(context)),
        ),
      ),
    );
