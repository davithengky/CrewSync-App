import 'package:flutter/foundation.dart';

/// Parameter query immutable dengan value-equality, dipakai sebagai key provider.family.
@immutable
class Q {
  final Map<String, String> m;
  const Q([this.m = const {}]);

  Q set(String k, String? v) {
    final n = Map<String, String>.from(m);
    if (v == null || v.isEmpty) {
      n.remove(k);
    } else {
      n[k] = v;
    }
    return Q(n);
  }

  String? operator [](String k) => m[k];

  @override
  bool operator ==(Object other) => other is Q && mapEquals(other.m, m);

  @override
  int get hashCode {
    final keys = m.keys.toList()..sort();
    return Object.hashAll(keys.map((k) => '$k=${m[k]}'));
  }
}
