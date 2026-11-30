/// Tracks which mini apps are open.
///
/// Stac shows dialogs and sheets on the root navigator. Widgets there cannot
/// read an inherited widget from the mini app page. Actions use this object
/// to find the open mini app.
class MiniAppSession {
  final List<String> _open = [];

  /// The mini app on top, or null if no mini app is open.
  String? get currentAppId => _open.isEmpty ? null : _open.last;

  void opened(String appId) => _open.add(appId);

  void closed(String appId) => _open.remove(appId);
}
