import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';
import 'notification_source.dart';

/// Monochrome notification panel inside RetroPhone. Explains Notification
/// access before asking for it, never stores or logs notification contents,
/// opens on tap, and offers dismiss only for clearable notifications.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.source = const PlatformNotificationSource(),
  });

  final NotificationSource source;

  static const Key explainerKey = Key('notifications-explainer');
  static const Key enableRowKey = Key('notifications-enable');
  static const Key emptyKey = Key('notifications-empty');
  static const Key listKey = Key('notifications-list');
  static Key itemKey(String key) => ValueKey<String>('notification-item-$key');
  static Key dismissKey(String key) =>
      ValueKey<String>('notification-dismiss-$key');

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with WidgetsBindingObserver {
  StreamSubscription<void>? _changesSub;
  bool _loaded = false;
  bool _enabled = false;
  bool _enableSelected = false;
  List<NotificationEntry> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changesSub = widget.source.changes.listen(
      (_) => unawaited(_refresh()),
      onError: (Object error, StackTrace stackTrace) {},
    );
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    try {
      final enabled = await widget.source.isEnabled();
      final items = enabled
          ? await widget.source.getNotifications()
          : const <NotificationEntry>[];
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _items = items;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  Future<void> _onEnableTap() async {
    if (!_enableSelected) {
      setState(() => _enableSelected = true);
      return;
    }
    try {
      await widget.source.openSettings();
    } catch (_) {}
  }

  Future<void> _openItem(NotificationEntry entry) async {
    try {
      await widget.source.openNotification(entry.key);
    } catch (_) {}
  }

  Future<void> _dismissItem(NotificationEntry entry) async {
    if (!entry.clearable) return;
    try {
      final ok = await widget.source.dismissNotification(entry.key);
      if (ok && mounted) {
        await _refresh();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    if (!_loaded) {
      return Center(
        child: Text(
          'LOADING',
          style: LcdTheme.style(context, LcdTypography.message),
        ),
      );
    }

    if (!_enabled) {
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NOTIFICATIONS: OFF',
                  style: LcdTheme.style(context, LcdTypography.aboutHeading),
                ),
                const SizedBox(height: 16),
                Text(
                  'THIS USES ANDROID NOTIFICATION ACCESS TO SHOW ACTIVE '
                  'NOTIFICATIONS INSIDE RETROPHONE.\n\n'
                  '- READS APP NAME, TITLE, AND TEXT IN MEMORY ONLY.\n'
                  '- NEVER STORES OR LOGS NOTIFICATION CONTENTS.\n'
                  '- TAP OPENS AN ITEM; DISMISS ONLY SHOWS WHEN ALLOWED.',
                  key: NotificationsScreen.explainerKey,
                  style: LcdTheme.style(context, LcdTypography.message),
                ),
              ],
            ),
          ),
          Container(height: 1, width: double.infinity, color: colors.ink),
          LcdSelectableRow(
            key: NotificationsScreen.enableRowKey,
            leading: '1',
            label: 'Enable notification access',
            selected: _enableSelected,
            onTap: () => unawaited(_onEnableTap()),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return Center(
        child: Text(
          'NO NOTIFICATIONS',
          key: NotificationsScreen.emptyKey,
          style: LcdTheme.style(context, LcdTypography.message),
        ),
      );
    }

    return ListView.builder(
      key: NotificationsScreen.listKey,
      padding: EdgeInsets.zero,
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final entry = _items[index];
        final heading = entry.title.isNotEmpty ? entry.title : entry.appLabel;
        final subtitle = entry.text;
        return Container(
          decoration: BoxDecoration(
            color: colors.glass,
            border: Border(bottom: BorderSide(color: colors.ink, width: 1)),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    label: subtitle.isEmpty
                        ? '${entry.appLabel}: $heading'
                        : '${entry.appLabel}: $heading. $subtitle',
                    onTap: () => unawaited(_openItem(entry)),
                    excludeSemantics: true,
                    child: GestureDetector(
                      key: NotificationsScreen.itemKey(entry.key),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(_openItem(entry)),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                entry.appLabel.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LcdTheme.style(
                                  context,
                                  LcdTypography.aboutLabel,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                heading,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LcdTheme.style(
                                  context,
                                  LcdTypography.appList,
                                ),
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: LcdTheme.style(
                                    context,
                                    LcdTypography.message,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (entry.clearable)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: colors.ink, width: 1),
                      ),
                    ),
                    child: Semantics(
                      container: true,
                      button: true,
                      label: 'Dismiss ${entry.appLabel} notification',
                      onTap: () => unawaited(_dismissItem(entry)),
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: NotificationsScreen.dismissKey(entry.key),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => unawaited(_dismissItem(entry)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 56,
                            minHeight: 48,
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(
                                'DEL',
                                maxLines: 1,
                                style: LcdTheme.style(
                                  context,
                                  LcdTypography.softKey,
                                ),
                              ),
                            ),
                          ),
                        ),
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
}
