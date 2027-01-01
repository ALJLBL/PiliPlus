/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

// ignore_for_file: library_private_types_in_public_api

import 'dart:math' as math;

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/pages/video/widgets/video_layout_constraints.dart';
import 'package:flutter/foundation.dart' show clampDouble;
import 'package:flutter/rendering.dart'
    show SliverGeometry, RenderSliverSingleBoxAdapter;
import 'package:material_ui/material_ui.dart';
import 'package:piliplus_share/video_box_constraints.dart';

typedef VideoHeaderCallback = void Function(
  double videoHeight,
  double minVideoHeight,
);

class VideoHeader extends SingleChildRenderObjectWidget {
  const VideoHeader({
    super.key,
    required this.ratio,
    required this.isFullScreen,
    required this.callback,
    required this.controller,
    required super.child,
  });

  final double ratio;
  final bool isFullScreen;
  final VideoHeaderCallback callback;
  final ScrollController controller;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderVideoHeader(
      ratio: ratio,
      isFullScreen: isFullScreen,
      callback: callback,
      controller: controller,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderVideoHeader renderObject,
  ) {
    renderObject
      ..ratio = ratio
      ..isFullScreen = isFullScreen;
  }
}

class _RenderVideoHeader extends RenderSliverSingleBoxAdapter {
  _RenderVideoHeader({
    required this._ratio,
    required this._isFullScreen,
    required this._callback,
    required this._controller,
  });

  final VideoHeaderCallback _callback;
  final ScrollController _controller;

  double _ratio;
  set ratio(double value) {
    if (_ratio == value) return;
    _ratio = value;
    markNeedsLayout();
  }

  double _lastOffset = 0.0;

  bool _isFullScreen;
  bool get isFullScreen => _isFullScreen;
  set isFullScreen(bool value) {
    if (_isFullScreen == value) return;
    if (value) {
      _lastOffset = constraints.scrollOffset;
    } else {
      _controller.positions.single.correctPixels(_lastOffset);
    }
    _isFullScreen = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final constraints = this.constraints;

    if (isFullScreen) {
      final crossExtent = constraints.crossAxisExtent;
      final mainExtent = constraints.viewportMainAxisExtent;
      child!.layout(
        VideoBoxConstraints.tightFor(
          width: crossExtent,
          height: mainExtent,
          videoHeight: mainExtent,
          minVideoHeight: mainExtent,
        ),
      );
      geometry = SliverGeometry(
        scrollExtent: mainExtent,
        paintExtent: mainExtent,
        layoutExtent: mainExtent,
        maxPaintExtent: mainExtent,
        maxScrollObstructionExtent: math.min(kToolbarHeight, mainExtent),
        cacheExtent: mainExtent,
      );
    } else {
      final width = constraints.crossAxisExtent;
      final videoHeight = stackedPlayerHeight(
        width: width,
        availableHeight: constraints.viewportMainAxisExtent,
        aspectRatio: _ratio,
      );
      // 较高的视频仍可收起到 16:9，超宽视频按实际高度吸顶。
      final minVideoHeight = math.min(
        videoHeight,
        width / Style.aspectRatio16x9,
      );
      _callback(videoHeight, minVideoHeight);

      final minExtent = math.min(kToolbarHeight, videoHeight);
      final childExtent = math.max(
        minExtent,
        videoHeight - constraints.scrollOffset,
      );
      final childSize = Size(width, childExtent);
      child!.layout(
        VideoBoxConstraints.tight(
          childSize,
          videoHeight: videoHeight,
          minVideoHeight: minVideoHeight,
        ),
      );
      final double effectiveRemainingPaintExtent = math.max(
        0,
        constraints.remainingPaintExtent - constraints.overlap,
      );
      final double layoutExtent = clampDouble(
        videoHeight - constraints.scrollOffset,
        0.0,
        effectiveRemainingPaintExtent,
      );
      geometry = SliverGeometry(
        scrollExtent: videoHeight,
        paintOrigin: constraints.overlap,
        paintExtent: math.min(childExtent, effectiveRemainingPaintExtent),
        layoutExtent: layoutExtent,
        maxPaintExtent: videoHeight,
        maxScrollObstructionExtent: minExtent,
        cacheExtent: layoutExtent > 0.0
            ? -constraints.cacheOrigin + layoutExtent
            : layoutExtent,
        hasVisualOverflow: false,
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child != null && geometry!.visible) {
      context.paintChild(child!, offset);
    }
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0.0;
}
