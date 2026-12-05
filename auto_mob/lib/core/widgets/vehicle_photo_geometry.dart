import 'package:figma_squircle/figma_squircle.dart';
import 'package:flutter/material.dart';

abstract final class VehiclePhotoGeometry {
  static const cardPadding = 9.0;
  static const surfacePadding = 1.0;
  static const cardRadius = 28.0;
  static const cornerSmoothing = 0.8;

  static double heightForCard(double cardWidth) =>
      (cardWidth * 0.5625).clamp(164.0, 232.0);

  static Size dashboardPhotoSize(double pageWidth) {
    final cardWidth = pageWidth - 2 * cardPadding;
    return Size(cardWidth - 2 * surfacePadding, heightForCard(cardWidth));
  }

  static ShapeBorder topShape(double scale) {
    final corner = SmoothRadius(
      cornerRadius: cardRadius * scale,
      cornerSmoothing: cornerSmoothing,
    );
    return SmoothRectangleBorder(
      borderRadius: SmoothBorderRadius.only(topLeft: corner, topRight: corner),
    );
  }
}
