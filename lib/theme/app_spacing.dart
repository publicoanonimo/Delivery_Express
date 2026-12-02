abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppBreakpoints {
  static const mobile = 600.0;
  static const tablet = 1024.0;

  static double pageHorizontal(double width) {
    if (width < 360) return 12;
    if (width < mobile) return 16;
    if (width < tablet) return 24;
    return 32;
  }

  static double pageVertical(double height) {
    if (height < 640) return 12;
    if (height < 800) return 20;
    return 24;
  }
}
