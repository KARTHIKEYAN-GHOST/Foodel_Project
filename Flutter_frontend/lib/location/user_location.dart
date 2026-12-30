import 'package:geolocator/geolocator.dart';

Future<Position> determineLocation() async{
  bool locationEnabled;
  LocationPermission permission;
  final LocationSettings locationSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 100
  );

  locationEnabled = await Geolocator.isLocationServiceEnabled();

  if (!locationEnabled) {
    return Future.error("Location not enabled.");
  }

  permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied) {
    await Geolocator.openAppSettings();
    await Geolocator.openLocationSettings();      
    }
  }

  if (permission == LocationPermission.deniedForever) {
    return Future.error("Location permission denied permanently.");
  }

  return await Geolocator.getCurrentPosition(locationSettings: locationSettings);
}