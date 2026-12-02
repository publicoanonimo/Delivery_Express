import 'package:flutter/material.dart';

/// Keeps the floating header fixed while its initial content spacing scrolls.
class ClientPageLayout extends StatelessWidget {
  final Widget header;
  final Widget child;
  static const headerExtent = 84.0;

  const ClientPageLayout({
    super.key,
    required this.header,
    required this.child,
  });

  static double topInsetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ContentInset>()?.inset ?? 0;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _ContentInset(
        inset: headerExtent + MediaQuery.viewPaddingOf(context).top,
        child: child,
      ),
      Positioned(top: 0, left: 0, right: 0, child: header),
    ],
  );
}

class _ContentInset extends InheritedWidget {
  final double inset;
  const _ContentInset({required this.inset, required super.child});
  @override
  bool updateShouldNotify(_ContentInset oldWidget) => oldWidget.inset != inset;
}
