import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:trydos/config/theme/my_color_scheme.dart';
import 'package:trydos/config/theme/typography.dart';
import 'package:trydos/core/utils/extensions/build_context.dart';

import '../../../../core/utils/responsive_padding.dart';
import '../../../common/constant/design/constant_design.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    Key? key,
    this.controller,
    this.onTap,
    this.onEditingComplete,
    this.onChange,
    this.onFieldSubmitted,
    this.onTapOutside,
    this.onSaved,
    this.maxLines,
    this.minLines,
    this.maxLength,
    this.enabled,
    this.textInputType,
    this.textInputAction,
    this.textDirection,
    this.validator,
    this.maxLengthEnforcement,
    this.focusNode,
    this.autoValidateMode,
    this.scrollPhysics,
    this.scrollController,
    this.initialValue,
    this.keyboardAppearance,
    this.textAlignVertical,
    this.toolbarOptions,
    this.obscuringCharacter = "•",
    this.expands = false,
    this.readOnly = false,
    this.autocorrect = true,
    this.showLength = false,
    this.scrollPadding = const EdgeInsets.all(20.0),
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.titleField,
    this.obscure = false,
    this.prefixIcon,
    this.icon,
    this.hintTextStyle,
    this.textStyle,
    this.suffixIcon,
    this.suffix,
    this.prefix,
    this.hintText,
    this.labelText,
    this.inputFormatters,
    this.autoFocus,
    this.contentPadding,
    this.roundingCornersValue,
    this.filledColor,
    this.isErrorBorder = true,
    this.bordersColor,
    this.isPrefixIconConstraints = true,
  }) : super(key: key);

  final TextEditingController? controller;
  final void Function()? onTap;
  final void Function()? onEditingComplete;
  final void Function(String val)? onChange;
  final void Function(String val)? onFieldSubmitted;

  /// يُنادى عند النقرِ خارجَ الحقل.
  ///
  /// وتركُه فارغاً يُبقي سلوكَ فلاتر الافتراضيّ — وهو على أندرويد و iOS
  /// **ألّا يُغلق لوحةَ المفاتيحِ بلمسةٍ خارج الحقل** (انظر
  /// `_defaultOnTapOutside`: اللمسُ مستثنىً على الهاتف). فكلُّ حقلٍ يريد
  /// الإغلاقَ باللمسِ خارجَه عليه أن يُمرّر هذا بنفسِه.
  final TapRegionCallback? onTapOutside;
  final void Function(String? val)? onSaved;
  final int? maxLines;
  final int? minLines;
  final bool isErrorBorder;
  final int? maxLength;
  final bool? enabled;
  final TextInputType? textInputType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;
  final FormFieldValidator<String?>? validator;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final FocusNode? focusNode;
  final AutovalidateMode? autoValidateMode;
  final ScrollPhysics? scrollPhysics;
  final ScrollController? scrollController;
  final String? initialValue;
  final Brightness? keyboardAppearance;
  final TextAlignVertical? textAlignVertical;
  // ignore: deprecated_member_use
  final ToolbarOptions? toolbarOptions;
  final TextCapitalization textCapitalization;
  final TextAlign textAlign;
  final EdgeInsets scrollPadding;
  final bool expands;
  final bool readOnly;
  final bool autocorrect;
  final String obscuringCharacter;
  final String? titleField;
  final bool showLength;
  final bool obscure;
  final bool? autoFocus;
  final Widget? prefixIcon;
  final Widget? icon;
  final Widget? suffixIcon;
  final Widget? prefix;
  final Widget? suffix;
  final String? hintText;
  final TextStyle? hintTextStyle;
  final TextStyle? textStyle;
  final String? labelText;
  final List<TextInputFormatter>? inputFormatters;
  final EdgeInsetsGeometry? contentPadding;
  final Color? filledColor;
  final Color? bordersColor;
  final double? roundingCornersValue;
  final bool isPrefixIconConstraints;
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      onTap: onTap,
      onChanged: onChange,
      onFieldSubmitted: onFieldSubmitted,
      onTapOutside: onTapOutside,
      onEditingComplete: onEditingComplete,
      onSaved: onSaved,
      validator: validator,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: showLength ? maxLength : null,
      textAlign: textAlign,
      enabled: enabled,
      keyboardType: textInputType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      scrollPadding: scrollPadding,
      expands: expands,
      maxLengthEnforcement: maxLengthEnforcement,
      focusNode: focusNode,
      obscureText: obscure,
      obscuringCharacter: obscuringCharacter,
      autovalidateMode: autoValidateMode,
      readOnly: readOnly,
      scrollPhysics: scrollPhysics,
      scrollController: scrollController,
      autocorrect: false,
      autofocus: autoFocus ?? false,
      cursorColor: context.colorScheme.primary,
      initialValue: initialValue,
      keyboardAppearance: keyboardAppearance,
      textAlignVertical: textAlignVertical,
      textCapitalization: textCapitalization,
      // ignore: deprecated_member_use
      toolbarOptions: toolbarOptions,
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        if (textInputType == TextInputType.phone ||
            textInputType == TextInputType.number)
          FilteringTextInputFormatter.allow(RegExp("[0-9]")),
        ...?inputFormatters,
      ],
      style:
          textStyle ??
          context.textTheme.displayMedium?.rq.copyWith(
            color: const Color(0xff404040),
            decoration: TextDecoration.none,
            decorationColor: context.colorScheme.borderTextField,
          ),
      decoration: InputDecoration(
        errorMaxLines: 1,
        errorStyle: context.textTheme.bodyMedium?.mq.copyWith(
          color: const Color.fromARGB(255, 201, 22, 22),
          letterSpacing: 0.18,
          fontSize: 11,
          height: 0.8,
        ),
        prefix: prefix,
        prefixIconConstraints: isPrefixIconConstraints
            ? const BoxConstraints(
                maxWidth: 2,
                maxHeight: 2,
                minHeight: 2,
                minWidth: 2,
              )
            : null,
        border: OutlineInputBorder(
          borderSide: BorderSide(
            color: bordersColor ?? context.colorScheme.borderTextField,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: bordersColor ?? context.colorScheme.borderTextField,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: bordersColor ?? context.colorScheme.borderTextField,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: bordersColor ?? context.colorScheme.borderTextField,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: !isErrorBorder ? bordersColor! : context.colorScheme.error,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: !isErrorBorder ? bordersColor! : context.colorScheme.error,
            width: 0.4,
          ),
          borderRadius: BorderRadius.circular(
            roundingCornersValue ?? kbrBorderTextField,
          ),
        ),
        filled: true,
        fillColor: filledColor ?? context.colorScheme.white,
        contentPadding:
            contentPadding ??
            HWEdgeInsetsDirectional.only(
              start: 20,
              end: 10,
              bottom: 12,
              top: 12,
            ),
        prefixIcon: prefixIcon,
        icon: icon,
        suffixIcon: suffixIcon,
        suffix: suffix,
        hintText: hintText?.tr(),
        hintStyle:
            hintTextStyle ??
            context.textTheme.displayMedium?.rq.copyWith(
              color: context.colorScheme.grey200,
            ),
        labelText: labelText?.tr(),
        labelStyle: context.textTheme.titleLarge?.copyWith(
          color: context.colorScheme.hint,
        ),
      ),
    );
  }
}
