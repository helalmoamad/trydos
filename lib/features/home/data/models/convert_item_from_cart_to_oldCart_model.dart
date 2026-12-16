import 'package:trydos/core/utils/json_read.dart';

class ConvertItemFromCartToOldCartModel {
  final bool? isSuccessful;
  final bool? hasContent;
  final int? code;
  final String? message;
  final dynamic detailedError;
  final Map<String, dynamic>? data;

  ConvertItemFromCartToOldCartModel({
    this.isSuccessful,
    this.hasContent,
    this.code,
    this.message,
    this.detailedError,
    this.data,
  });

  ConvertItemFromCartToOldCartModel copyWith({
    bool? isSuccessful,
    bool? hasContent,
    int? code,
    String? message,
    dynamic detailedError,
    Map<String, dynamic>? data,
  }) => ConvertItemFromCartToOldCartModel(
    isSuccessful: isSuccessful ?? this.isSuccessful,
    hasContent: hasContent ?? this.hasContent,
    code: code ?? this.code,
    message: message ?? this.message,
    detailedError: detailedError ?? this.detailedError,
    data: data ?? this.data,
  );

  factory ConvertItemFromCartToOldCartModel.fromJson(
    Map<String, dynamic> json,
  ) => ConvertItemFromCartToOldCartModel(
    isSuccessful: json["isSuccessful"],
    hasContent: json["hasContent"],
    code: json["code"],
    message: json["message"],
    detailedError: json["detailed_error"],
    // والخادمُ يُرسل `data: []` حين `hasContent: false` — قائمةً فارغةً لا
    // خريطةً فارغة. فكان `Map.from` يرفع الخطأَ على ردٍّ **ناجح** (200،
    // `isSuccessful: true`)، فتُعدُّ العمليّةُ فاشلةً وقد تمّت.
    data: jsonMap(json["data"]),
  );

  Map<String, dynamic> toJson() => {
    "isSuccessful": isSuccessful,
    "hasContent": hasContent,
    "code": code,
    "message": message,
    "detailed_error": detailedError,
    "data": data,
  };
}
