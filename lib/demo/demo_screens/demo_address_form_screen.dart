/// نموذجُ العنوان بالديمو — `settings/profile/address/new`.
///
/// [AddressFormPageV2] نقيّةٌ وتأخذ وسائطَها كاملةً، فهذا حاوٍ يملؤها بعيّنة
/// الويب. والمضيفُ الحقيقيُّ `AddressFormHostV2` يقرأ `OrderBloc` ليحفظ
/// ويجلب الخريطة — فلا يُستعمل هنا.
///
/// والخريطة: `MapPickerPageV2` نقيّة، لكنّها تطلب خدمةَ خرائطَ حيّة. والديمو
/// بلا شبكة، فيُرسم مكانُها لوحُ الملفّ ساكناً — وهذا ما يحكم عليه الأدمن:
/// البطاقةُ تكبر، والحبّةُ تتبدّل، والحقولُ تعمل.
library;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:trydos/common/constant/design/xd_design.dart';
import 'package:trydos/features/home/presentation/pages/profile_v2/address_form_page_v2.dart';

class DemoAddressFormScreen extends StatefulWidget {
  const DemoAddressFormScreen({super.key});

  @override
  State<DemoAddressFormScreen> createState() => _DemoAddressFormScreenState();
}

class _DemoAddressFormScreenState extends State<DemoAddressFormScreen> {
  final TextEditingController _detail = TextEditingController();
  final TextEditingController _title = TextEditingController();

  /// وُضع الدبّوس: تكبر بطاقةُ الخريطة وتتبدّل الحبّة.
  bool _located = false;

  @override
  void dispose() {
    _detail.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AddressFormPageV2(
      map: const _DemoMap(),
      located: _located,
      onLocate: () => setState(() => _located = true),
      // دولةُ العيّنة — تركيا، كما يرسم الملفّ مفتاحَها `+90`.
      countryName: 'Turkey',
      countryFlag: null,
      onPickCountry: () {},
      // قبل الدبّوس: أسماءُ المستويات تلميحاً. وبعده: ما حلّه.
      placeLine: _located
          ? 'Kadıköy, Caferağa, Moda Caddesi'
          : 'Province, District, Neighbourhood, Street',
      placeDone: _located,
      detail: _detail,
      title: _title,
      onSave: () {},
    );
  }
}

/// مكانُ الخريطة في الديمو.
///
/// `MapPickerPageV2` تطلب خدمةً حيّة، والديمو بلا شبكة. فهذا سطحٌ ساكنٌ
/// بلون حقل اللوح، يُظهر حجمَ البطاقة وحركتَها وهي تكبر.
class _DemoMap extends StatelessWidget {
  const _DemoMap();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: XdColors.field,
      child: Center(
        child: Text(
          'Map',
          style: TextStyle(
            fontFamily: 'Quicksand-Medium',
            fontSize: 12.sp,
            color: XdColors.hint,
          ),
        ),
      ),
    );
  }
}
