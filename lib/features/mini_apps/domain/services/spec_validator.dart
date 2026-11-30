import 'dart:convert';

import 'package:equatable/equatable.dart';

/// The result of a spec check.
final class SpecReport extends Equatable {
  const SpecReport({
    required this.screen,
    this.errors = const [],
    this.warnings = const [],
  });

  /// The checked screen. The validator can remove parts that the host
  /// replaces, such as a root `appBar`.
  final Map<String, dynamic> screen;

  /// Problems that stop the save. The agent must fix them.
  final List<String> errors;

  /// Problems that do not stop the save. The agent should check them.
  final List<String> warnings;

  bool get isValid => errors.isEmpty;

  @override
  List<Object?> get props => [screen, errors, warnings];
}

/// Checks a Stac screen that the agent generated, before Canvas saves it.
///
/// The check:
/// 1. Allows only known Stac widgets and actions.
/// 2. Blocks network access, so a mini app cannot send data out.
/// 3. Checks that Canvas data actions name a known collection.
/// 4. Warns about list bindings to unknown state keys.
class SpecValidator {
  const SpecValidator();

  static const maxBytes = 300 * 1024;
  static const maxDepth = 64;
  static const maxNodes = 5000;

  /// Widgets that a mini app can use.
  static const allowedWidgets = {
    'alertDialog', 'align', 'appBar', 'aspectRatio', 'autocomplete', 'badge',
    'bottomNavigationBar', 'bottomNavigationView', 'card', 'carouselView',
    'center', 'checkBox', 'chip', 'clipOval', 'clipRRect', 'circleAvatar',
    'circularProgressIndicator', 'coloredBox', 'column', 'conditional',
    'container', 'drawer', 'dropdownMenu', 'customScrollView',
    'defaultBottomNavigationController', 'defaultNavigationController',
    'defaultTabController', 'divider', 'observer', 'lifecycle',
    'elevatedButton', 'expanded', 'filledButton', 'fittedBox', 'flexible',
    'floatingActionButton', 'form', 'formField', 'fractionallySizedBox',
    'gestureDetector', 'gridView', 'hero', 'icon', 'iconButton', 'inkWell',
    'intrinsicHeight', 'intrinsicWidth', 'limitedBox',
    'linearProgressIndicator', 'listTile', 'listView', 'navigationBar',
    'navigationDestination', 'navigationView', 'opacity', 'outlinedButton',
    'padding', 'pageView', 'placeholder', 'positioned', 'radio', 'radioGroup',
    'refreshIndicator', 'row', 'safeArea', 'scaffold', 'selectableText',
    'setValue', 'singleChildScrollView', 'sizedBox', 'slider', 'sliverAppBar',
    'sliverGrid', 'sliverFillRemaining', 'sliverList', 'sliverVisibility',
    'sliverOpacity', 'sliverSafeArea', 'sliverPadding', 'sliverToBoxAdapter',
    'spacer', 'stack', 'tab', 'tabBar', 'tabBarView', 'table', 'tableCell',
    'text', 'textButton', 'textField', 'textFormField', 'tooltip', 'wrap',
    'visibility', 'verticalDivider',
    // Canvas widgets. The runtime adds them to Stac.
    'canvasSheet',
  };

  /// Widgets that load data from the network. A mini app must not use them.
  static const blockedWidgets = {
    'networkWidget', 'dynamicView', 'image', 'webView', 'webview',
  };

  /// Canvas actions. The runtime adds them to Stac.
  static const canvasActions = {
    'canvasInsert', 'canvasUpdate', 'canvasToggle', 'canvasDelete',
    'canvasAskAgent',
  };

  /// Actions that a mini app can use.
  static const allowedActions = {
    'none', 'navigate', 'showModalBottomSheet', 'showDialog', 'getFormValue',
    'validateForm', 'showSnackBar', 'setValue', 'updateList', 'multiAction',
    'delay', ...canvasActions,
  };

  /// Keys whose value is a widget, or a list of widgets.
  static const widgetSlots = {
    'child', 'children', 'body', 'appBar', 'floatingActionButton',
    'bottomNavigationBar', 'drawer', 'endDrawer', 'bottomSheet', 'title',
    'subtitle', 'leading', 'trailing', 'icon', 'selectedIcon', 'label',
    'content', 'actions', 'itemTemplate', 'emptyTemplate', 'separator',
    'ifTrue', 'ifFalse', 'widget', 'widgetJson', 'avatar', 'deleteIcon',
    'flexibleSpace', 'bottom', 'tabs', 'slivers', 'destinations', 'prefixIcon',
    'suffixIcon', 'prefix', 'suffix', 'leadingIcon', 'trailingIcon',
    'persistentFooterButtons',
  };

  static final RegExp _placeholder = RegExp(r'\{\{\s*([^{}]+?)\s*\}\}');

  /// Checks [screen].
  ///
  /// [collections] are the collections that the mini app binds. [stateKeys]
  /// are other known state keys, such as derived values and initial state.
  SpecReport validate(
    Map<String, dynamic> screen, {
    required Set<String> collections,
    Set<String> stateKeys = const {},
    Set<String> allCollections = const {},
  }) {
    final errors = <String>[];
    final warnings = <String>[];

    String? encoded;
    try {
      encoded = jsonEncode(screen);
    } catch (_) {
      encoded = null;
    }
    if (encoded == null) {
      return SpecReport(
        screen: screen,
        errors: const ['The screen is not valid JSON.'],
      );
    }
    if (utf8.encode(encoded).length > maxBytes) {
      errors.add('The screen is larger than ${maxBytes ~/ 1024} KB. '
          'Make it smaller.');
    }

    final copy = Map<String, dynamic>.from(
      jsonDecode(encoded) as Map<String, dynamic>,
    );
    if (copy['type'] != 'scaffold') {
      errors.add('The root widget must be a "scaffold". '
          'It is "${copy['type']}".');
    }
    if (copy.containsKey('appBar')) {
      copy.remove('appBar');
      warnings.add('Canvas removed the root "appBar". '
          'The host page shows the app name. Put other controls in the body.');
    }

    final writtenKeys = <String>{};
    final boundKeys = <String, String>{};
    var nodes = 0;

    void visit(Object? node, String path, int depth, {bool slot = false}) {
      if (depth > maxDepth) {
        if (!errors.any((e) => e.startsWith('The screen is nested'))) {
          errors.add('The screen is nested more than $maxDepth levels.');
        }
        return;
      }
      if (node is List) {
        for (var i = 0; i < node.length; i++) {
          visit(node[i], '$path[$i]', depth + 1, slot: slot);
        }
        return;
      }
      if (node is! Map) return;
      nodes++;

      final type = node['type'];
      final actionType = node['actionType'];
      if (actionType is String) {
        _checkAction(
          Map<String, dynamic>.from(node),
          path,
          errors,
          collections: collections,
          allCollections: allCollections,
          writtenKeys: writtenKeys,
        );
      } else if (type is String) {
        if (slot && blockedWidgets.contains(type)) {
          errors.add('$path: widget "$type" is not allowed in a mini app. '
              'Mini apps cannot load data from the network.');
        } else if (slot && !allowedWidgets.contains(type)) {
          errors.add('$path: widget "$type" does not exist. '
              'Use a widget from the catalog.');
        }
        if (type == 'listView' ||
            type == 'gridView' ||
            type == 'column' ||
            type == 'row' ||
            type == 'wrap') {
          final items = node['items'];
          if (items is String) {
            final match = _placeholder.firstMatch(items);
            if (match != null) {
              boundKeys[_rootKey(match.group(1)!)] = '$path.items';
            }
          }
          if (items != null && node['itemTemplate'] == null) {
            errors.add('$path: "items" needs an "itemTemplate".');
          }
        }
      }

      for (final entry in node.entries) {
        final key = '${entry.key}';
        final value = entry.value;
        if (value is Map || value is List) {
          visit(
            value,
            '$path.$key',
            depth + 1,
            slot: widgetSlots.contains(key),
          );
        }
      }
    }

    visit(copy, 'screen', 0, slot: true);

    if (nodes > maxNodes) {
      errors.add('The screen has more than $maxNodes objects. '
          'Make it simpler.');
    }

    final known = {...collections, ...stateKeys, ...writtenKeys};
    for (final MapEntry(key: key, value: path) in boundKeys.entries) {
      if (!known.contains(key)) {
        warnings.add('$path reads "$key", but no collection, derived value '
            'or initial state has this name. The list stays empty.');
      }
    }

    return SpecReport(screen: copy, errors: errors, warnings: warnings);
  }

  void _checkAction(
    Map<String, dynamic> action,
    String path,
    List<String> errors, {
    required Set<String> collections,
    required Set<String> allCollections,
    required Set<String> writtenKeys,
  }) {
    final type = action['actionType'] as String;
    if (type == 'networkRequest') {
      errors.add('$path: "networkRequest" is not allowed. '
          'Mini apps cannot use the network.');
      return;
    }
    if (!allowedActions.contains(type)) {
      errors.add('$path: action "$type" does not exist.');
      return;
    }

    switch (type) {
      case 'navigate':
        if (action['request'] != null ||
            action['routeName'] != null ||
            action['assetPath'] != null) {
          errors.add('$path: "navigate" can only push "widgetJson" or '
              'use "navigationStyle": "pop".');
        }
      case 'showDialog' || 'showModalBottomSheet':
        if (action['request'] != null || action['assetPath'] != null) {
          errors.add('$path: "$type" must use "widget". '
              'It cannot use "request" or "assetPath".');
        }
        if (action['widget'] is! Map) {
          errors.add('$path: "$type" needs a "widget".');
        }
      case 'setValue':
        final values = action['values'];
        if (values is List) {
          for (final item in values) {
            if (item is Map && item['key'] is String) {
              writtenKeys.add(_rootKey(item['key'] as String));
            }
          }
        }
      case 'updateList':
        final key = action['key'];
        if (key is String) {
          writtenKeys.add(_rootKey(key));
          if (collections.contains(key) || allCollections.contains(key)) {
            errors.add('$path: "updateList" changes only the screen copy of '
                '"$key". Use canvasInsert, canvasUpdate, canvasToggle or '
                'canvasDelete to change stored records.');
          }
        }
      case 'canvasAskAgent':
        if (action['prompt'] is! String) {
          errors.add('$path: "canvasAskAgent" needs a "prompt" text.');
        }
    }

    if (type.startsWith('canvas') && type != 'canvasAskAgent') {
      final collection = action['collection'];
      if (collection is! String) {
        errors.add('$path: "$type" needs a "collection".');
        return;
      }
      if (!collections.contains(collection)) {
        errors.add('$path: "$type" uses collection "$collection". '
            'Add it to the app collections first.');
      }
      final hasTarget = action['id'] != null ||
          action['where'] != null ||
          action['all'] == true;
      switch (type) {
        case 'canvasInsert':
          if (action['values'] is! Map) {
            errors.add('$path: "canvasInsert" needs a "values" object.');
          }
        case 'canvasUpdate':
          if (action['values'] is! Map) {
            errors.add('$path: "canvasUpdate" needs a "values" object.');
          }
          if (!hasTarget) {
            errors.add('$path: "canvasUpdate" needs "id", "where" or '
                '"all": true.');
          }
        case 'canvasToggle':
          if (action['id'] == null || action['field'] is! String) {
            errors.add('$path: "canvasToggle" needs "id" and "field".');
          }
        case 'canvasDelete':
          if (!hasTarget) {
            errors.add('$path: "canvasDelete" needs "id", "where" or '
                '"all": true.');
          }
      }
    }
  }

  static String _rootKey(String path) {
    final end = path.indexOf(RegExp(r'[.\[]'));
    return (end > 0 ? path.substring(0, end) : path).trim();
  }
}
