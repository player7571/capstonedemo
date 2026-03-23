class Validators {
  const Validators._();

  static String? requiredText(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '내용을 입력해 주세요.';
    }
    return null;
  }

  static String? requiredName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '이름을 입력해 주세요.';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '이메일을 입력해 주세요.';
    }

    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(value.trim())) {
      return '올바른 이메일 형식이 아닙니다.';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return '비밀번호를 입력해 주세요.';
    }

    if (value.length < 6) {
      return '비밀번호는 6자 이상이어야 합니다.';
    }

    return null;
  }
}
