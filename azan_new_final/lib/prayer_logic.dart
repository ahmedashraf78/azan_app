import 'dart:math';

class PrayerCalculator {
  // Constants
  static const double PI = pi;

  double degreeToRadian(double degree) => degree * PI / 180.0;
  double radianToDegree(double radian) => radian * 180.0 / PI;

  // Normalizes an angle to [0, 360)
  double fixAngle(double angle) {
    double result = angle - 360.0 * (angle / 360.0).floor();
    return result < 0 ? result + 360.0 : result;
  }

  Map<String, String> calculatePrayerTimes({
    required DateTime date,
    required double latitude,
    required double longitude,
    required double altitude,
    double tempAtSeaLevel = 25.0, // Default Celsius
    double pressureAtSeaLevel = 1013.25, // Default mbar
  }) {
    int d = date.day;
    int m = date.month;
    int y = date.year;

    // 1. Julian Day Calculation
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    double A = (y / 100).floorToDouble();
    double B = 2 - A + (A / 4).floorToDouble();
    double JD = (365.25 * (y + 4712)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        d + B - 1524.5;

    // 2. Astronomical Calculations
    double n = JD - 2451545.0;
    double Ls = fixAngle(280.461 + 0.9856474 * n);
    double g = fixAngle(357.528 + 0.9856003 * n);
    double lambda = fixAngle(Ls + 1.915 * sin(degreeToRadian(g)) + 0.02 * sin(degreeToRadian(2 * g)));
    double epsilon = 23.439 - 0.0000004 * n;

    // Right Ascension
    double alpha = radianToDegree(atan2(cos(degreeToRadian(epsilon)) * sin(degreeToRadian(lambda)), cos(degreeToRadian(lambda))));
    alpha = fixAngle(alpha);

    // Declination
    double delta = radianToDegree(asin(sin(degreeToRadian(epsilon)) * sin(degreeToRadian(lambda))));

    // Equation of Time (EOT)
    double EOT = (Ls - alpha) * 4; // in minutes

    // 3. Corrections for altitude, temperature, and pressure
    double Th = tempAtSeaLevel - 0.0065 * altitude; // Temperature at altitude
    double Ph = pressureAtSeaLevel * pow((1 - 0.0000225577 * altitude), 5.2559); // More standard pressure formula

    // Dip due to altitude
    double DhTP = 0.03534 * sqrt(altitude);

    // 4. Time Calculations
    // Timezone and Longitude difference
    double timezone = date.timeZoneOffset.inHours.toDouble();
    double Ldiff = (longitude - (timezone * 15)) / 15;

    // Zohr
    double zohrTime = 12.0 - Ldiff - (EOT / 60.0);

    // Function to calculate time for a specific sun angle
    double calculateTime(double angle, bool isAfterNoon) {
      double cosH = (sin(degreeToRadian(-angle)) - sin(degreeToRadian(latitude)) * sin(degreeToRadian(delta))) /
          (cos(degreeToRadian(latitude)) * cos(degreeToRadian(delta)));

      if (cosH > 1 || cosH < -1) return double.nan;
      double H = radianToDegree(acos(cosH)) / 15.0;
      return isAfterNoon ? zohrTime + H : zohrTime - H;
    }

    // Refraction at horizon (approximate)
    double R = 0.5667; // standard refraction at horizon
    double rs = 0.2666 / (1.0 - 0.01671 * cos(degreeToRadian(g))); // semi-diameter

    // Fajr and Isha (using Egypt standards: 19.5 and 17.5)
    double fajr = calculateTime(19.5, false);
    double isha = calculateTime(17.5, true);

    // Sunrise and Sunset (considering refraction and altitude)
    double horizonAngle = rs + R + DhTP;
    double sunrise = calculateTime(horizonAngle, false);
    double sunset = calculateTime(horizonAngle, true);

    // Asr (Shafi'i: shadow length = 1)
    double asrAngle = radianToDegree(atan(1 + tan(degreeToRadian((latitude - delta).abs()))));
    double asr = calculateTime(90 - asrAngle, true);

    return {
      "Fajr": formatTime(fajr),
      "Sunrise": formatTime(sunrise),
      "Dhuhr": formatTime(zohrTime),
      "Asr": formatTime(asr),
      "Maghrib": formatTime(sunset),
      "Isha": formatTime(isha),
    };
  }

  String formatTime(double decimalHours) {
    if (decimalHours.isNaN) return "--:--";
    int hours = decimalHours.floor();
    int minutes = ((decimalHours - hours) * 60).round();
    if (minutes == 60) {
      hours += 1;
      minutes = 0;
    }
    return "${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}";
  }
}
