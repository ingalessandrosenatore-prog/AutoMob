enum RegistrationPhotoSource { camera, gallery }

typedef RegistrationPhoto = ({String path, int width, int height});

/// Fractions of the upright source image, independent of screen size.
typedef VehiclePhotoCrop = ({
  double left,
  double top,
  double right,
  double bottom,
});

typedef PreparedRegistrationPhoto = ({String path, List<String> textLines});
