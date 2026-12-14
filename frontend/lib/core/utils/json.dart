/// Helper parsing JSON yang toleran terhadap tipe.
String asStr(dynamic v, [String d = '']) => v == null ? d : v.toString();
int asInt(dynamic v, [int d = 0]) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? d);
double asDouble(dynamic v, [double d = 0]) => v is num ? v.toDouble() : double.tryParse('$v') ?? d;
bool asBool(dynamic v, [bool d = false]) => v is bool ? v : (v == null ? d : ('$v' == '1' || '$v' == 'true'));
DateTime? asDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
Map<String, dynamic> asMap(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List<dynamic> asList(dynamic v) => v is List ? v : <dynamic>[];
