import 'package:flutter/material.dart';

/// Lightweight shimmer placeholder — no extra package required.
class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const ShimmerLoading({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(-1 + _controller.value * 2, 0),
              end: Alignment(1 + _controller.value * 2, 0),
              colors: const [
                Color(0xFFE2E8F0),
                Color(0xFFF1F5F9),
                Color(0xFFE2E8F0),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CommunityPostShimmer extends StatelessWidget {
  const CommunityPostShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ShimmerLoading(width: 40, height: 40, borderRadius: BorderRadius.all(Radius.circular(20))),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerLoading(height: 14, borderRadius: BorderRadius.all(Radius.circular(4))),
                        SizedBox(height: 8),
                        ShimmerLoading(width: 120, height: 12, borderRadius: BorderRadius.all(Radius.circular(4))),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),
              ShimmerLoading(height: 14, borderRadius: BorderRadius.all(Radius.circular(4))),
              SizedBox(height: 8),
              ShimmerLoading(height: 14, borderRadius: BorderRadius.all(Radius.circular(4))),
              SizedBox(height: 8),
              ShimmerLoading(width: 200, height: 14, borderRadius: BorderRadius.all(Radius.circular(4))),
              SizedBox(height: 16),
              ShimmerLoading(height: 180, borderRadius: BorderRadius.all(Radius.circular(12))),
            ],
          ),
        ),
      ),
    );
  }
}
