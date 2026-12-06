import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/registration_photo.dart';
import 'registration_plate_ocr_data_source.dart';

class RegistrationPhotoDataSource {
  RegistrationPhotoDataSource(this._picker, this._ocr, this._draftDirectory);

  final ImagePicker _picker;
  final RegistrationPlateOcrDataSource _ocr;
  final Directory _draftDirectory;

  Future<RegistrationPhoto?> pick(RegistrationPhotoSource source) async {
    final lost = Platform.isAndroid ? await _picker.retrieveLostData() : null;
    final selected =
        lost?.files?.firstOrNull ??
        await _picker.pickImage(
          source: switch (source) {
            RegistrationPhotoSource.camera => ImageSource.camera,
            RegistrationPhotoSource.gallery => ImageSource.gallery,
          },
          requestFullMetadata: false,
        );
    if (selected == null) return null;
    final decoded = await _decode(selected.path);
    try {
      return (
        path: selected.path,
        width: decoded.width,
        height: decoded.height,
      );
    } finally {
      decoded.dispose();
    }
  }

  Future<PreparedRegistrationPhoto> prepare(
    RegistrationPhoto photo,
    VehiclePhotoCrop crop, {
    bool recognizePlate = true,
  }) async {
    final scratch = await Directory.systemTemp.createTemp('automob_ocr_');
    try {
      final pixels = await _crop(photo.path, crop);
      final lines = <String>[];
      if (recognizePlate) {
        final input = await File(
          '${scratch.path}/crop.png',
        ).writeAsBytes(pixels);
        lines.addAll(await _ocr.read(input.path));
      }

      // OCR gets the original crop resolution. Only the persisted JPEG is reduced.
      final jpeg = await compute(_encodePhoto, pixels);
      // FileImage caches by path. A replacement must have its own cache key.
      final path =
          '${_draftDirectory.path}/registration_crop_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(path).writeAsBytes(jpeg);
      return (path: path, textLines: lines);
    } finally {
      await scratch.delete(recursive: true);
    }
  }

  Future<List<String>> readOriginal(RegistrationPhoto photo) =>
      _ocr.read(photo.path);

  static Future<ui.Image> _decode(String path) async {
    final codec = await ui.instantiateImageCodec(
      await File(path).readAsBytes(),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Future<Uint8List> _crop(String path, VehiclePhotoCrop crop) async {
    final source = await _decode(path);
    try {
      final left = (source.width * crop.left).round();
      final top = (source.height * crop.top).round();
      final width = (source.width * crop.right).round() - left;
      final height = (source.height * crop.bottom).round() - top;
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImageRect(
        source,
        ui.Rect.fromLTWH(
          left.toDouble(),
          top.toDouble(),
          width.toDouble(),
          height.toDouble(),
        ),
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint(),
      );
      final picture = recorder.endRecording();
      try {
        final cropped = await picture.toImage(width, height);
        try {
          final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('Unable to encode vehicle crop');
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          cropped.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      source.dispose();
    }
  }
}

Uint8List _encodePhoto(Uint8List png) {
  final decoded = image.decodePng(png)!;
  const maxSide = 1280;
  final reduced = switch (decoded) {
    final value when value.width > maxSide && value.width >= value.height =>
      image.copyResize(
        value,
        width: maxSide,
        interpolation: image.Interpolation.average,
      ),
    final value when value.height > maxSide => image.copyResize(
      value,
      height: maxSide,
      interpolation: image.Interpolation.average,
    ),
    final value => value,
  };
  return image.encodeJpg(reduced, quality: 85);
}
