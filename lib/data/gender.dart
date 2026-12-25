enum Gender {
  male('남성'),
  female('여성');

  const Gender(this.label);
  final String label;

  /// 성별을 정하기 전에 가입한 사람은 null이다.
  static Gender? parse(Object? value) => values.asNameMap()[value];
}
