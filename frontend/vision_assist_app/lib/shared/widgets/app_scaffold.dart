import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';

/// Reusable, responsive, and accessible screen scaffold for VisionAssist.
///
/// Wraps [Scaffold], optional [AppBar], [SafeArea], responsive max-width
/// centering using [AppSpacing.maxContentWidth], and consistent screen padding.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.leading,
    this.floatingActionButton,
    this.padding,
    this.scrollable = true,
    this.centerVertically = false,
    this.maxContentWidth = AppSpacing.maxContentWidth,
    this.automaticallyImplyLeading = true,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? floatingActionButton;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;
  final bool centerVertically;
  final double maxContentWidth;
  final bool automaticallyImplyLeading;

  bool get _hasAppBar =>
      title != null ||
      leading != null ||
      (actions != null && actions!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final resolvedPadding =
        padding ??
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontalPadding,
          vertical: AppSpacing.screenVerticalPadding,
        );

    final constrainedBody = Align(
      alignment: centerVertically ? Alignment.center : Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: SizedBox(width: double.infinity, child: body),
      ),
    );

    final Widget content;
    if (scrollable) {
      content = SingleChildScrollView(
        padding: resolvedPadding,
        child: constrainedBody,
      );
    } else {
      content = Padding(padding: resolvedPadding, child: constrainedBody);
    }

    return Scaffold(
      appBar: _hasAppBar
          ? AppBar(
              title: title != null ? Text(title!) : null,
              leading: leading,
              actions: actions,
              automaticallyImplyLeading: automaticallyImplyLeading,
            )
          : null,
      body: SafeArea(
        child: centerVertically && scrollable
            ? Center(child: content)
            : content,
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
