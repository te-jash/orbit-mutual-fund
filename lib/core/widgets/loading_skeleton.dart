import 'package:material_ui/material_ui.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';

/// Lightweight pulsing skeleton placeholder (COM-01: never show a blank screen).
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 10,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final color = Color.lerp(
            colors.skeletonBase,
            colors.skeletonHighlight,
            _controller.value,
          );
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
          );
        },
      ),
    );
  }
}

/// Card-shaped skeleton placeholder displayed while summary panels load.
class CardSkeleton extends StatelessWidget {
  /// Creates a [CardSkeleton] with optional [height].
  const CardSkeleton({super.key, this.height = 140});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const LoadingSkeleton(width: 140, height: 14),
            const SizedBox(height: 12),
            LoadingSkeleton(height: height - 60),
          ],
        ),
      ),
    );
  }
}

/// Vertical stack of row skeletons displayed while list views load.
class ListSkeleton extends StatelessWidget {
  /// Creates a [ListSkeleton] rendering [itemCount] placeholder rows.
  const ListSkeleton({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(
        itemCount,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : 10),
          child: const LoadingSkeleton(height: 68, borderRadius: 12),
        ),
      ),
    );
  }
}
