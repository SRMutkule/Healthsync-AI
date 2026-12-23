import 'package:flutter/material.dart';

enum Level { good, warn, bad }

class Status {
  final String label;
  final Level level;

  const Status(this.label, this.level);

  bool get isAvailable => label != 'N/A';

  Color get color =>
      isAvailable ? levelColor(level) : Colors.grey;
}

const unavailableStatus = Status('N/A', Level.warn);

Color levelColor(Level level) {
  switch (level) {
    case Level.good:
      return const Color(0xFF2E9E5B);

    case Level.warn:
      return const Color(0xFFE59A12);

    case Level.bad:
      return const Color(0xFFD64545);
  }
}

bool isValidReading(double? value) {
  return value != null &&
      value.isFinite &&
      value > 0;
}

Status hrStatus(double? value) {
  if (value == null || !isValidReading(value)) {
    return unavailableStatus;
  }

  if (value < 50) {
    return const Status('Very low', Level.bad);
  }

  if (value > 120) {
    return const Status('Very high', Level.bad);
  }

  if (value < 60) {
    return const Status('Low', Level.warn);
  }

  if (value > 100) {
    return const Status('High', Level.warn);
  }

  return const Status('Normal', Level.good);
}

Status spo2Status(double? value) {
  if (value == null ||
      !isValidReading(value) ||
      value > 100) {
    return unavailableStatus;
  }

  if (value < 90) {
    return const Status('Very low', Level.bad);
  }

  if (value < 95) {
    return const Status('Low', Level.warn);
  }

  return const Status('Normal', Level.good);
}

Status bpStatus(double? sys, double? dia) {
  if (sys == null ||
      dia == null ||
      !isValidReading(sys) ||
      !isValidReading(dia) ||
      sys <= dia) {
    return unavailableStatus;
  }

  if (sys > 180 || dia > 120) {
    return const Status('Very high', Level.bad);
  }

  if (sys >= 140 || dia >= 90) {
    return const Status('High', Level.bad);
  }

  if (sys < 90 || dia < 60) {
    return const Status('Low', Level.bad);
  }

  if (sys >= 130 || dia >= 80) {
    return const Status('High', Level.warn);
  }

  if (sys >= 120) {
    return const Status('Elevated', Level.warn);
  }

  return const Status('Normal', Level.good);
}

Status tempStatus(double? value) {
  if (value == null || !isValidReading(value)) {
    return unavailableStatus;
  }

  if (value < 35) {
    return const Status('Very low', Level.bad);
  }

  if (value >= 38) {
    return const Status('High', Level.bad);
  }

  if (value < 36) {
    return const Status('Low', Level.warn);
  }

  if (value >= 37.5) {
    return const Status('Elevated', Level.warn);
  }

  return const Status('Normal', Level.good);
}

Status batteryStatus(int? value) {
  if (value == null || value < 0 || value > 100) {
    return unavailableStatus;
  }

  if (value <= 10) {
    return const Status('Critical', Level.bad);
  }

  if (value <= 20) {
    return const Status('Low', Level.warn);
  }

  return const Status('Good', Level.good);
}

Status activityStatus(int? steps, int goal) {
  if (steps == null || steps < 0 || goal <= 0) {
    return unavailableStatus;
  }

  final progress = steps / goal;

  if (progress >= 1) {
    return const Status('Goal achieved', Level.good);
  }

  if (progress >= 0.5) {
    return const Status('On progress', Level.good);
  }

  return const Status('In progress', Level.warn);
}

Status healthScoreStatus(double? score) {
  if (score == null ||
      !score.isFinite ||
      score < 0 ||
      score > 100) {
    return unavailableStatus;
  }

  if (score >= 80) {
    return const Status('Good', Level.good);
  }

  if (score >= 60) {
    return const Status('Fair', Level.warn);
  }

  return const Status('Needs attention', Level.bad);
}