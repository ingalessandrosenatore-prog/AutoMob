import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:common_ui_widget/common_ui_widget.dart';
import 'package:flutter/material.dart';

import '../../../../../core/widgets/vehicle_photo_geometry.dart';
import '../../../domain/entities/registration_photo.dart';
import 'vehicle_photo_scan_effect.dart';

typedef _PhotoTransform = ({double zoom, Offset offset});

class VehiclePhotoCropEditor extends StatefulWidget {
  const VehiclePhotoCropEditor({
    super.key,
    required this.photo,
    required this.scanning,
    this.saving = false,
    required this.onSave,
    required this.onChangePhoto,
  });

  final RegistrationPhoto photo;
  final bool scanning;
  final bool saving;
  final ValueChanged<VehiclePhotoCrop> onSave;
  final VoidCallback? onChangePhoto;

  @override
  State<VehiclePhotoCropEditor> createState() => _VehiclePhotoCropEditorState();
}

class _VehiclePhotoCropEditorState extends State<VehiclePhotoCropEditor> {
  final _transform = ValueNotifier<_PhotoTransform>((
    zoom: 1,
    offset: Offset.zero,
  ));
  _PhotoTransform _gestureStart = (zoom: 1, offset: Offset.zero);
  Offset _anchor = Offset.zero;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Size _imageSize(Rect frame, double zoom) {
    final photo = widget.photo;
    final scale = math.max(
      frame.width / photo.width,
      frame.height / photo.height,
    );
    return Size(photo.width * scale * zoom, photo.height * scale * zoom);
  }

  Offset _boundedOffset(Offset offset, Rect frame, Size image) {
    final dx = math.max(0.0, (image.width - frame.width) / 2);
    final dy = math.max(0.0, (image.height - frame.height) / 2);
    return Offset(offset.dx.clamp(-dx, dx), offset.dy.clamp(-dy, dy));
  }

  Rect _photoRect(Rect frame, _PhotoTransform value) {
    final size = _imageSize(frame, value.zoom);
    return Rect.fromCenter(
      center: frame.center + _boundedOffset(value.offset, frame, size),
      width: size.width,
      height: size.height,
    );
  }

  void _save(Rect frame) {
    final photo = _photoRect(frame, _transform.value);
    double fraction(double delta, double size) => (delta / size).clamp(0, 1);
    widget.onSave((
      left: fraction(frame.left - photo.left, photo.width),
      top: fraction(frame.top - photo.top, photo.height),
      right: fraction(frame.right - photo.left, photo.width),
      bottom: fraction(frame.bottom - photo.top, photo.height),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AmThemeColors.of(context);
    return Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bottom = MediaQuery.viewPaddingOf(context).bottom;
          final controls = AmControlMetrics.standardButtonHeight + 20 + bottom;
          final area = Size(
            constraints.maxWidth,
            math.max(1, constraints.maxHeight - controls),
          );
          final target = VehiclePhotoGeometry.dashboardPhotoSize(
            MediaQuery.sizeOf(context).width,
          );
          final scale = math.min(
            math.max(1, area.width - 40) / target.width,
            math.max(1, area.height - 32) / target.height,
          );
          final frame = Rect.fromCenter(
            center: area.center(Offset.zero),
            width: target.width * scale,
            height: target.height * scale,
          );
          final shape = VehiclePhotoGeometry.topShape(scale);
          return Column(
            children: [
              SizedBox.fromSize(
                size: area,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: widget.scanning || widget.saving
                      ? null
                      : (details) {
                          _gestureStart = _transform.value;
                          _anchor =
                              details.localFocalPoint -
                              _photoRect(frame, _gestureStart).center;
                        },
                  onScaleUpdate: widget.scanning || widget.saving
                      ? null
                      : (details) {
                          final zoom = (_gestureStart.zoom * details.scale)
                              .clamp(1.0, 5.0);
                          final offset =
                              details.localFocalPoint -
                              frame.center -
                              _anchor * (zoom / _gestureStart.zoom);
                          _transform.value = (
                            zoom: zoom,
                            offset: _boundedOffset(
                              offset,
                              frame,
                              _imageSize(frame, zoom),
                            ),
                          );
                        },
                  child: ValueListenableBuilder<_PhotoTransform>(
                    valueListenable: _transform,
                    child: Image.file(
                      File(widget.photo.path),
                      fit: BoxFit.fill,
                      cacheWidth: 1400,
                    ),
                    builder: (_, value, image) => Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned.fromRect(
                          rect: _photoRect(frame, value),
                          child: ImageFiltered(
                            enabled: widget.scanning,
                            imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                            child: image!,
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _CropMask(frame, shape, colors.accent),
                            ),
                          ),
                        ),
                        if (widget.scanning)
                          Positioned.fromRect(
                            rect: frame,
                            child: ClipPath(
                              clipper: ShapeBorderClipper(shape: shape),
                              child: const VehiclePhotoScanEffect(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: controls,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.scanning || widget.saving)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.scanning
                                ? 'Cerco la targa…'
                                : 'Salvataggio…',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        )
                      else
                        AmMainFab(
                          label: 'Salva',
                          padding: const EdgeInsets.symmetric(
                            horizontal: AmControlMetrics
                                .standardButtonHorizontalPadding,
                          ),
                          height: AmControlMetrics.standardButtonHeight,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colors.accent,
                          onPressed: () => _save(frame),
                        ),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: widget.onChangePhoto,
                        child: const Text('Cambia foto'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CropMask extends CustomPainter {
  const _CropMask(this.frame, this.shape, this.border);

  final Rect frame;
  final ShapeBorder shape;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final opening = shape.getOuterPath(frame);
    final veil = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      opening,
    );
    canvas.drawPath(veil, Paint()..color = const Color(0x99000000));
    canvas.drawPath(
      opening,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_CropMask oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.shape != shape ||
      oldDelegate.border != border;
}
