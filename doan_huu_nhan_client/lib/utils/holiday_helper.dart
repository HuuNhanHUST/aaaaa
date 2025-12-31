import 'dart:math';

/// Helper class for detecting Vietnamese holidays (Solar & Lunar)
class HolidayHelper {
  /// Returns the holiday name if the given date is a Vietnamese holiday, otherwise null
  static String? getHolidayName(DateTime date) {
    // Check Solar Holidays (Fixed dates)
    final solarHoliday = _checkSolarHoliday(date);
    if (solarHoliday != null) return solarHoliday;

    // Check Lunar Holidays (Variable dates)
    final lunarHoliday = _checkLunarHoliday(date);
    if (lunarHoliday != null) return lunarHoliday;

    return null;
  }

  /// Check if the date matches any Solar holiday
  static String? _checkSolarHoliday(DateTime date) {
    final day = date.day;
    final month = date.month;

    if (month == 1 && day == 1) return "Tết Dương Lịch";
    if (month == 4 && day == 30) return "Giải phóng miền Nam";
    if (month == 5 && day == 1) return "Quốc tế Lao động";
    if (month == 9 && day == 2) return "Quốc Khánh";

    return null;
  }

  /// Check if the date matches any Lunar holiday
  static String? _checkLunarHoliday(DateTime date) {
    final lunar = _solarToLunar(date);
    final lunarDay = lunar['day']!;
    final lunarMonth = lunar['month']!;

    if (lunarMonth == 1 && lunarDay == 1) return "Mùng 1 Tết Nguyên Đán";
    if (lunarMonth == 1 && lunarDay == 2) return "Mùng 2 Tết";
    if (lunarMonth == 1 && lunarDay == 3) return "Mùng 3 Tết";
    if (lunarMonth == 3 && lunarDay == 10) return "Giỗ Tổ Hùng Vương";
    if (lunarMonth == 8 && lunarDay == 15) return "Tết Trung Thu";

    return null;
  }

  /// Convert Solar date to Lunar date (Vietnamese Lunar Calendar)
  /// Based on the algorithm by Hồ Ngọc Đức
  static Map<String, int> _solarToLunar(DateTime date) {
    final jd = _jdFromDate(date.day, date.month, date.year);
    final k = ((jd - 2415021.076998695) / 29.530588853).floor();
    var monthStart = _getNewMoonDay(k + 1);

    if (monthStart > jd) {
      monthStart = _getNewMoonDay(k);
    }

    var a11 = _getLunarMonth11(date.year);
    var b11 = a11;
    int lunarYear;

    if (a11 >= monthStart) {
      lunarYear = date.year;
      a11 = _getLunarMonth11(date.year - 1);
    } else {
      lunarYear = date.year + 1;
      b11 = _getLunarMonth11(date.year + 1);
    }

    final lunarDay = jd - monthStart + 1;
    final diff = ((monthStart - a11) / 29).floor();
    var lunarLeap = 0;
    var lunarMonth = diff + 11;

    if (b11 - a11 > 365) {
      final leapMonthDiff = _getLeapMonthOffset(a11);
      if (diff >= leapMonthDiff) {
        lunarMonth = diff + 10;
        if (diff == leapMonthDiff) {
          lunarLeap = 1;
        }
      }
    }

    if (lunarMonth > 12) {
      lunarMonth = lunarMonth - 12;
    }
    if (lunarMonth >= 11 && diff < 4) {
      lunarYear -= 1;
    }

    return {
      'day': lunarDay,
      'month': lunarMonth,
      'year': lunarYear,
      'leap': lunarLeap,
    };
  }

  /// Calculate Julian Day Number from calendar date
  static int _jdFromDate(int dd, int mm, int yy) {
    final a = ((14 - mm) / 12).floor();
    final y = yy + 4800 - a;
    final m = mm + 12 * a - 3;
    var jd =
        dd +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;
    if (jd < 2299161) {
      jd = dd + ((153 * m + 2) / 5).floor() + 365 * y + (y / 4).floor() - 32083;
    }
    return jd;
  }

  /// Calculate the Julian Day Number of the New Moon
  static int _getNewMoonDay(int k) {
    const timeZone = 7.0; // UTC+7 for Vietnam
    final T = k / 1236.85;
    final T2 = T * T;
    final T3 = T2 * T;
    final dr = 3.14159265358979323846 / 180;
    var Jd1 =
        2415020.75933 + 29.53058868 * k + 0.0001178 * T2 - 0.000000155 * T3;
    Jd1 = Jd1 + 0.00033 * sin((166.56 + 132.87 * T - 0.009173 * T2) * dr);
    final M = 359.2242 + 29.10535608 * k - 0.0000333 * T2 - 0.00000347 * T3;
    final Mpr = 306.0253 + 385.81691806 * k + 0.0107306 * T2 + 0.00001236 * T3;
    final F = 21.2964 + 390.67050646 * k - 0.0016528 * T2 - 0.00000239 * T3;
    var C1 =
        (0.1734 - 0.000393 * T) * sin(M * dr) + 0.0021 * sin(2 * dr * M);
    C1 = C1 - 0.4068 * sin(Mpr * dr) + 0.0161 * sin(dr * 2 * Mpr);
    C1 = C1 - 0.0004 * sin(dr * 3 * Mpr);
    C1 = C1 + 0.0104 * sin(dr * 2 * F) - 0.0051 * sin(dr * (M + Mpr));
    C1 =
        C1 -
        0.0074 * sin(dr * (M - Mpr)) +
        0.0004 * sin(dr * (2 * F + M));
    C1 =
        C1 -
        0.0004 * sin(dr * (2 * F - M)) -
        0.0006 * sin(dr * (2 * F + Mpr));
    C1 =
        C1 +
        0.0010 * sin(dr * (2 * F - Mpr)) +
        0.0005 * sin(dr * (2 * Mpr + M));
    final dJd = C1;

    final jd = Jd1 + dJd - timeZone / 24;
    return jd.floor();
  }

  /// Get the Julian Day Number of the 11th lunar month
  static int _getLunarMonth11(int yy) {
    final off = _jdFromDate(31, 12, yy) - 2415021;
    final k = (off / 29.530588853).floor();
    var nm = _getNewMoonDay(k);
    final sunLong = _getSunLongitude(nm);
    if (sunLong >= 9) {
      nm = _getNewMoonDay(k - 1);
    }
    return nm;
  }

  /// Get sun longitude
  static int _getSunLongitude(int jdn) {
    const timeZone = 7.0;
    final T = (jdn + timeZone / 24 - 2451545.0) / 36525;
    final T2 = T * T;
    final dr = 3.14159265358979323846 / 180;
    final M =
        357.52910 + 35999.05030 * T - 0.0001559 * T2 - 0.00000048 * T * T2;
    final L0 = 280.46645 + 36000.76983 * T + 0.0003032 * T2;
    var DL = (1.914600 - 0.004817 * T - 0.000014 * T2) * sin(dr * M);
    DL =
        DL +
        (0.019993 - 0.000101 * T) * sin(dr * 2 * M) +
        0.000290 * sin(dr * 3 * M);
    var L = L0 + DL;
    L = L * dr;
    L =
        L -
        3.14159265358979323846 *
            2 *
            ((L / (3.14159265358979323846 * 2)).floor());
    return (L / 3.14159265358979323846 * 6).floor();
  }

  /// Get leap month offset
  static int _getLeapMonthOffset(int a11) {
    final k = ((a11 - 2415021.076998695) / 29.530588853 + 0.5).floor();
    var last = 0;
    var i = 1;
    var arc = _getSunLongitude(_getNewMoonDay(k + i));

    do {
      last = arc;
      i++;
      arc = _getSunLongitude(_getNewMoonDay(k + i));
    } while (arc != last && i < 14);

    return i - 1;
  }
}
