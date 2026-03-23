class Result<T> {
  const Result._({
    required this.data,
    required this.errorMessage,
  });

  const Result.success(T value)
      : this._(
          data: value,
          errorMessage: null,
        );

  const Result.failure(String message)
      : this._(
          data: null,
          errorMessage: message,
        );

  final T? data;
  final String? errorMessage;

  bool get isSuccess => errorMessage == null;
}
