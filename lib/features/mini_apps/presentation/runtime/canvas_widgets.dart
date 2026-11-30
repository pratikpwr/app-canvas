import 'package:flutter/material.dart';
import 'package:stac/stac.dart';

/// All Canvas widgets. Give the list to `Stac.initialize`.
List<StacParser<dynamic>> canvasWidgetParsers() => const [
      CanvasSheetParser(),
    ];

/// `canvasSheet`: the root of a bottom sheet with a form.
///
/// Stac shows a bottom sheet without space for the keyboard. This widget
/// moves its child up above the keyboard. It also adds page padding and a
/// scroll view.
///
/// ```json
/// {"type": "canvasSheet", "child": {"type": "form", "child": {...}}}
/// ```
class CanvasSheetParser extends StacParser<Map<String, dynamic>> {
  const CanvasSheetParser();

  @override
  String get type => 'canvasSheet';

  @override
  Map<String, dynamic> getModel(Map<String, dynamic> json) => json;

  @override
  Widget parse(BuildContext context, Map<String, dynamic> model) {
    final child = model['child'];
    return _CanvasSheet(
      child: child is Map ? Map<String, dynamic>.from(child) : null,
    );
  }
}

class _CanvasSheet extends StatelessWidget {
  const _CanvasSheet({required this.child});

  final Map<String, dynamic>? child;

  @override
  Widget build(BuildContext context) {
    final json = child;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: json == null
              ? const SizedBox.shrink()
              : Builder(
                  builder: (context) =>
                      Stac.fromJson(json, context) ?? const SizedBox.shrink(),
                ),
        ),
      ),
    );
  }
}
