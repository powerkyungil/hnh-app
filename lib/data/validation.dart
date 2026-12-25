bool isValidPhone(String value) => RegExp(r'^[0-9]{9,11}$').hasMatch(value);

bool isValidEmail(String value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
