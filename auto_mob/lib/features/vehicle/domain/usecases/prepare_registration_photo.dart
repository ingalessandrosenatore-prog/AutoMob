import 'package:fpdart/fpdart.dart';

import '../../../../core/error/exceptions/exception.dart';
import '../entities/registration_photo.dart';
import '../repositories/registration_photo_repository.dart';

typedef RegistrationPhotoResult = ({String path, String? plate});

class PrepareRegistrationPhoto {
  const PrepareRegistrationPhoto(this._repository);

  final RegistrationPhotoRepository _repository;

  static final _plate = RegExp(
    r'\b([A-Z]\s*[A-Z])[\s.·-]*([0-9]\s*[0-9]\s*[0-9])[\s.·-]*([A-Z]\s*[A-Z])\b',
  );
  static final _whitespace = RegExp(r'\s+');

  static Set<String> _candidates(List<String> lines) => {
    for (final line in lines)
      for (final match in _plate.allMatches(line.toUpperCase()))
        '${match[1]}${match[2]}${match[3]}'.replaceAll(_whitespace, ''),
  };

  Future<Either<Failure, RegistrationPhotoResult>> call(
    RegistrationPhoto photo,
    VehiclePhotoCrop crop,
  ) async {
    final prepared = await _repository.prepare(photo, crop);
    return prepared.match((failure) async => Left(failure), (result) async {
      var candidates = _candidates(result.textLines);
      if (candidates.isEmpty) {
        // The dashboard crop can exclude the plate or clip part of its text.
        candidates = _candidates(await _repository.readOriginal(photo));
      }
      return Right((
        path: result.path,
        plate: candidates.length == 1 ? candidates.single : null,
      ));
    });
  }
}
