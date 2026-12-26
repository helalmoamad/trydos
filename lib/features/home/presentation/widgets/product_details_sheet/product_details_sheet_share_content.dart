// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:math';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart' as cupertino;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get_it/get_it.dart';
import 'package:trydos/common/constant/constant.dart';
import 'package:trydos/config/theme/typography.dart';
import 'package:trydos/core/domin/repositories/prefs_repository.dart';
import 'package:trydos/core/utils/extensions/build_context.dart';
import 'package:flutter_inset_box_shadow/flutter_inset_box_shadow.dart';
import 'package:flutter/material.dart' hide BoxDecoration, BoxShadow;
import 'package:trydos/features/chat/presentation/manager/chat_state.dart';
import 'package:trydos/features/home/presentation/widgets/share_products_with_social_media/build_social_buttons.dart';
import '../../../../../common/helper/helper_functions.dart';
import '../../../../../core/utils/responsive_padding.dart';
import '../../../../../generated/locale_keys.g.dart';

import '../../../../app/app_widgets/app_text_field.dart';
import '../../../../app/my_cached_network_image.dart';
import '../../../../app/my_text_widget.dart';
import '../../../../calls/presentation/widgets/no_image_widget.dart';
import '../../../../chat/data/models/my_chats_response_model.dart';
import '../../../../chat/presentation/manager/chat_bloc.dart';
import '../../../data/models/get_product_listing_without_filters_model.dart'
    as product;

class ProductDetailsSheetShareContent extends cupertino.StatefulWidget {
  const ProductDetailsSheetShareContent({
    super.key,
    required this.idsOfChatCardsToShare,
    required this.productItem,
    required this.currentColor,
    required this.currentSize,
    required this.productDescription,
    this.scrollController,
  });
  final String currentColor;
  final String currentSize;
  final product.Products productItem;
  final String productDescription;
  final ValueNotifier<List<String>> idsOfChatCardsToShare;
  final ScrollController? scrollController;

  @override
  cupertino.State<ProductDetailsSheetShareContent> createState() =>
      _ProductDetailsSheetShareContentState();
}

class _ProductDetailsSheetShareContentState
    extends cupertino.State<ProductDetailsSheetShareContent> {
  /// نصُّ البحثِ الحاليّ.
  ///
  /// محفوظٌ في الحالةِ لا في `ValueNotifier` يُملأ أثناءَ البناء. فلوحةُ
  /// المفاتيحِ تُغيّر `MediaQuery`، فتُعاد بناءُ اللوحةِ كلِّها، وكلُّ إعادةِ
  /// بناءٍ كانت تُعيد تعيينَ القائمةِ كاملةً فتمحو نتيجةَ البحث.
  String _query = '';

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final GlobalKey _searchFieldKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChange);
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChange);
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// يرفع حقلَ البحثِ إلى أعلى الجزءِ الظاهرِ حين تُفتح لوحةُ المفاتيح.
  ///
  /// فاللوحةُ تُغطّي أسفلَ الشاشة، ولوحُ المشاركةِ ملصَقٌ بأسفلِها — والنتائجُ
  /// تقع تحتَ الحقلِ مباشرةً. فإن صار الحقلُ في أعلى ما يُرى، ظهرت النتائجُ
  /// تحتَه في الحيّزِ الباقي فوقَ لوحةِ المفاتيح.
  void _onSearchFocusChange() {
    if (!_searchFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final BuildContext? fieldContext = _searchFieldKey.currentContext;
      if (fieldContext == null) return;
      // والمحاذاةُ الافتراضيّةُ هي الحافّةُ العليا — وهي المطلوبةُ هنا.
      Scrollable.ensureVisible(
        fieldContext,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _dismissKeyboard() => _searchFocus.unfocus();

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
    _dismissKeyboard();
  }

  /// يُرشّح المحادثاتِ بالاسمِ أو بالرقم.
  List<Chat> _filtered(List<Chat> source) {
    if (_query.isEmpty) return source;
    final String needle = _query.toLowerCase();
    final List<Chat> matched = [];
    for (final Chat chat in source) {
      final ChannelMember member = chat.channelMembers!.firstWhere(
        (element) => element.userId != GetIt.I<PrefsRepository>().myChatId,
      );
      if ((chat.channelName ?? LocaleKeys.unknown_user.tr())
              .toLowerCase()
              .contains(needle) ||
          (member.user?.mobilePhone ?? LocaleKeys.no_num.tr())
              .toLowerCase()
              .contains(needle)) {
        matched.add(chat);
      }
    }
    return matched;
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return ScrollConfiguration(
      behavior: const cupertino.CupertinoScrollBehavior(),
      child: ListView(
        controller: widget.scrollController,
        shrinkWrap: true,
        physics: const cupertino.ClampingScrollPhysics(),
        // سحبُ القائمةِ يُغلق لوحةَ المفاتيح — وهي أوّلُ حركةٍ يجرّبها
        // المستخدمُ حين تحجب ما تحتَها.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // ومساحةٌ بقدرِ ارتفاعِ اللوحة، فيبقى في القائمةِ ما يكفي من امتدادٍ
        // لرفعِ النتائجِ من خلفِها إلى الحيّزِ الظاهر.
        padding: EdgeInsets.only(bottom: keyboardInset),
        children: [
          10.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                AppAssets.shareSvg,
                // ignore: deprecated_member_use
                color: const Color(0xff505050),
                height: 20.h,
              ),
              SizedBox(width: 10.w),
              MyTextWidget(
                '${LocaleKeys.share_this_product_with.tr()}',
                style: context.textTheme.bodyMedium?.mq.copyWith(
                  color: const Color(0xff505050),
                ),
              ),
            ],
          ),
          if (!(GetIt.I<PrefsRepository>().isVerifiedPhone ?? false)) ...{
            cupertino.Container(
              height: 280.h,
              child: cupertino.Column(
                mainAxisAlignment: cupertino.MainAxisAlignment.center,
                children: [
                  MyTextWidget(
                    '${LocaleKeys.you_must_login_to_share_product_with_chats.tr()}',
                    style: context.textTheme.bodyMedium?.bq.copyWith(
                      color: const Color(0xffff0000),
                    ),
                  ),
                  const cupertino.Spacer(),
                ],
              ),
            ),
          } else ...{
            10.verticalSpace,
            Material(
              color: Colors.transparent,
              child: Padding(
                padding: HWEdgeInsets.symmetric(
                  horizontal: 20.w,
                ).copyWith(bottom: 10.h),
                child: AppTextField(
                  key: _searchFieldKey,
                  controller: _searchController,
                  focusNode: _searchFocus,
                  filledColor: const Color(0xffF8F8F8),
                  bordersColor: const Color(0xffF8F8F8),
                  hintText: '${LocaleKeys.search.tr()}',
                  roundingCornersValue: 30,
                  // مفتاحُ «تمّ» في لوحةِ المفاتيحِ نفسِها، بدلَ «سطرٍ جديد».
                  //
                  // و«تمّ» لا «بحث»: فالترشيحُ يجري مع كلِّ حرفٍ في `onChange`،
                  // فليس لمفتاحِ الإجراءِ بحثٌ يُجريه — عملُه الإغلاقُ وحدَه.
                  // وهو يظهر على أندرويد و iOS كليهما، و iOS لا مفتاحَ إغلاقٍ
                  // في لوحتِه غيرُه.
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _dismissKeyboard(),
                  // ولمسةٌ خارجَ الحقلِ تُغلقها كذلك: فلاتر لا تفعل هذا من
                  // تلقاءِ نفسِها على الهاتف.
                  onTapOutside: (_) => _dismissKeyboard(),
                  onChange: (String text) => setState(() => _query = text),
                  textStyle: context.textTheme.titleMedium?.lq.copyWith(
                    color: const Color(0xff8D8D8D),
                  ),
                  hintTextStyle: context.textTheme.bodySmall?.lq.copyWith(
                    color: const Color(0xff8D8D8D),
                  ),
                  prefixIcon: Padding(
                    padding: HWEdgeInsetsDirectional.only(
                      top: 15.h,
                      bottom: 15.h,
                    ),
                    child: SvgPicture.asset(AppAssets.searchOutlinedSvg),
                  ),
                  // مخرجٌ ظاهرٌ دائماً: يمسح البحثَ ويُغلق اللوحةَ معاً.
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: Color(0xff8D8D8D),
                          ),
                          onPressed: _clearSearch,
                        ),
                ),
              ),
            ),
            ValueListenableBuilder<List<String>>(
              valueListenable: widget.idsOfChatCardsToShare,
              builder: (context, channelIds, _) {
                return BlocBuilder<ChatBloc, ChatState>(
                  builder: (context, state) {
                    final List<Chat> allChats = [
                      ...state.pinnedChats,
                      ...state.chats,
                    ];
                    allChats.sort((a, b) {
                      if ((a.messages?.isEmpty ?? true) &&
                          (b.messages?.isEmpty ?? true)) {
                        return 0;
                      }
                      if (a.messages?.isEmpty ?? true) {
                        return 1; // a < b
                      }
                      if (b.messages?.isEmpty ?? true) {
                        return -1;
                      }
                      return b.messages!.first.createdAt!.compareTo(
                        a.messages!.first.createdAt!,
                      );
                    });
                    final List<Chat> matched = _filtered(allChats);
                    final List<Chat> displayedChats = matched
                        .getRange(0, min(10, matched.length))
                        .toList();
                    return Align(
                      child: Wrap(
                        children: List.generate(
                          displayedChats.length,
                          (index) => ChatCardForShare(
                            index: index,
                            channelMember: displayedChats[index]
                                .channelMembers!
                                .firstWhere(
                                  (member) =>
                                      member.userId !=
                                      GetIt.I<PrefsRepository>().myChatId,
                                ),
                            onTap: () {
                              // اختيارُ جهةٍ يعني انتهاءَ البحث، فلا داعيَ
                              // لبقاءِ لوحةِ المفاتيحِ فوقَ بقيّةِ اللوح.
                              _dismissKeyboard();
                              if (!widget.idsOfChatCardsToShare.value.contains(
                                displayedChats[index].id.toString(),
                              )) {
                                widget.idsOfChatCardsToShare.value.add(
                                  displayedChats[index].id.toString(),
                                );
                                //////////////////////////////
                                // FirebaseAnalyticsService
                                //     .logEventForSession(
                                //   eventName: AnalyticsEventsConst
                                //       .buttonClicked,
                                //   executedEventName:
                                //       AnalyticsButtonsEventNameConst
                                //           .shareWithChatButton,
                                // );
                              } else {
                                widget.idsOfChatCardsToShare.value.remove(
                                  displayedChats[index].id.toString(),
                                );
                              }
                              widget.idsOfChatCardsToShare
                                  // ignore: invalid_use_of_protected_member
                                  .notifyListeners();
                            },
                            selected: channelIds.contains(
                              displayedChats[index].id.toString(),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          },
          buildSocialButtons(
            currentColor: widget.currentColor,
            currentSize: widget.currentSize,
            product: widget.productItem,
            text: "${widget.productDescription}",
            productSlugForULr: widget.productItem.slug ?? "",
            productId: widget.productItem.productId.toString(),
          ),
        ],
      ),
    );
  }
}

class ChatCardForShare extends StatelessWidget {
  const ChatCardForShare({
    super.key,
    required this.index,
    required this.selected,
    this.onTap,
    required this.channelMember,
  });

  final int index;
  final bool selected;
  final ChannelMember channelMember;

  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final String receiverName, fullReceiverName;
    if (channelMember.user?.name == null) {
      receiverName = LocaleKeys.uk.tr();
      fullReceiverName =
          channelMember.user?.mobilePhone ?? "${LocaleKeys.unknown_user.tr()}";
    } else {
      receiverName = HelperFunctions.getTheFirstTwoLettersOfName(
        channelMember.user!.name!,
      );
      fullReceiverName = channelMember.user!.name!;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        onTap: onTap,
        child: Padding(
          padding: HWEdgeInsets.only(
            right: (index != 4 && index != 9) ? 10.h : 0,
            top: index > 4 ? 20.h : 0,
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20.r),
                      boxShadow: selected
                          ? null
                          : [
                              const BoxShadow(
                                color: Color(0x29000000),
                                offset: Offset(0, 3),
                                blurRadius: 6,
                              ),
                            ],
                      border: selected
                          ? Border.all(color: const Color(0xff0859D9))
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20.r),
                      child: Stack(
                        children: [
                          Opacity(
                            opacity: selected ? 0.5 : 1,
                            child: Container(
                              width: 70.w - (selected ? 2 : 0),
                              height: 80.h - (selected ? 2 : 0),
                              decoration: const BoxDecoration(),
                              child: channelMember.user?.photoPath == null
                                  ? NoImageWidget(
                                      width: 70.w - (selected ? 2 : 0),
                                      height: 80 - (selected ? 2 : 0),
                                      textStyle: context
                                          .textTheme
                                          .bodyMedium
                                          ?.bq
                                          .copyWith(
                                            color: const Color(0xff6638FF),
                                            letterSpacing: 0.18,
                                            height: 1.33,
                                          ),
                                      name: receiverName,
                                    )
                                  : MyCachedNetworkImage(
                                      imageUrl: channelMember.user?.photoPath,
                                      imageFit: BoxFit.cover,
                                      width: 70.w - (selected ? 2 : 0),
                                      height: 80.h - (selected ? 2 : 0),
                                      imageWidth: 70.w - (selected ? 2 : 0),
                                      imageHeight: 80.h - (selected ? 2 : 0),
                                    ),
                            ),
                          ),
                          Container(
                            width: 70.w - (selected ? 2 : 0),
                            height: 80.h - (selected ? 2 : 0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20.r),
                              boxShadow: [
                                BoxShadow(
                                  offset: const Offset(0, 3),
                                  blurRadius: 6,
                                  // ignore: deprecated_member_use
                                  color: Colors.white.withOpacity(0.5),
                                  inset: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  10.verticalSpace,
                  cupertino.SizedBox(
                    width: 70.w - (selected ? 2 : 0),
                    child: MyTextWidget(
                      fullReceiverName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.rq.copyWith(
                        color: const Color(0xff505050),
                      ),
                    ),
                  ),
                ],
              ),
              selected
                  ? Positioned(
                      right: 0,
                      child: SvgPicture.asset(
                        AppAssets.shareSvg,
                        height: 20.h,
                        // ignore: deprecated_member_use
                        color: const Color(0xff0859D9),
                      ),
                    )
                  : const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}
