import 'package:easy_localization/easy_localization.dart';
import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:trydos/common/constant/configuration/media_server_url_routes.dart';
import 'package:trydos/common/constant/design/assets_provider.dart';
import 'package:trydos/common/helper/show_message.dart';
import 'package:trydos/core/utils/extensions/build_context.dart';
import 'package:trydos/core/utils/extensions/list.dart';
import 'package:trydos/core/utils/extensions/string.dart';
import 'package:trydos/features/app/app_widgets/loading_indicator/trydos_loader.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_bloc.dart';
import 'package:trydos/features/app/blocs/app_bloc/app_event.dart';
import 'package:trydos/features/authentication/presentation/widgets/guest_phone_verification_dialog.dart';
import 'package:trydos/features/home/data/models/get_product_filters_model.dart';
import 'package:trydos/features/home/data/models/get_product_listing_with_filters_model.dart'
    as filter;
import 'package:trydos/features/home/presentation/manager/BoutiqueBloc/boutique_bloc.dart';
import 'package:trydos/features/home/presentation/manager/BoutiqueBloc/boutique_event.dart';
import 'package:trydos/features/home/presentation/manager/BoutiqueBloc/boutique_state.dart';
import 'package:trydos/features/home/presentation/manager/categoryBloc/category_bloc.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_bloc.dart';
import 'package:trydos/features/home/presentation/pages/product_details_page_new.dart';
import 'package:trydos/features/home/presentation/pages/product_listing_page.dart';
import 'package:trydos/features/home/presentation/widgets/cart_section/payment_method.dart';
import 'package:trydos/generated/locale_keys.g.dart';
import 'package:trydos/service/firebase_analytics_service/analytics_const/analytics_buttons_event_name.dart';
import 'package:trydos/service/firebase_analytics_service/analytics_const/analytics_events.dart';
import 'package:trydos/service/firebase_analytics_service/analytics_const/analytics_screens.dart';
import 'package:trydos/service/firebase_analytics_service/firebase_analytics_service.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../config/theme/typography.dart';
import 'package:trydos/service/language_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:trydos/core/utils/theme_state.dart';
import 'package:trydos/features/chat/presentation/widgets/chat_widgets/no_image_widget.dart';
import 'package:trydos/features/story/presentation/bloc/story_bloc.dart';
import 'package:video_player/video_player.dart';
import '../../../../common/helper/helper_functions.dart';
import '../../../app/my_cached_network_image.dart';
import 'package:flutter/material.dart' as positioned;
import '../../../app/my_text_widget.dart';
import '../../../app/trydos_shimmer_loading.dart';
import '../../../home/presentation/manager/homeBloc/home_event.dart'
    as homeEvent;
import '../../../home/presentation/manager/homeBloc/home_state.dart';
import '../../data/models/get_stories_model.dart';
import '../bloc/story_state.dart';
import '../widget/animated_builder.dart';
import '../widget/delete_story_confirm_dialog.dart';
import 'dart:ui';
import 'package:trydos/common/helper/dev_log.dart';
import 'package:trydos/common/helper/media_url.dart';

// ignore: must_be_immutable
class StoryCollection extends StatefulWidget {
  final int collectionIndex;
  final AnimationController animatedController;
  final bool stopAnimationAndVideo;
  final bool screenChanged;
  final void Function(int collectionIndex, bool isReachTheLeftMost)
  onReachStoryAtEdge;

  @override
  State<StoryCollection> createState() => _StoryCollectionState();

  const StoryCollection({
    Key? key,
    required this.collectionIndex,
    required this.animatedController,
    required this.onReachStoryAtEdge,
    required this.screenChanged,
    required this.stopAnimationAndVideo,
  }) : super(key: key);
}

class _StoryCollectionState extends ThemeState<StoryCollection> {
  late PageController pageController;
  VideoPlayerController? _videoController;
  bool fromLogin = false;
  final ValueNotifier<bool> animate = ValueNotifier(false);
  Duration animationDuration = const Duration(milliseconds: 500);

  final ValueNotifier<int> pageContent = ValueNotifier(0);
  LongPressDownDetails details = const LongPressDownDetails();
  var init;
  late AppBloc appBloc;
  late HomeBloc homeBloc;
  late BoutiqueBloc boutiqueBloc;
  late CategoryBloc categoryBloc;
  bool fromBoutiqueListing = false;

  /// Single status listener registered on the parent-owned animation
  /// controller. Kept as a field so each rebuild replaces (not duplicates) it
  /// and dispose can detach it — stale duplicates used to call stop() on an
  /// already-disposed controller ('_ticker != null' assertion).
  void Function(AnimationStatus)? _animStatusListener;
  @override
  void initState() {
    appBloc = BlocProvider.of<AppBloc>(context);
    categoryBloc = BlocProvider.of<CategoryBloc>(context);
    homeBloc = BlocProvider.of<HomeBloc>(context);
    boutiqueBloc = BlocProvider.of<BoutiqueBloc>(context);
    debugPrint('initState ${widget.collectionIndex}');
    // تهيئة مبدئية آمنة حتى لا يُرمى LateInitializationError إذا استُدعي
    // dispose قبل تنفيذ build (تنقّل سريع ستوري <-> تفاصيل المنتج).
    // build يعيد ضبط initialPage بالقيمة الصحيحة قبل أول رسم، فلا يتغيّر السلوك.
    pageController = PageController();
    GetIt.I<StoryBloc>().add(
      StorySelectedEvent(
        collectionIndex: widget.collectionIndex,
        selectedStoryIndexInCollection: -1,
        currentPage: -1,
      ),
    );
    super.initState();
  }

  @override
  void dispose() {
    if (_animStatusListener != null) {
      try {
        widget.animatedController.removeStatusListener(_animStatusListener!);
      } catch (_) {
        // The controller may already be disposed by its owner.
      }
      _animStatusListener = null;
    }
    pageController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: widget.collectionIndex,
      createRectTween: HeroAnimationAsset.customTweenRect,
      child: BlocConsumer<StoryBloc, StoryState>(
        listener: (ctx, state) {},
        buildWhen: (previous, current) =>
            previous
                    .storiesCollections[widget.collectionIndex]
                    .selectedStoriesStatusForCollection !=
                current
                    .storiesCollections[widget.collectionIndex]
                    .selectedStoriesStatusForCollection ||
            previous.currentStoryInEachCollection[widget.collectionIndex] !=
                current.currentStoryInEachCollection[widget.collectionIndex] ||
            previous
                    .storiesCollections[widget.collectionIndex]
                    .stories!
                    .length !=
                current
                    .storiesCollections[widget.collectionIndex]
                    .stories!
                    .length,
        builder: (context, state) {
          //todo the initial story
          //        int currentInitialIndex = state.currentStoryInEachCollection!;
          //        List<Story> collectionOfSelectedStory =
          //            state.stories[widget.collectionIndex].stories!;
          //        var currentStoryInEachCollection = collectionOfSelectedStory[currentInitialIndex];
          pageController = PageController(
            initialPage:
                state.currentStoryInEachCollection[widget.collectionIndex] ?? 0,
          );
          // Replace (never accumulate) the status listener: adding a new one on
          // every rebuild leaked duplicates, and a stale duplicate could call
          // stop() on an already-disposed controller.
          if (_animStatusListener != null) {
            widget.animatedController.removeStatusListener(
              _animStatusListener!,
            );
          }
          _animStatusListener = (status) {
            if (!mounted) return;
            if (status == AnimationStatus.completed) {
              widget.animatedController.stop();
              widget.animatedController.reset();

              if (((state.currentStoryInEachCollection[widget
                              .collectionIndex] ??
                          0) +
                      1) >=
                  state
                      .storiesCollections[widget.collectionIndex]
                      .stories!
                      .length) {
                widget.onReachStoryAtEdge.call(widget.collectionIndex, false);
              } else {
                //   Future.delayed(Duration(milliseconds: 330),
                //         () => Navigator.of(context).pop());
                GetIt.I<StoryBloc>().add(
                  StorySelectedEvent(
                    collectionIndex: widget.collectionIndex,
                    currentPage: -1,
                    selectedStoryIndexInCollection:
                        state.currentStoryInEachCollection[widget
                            .collectionIndex]! +
                        1,
                  ),
                );
              }
            }
          };
          widget.animatedController.addStatusListener(_animStatusListener!);
          return Stack(
            children: [
              //          MyTextWidget('${state.selectedStoriesStatus}'),
              //          state.selectedStoriesStatus==SelectedStoriesStatus.success?MyTextWidget('${state.imageDetail!.width}'):MyTextWidget('data')
              GestureDetector(
                onLongPressDown: (LongPressDownDetails detailsLongPress) {
                  details = detailsLongPress;
                },
                onLongPressStart: (_) {
                  widget.animatedController.stop();
                  _videoController?.pause();
                },
                onLongPressUp: () {
                  final double screenHeight = MediaQuery.of(
                    context,
                  ).size.height;
                  final double dy = details.localPosition.dy;
                  if (dy > screenHeight * 3 / (3.7.h)) {
                    return;
                  }
                  widget.animatedController.forward();
                  _videoController?.play();
                },

                // onVerticalDragUpdate: (details) {
                //   if (details.delta.direction > 0) {
                //     Navigator.pop(context);
                //   }
                // },
                onLongPressCancel: () {
                  final double screenHeight = MediaQuery.of(
                    context,
                  ).size.height;
                  final double screenWidth = MediaQuery.of(context).size.width;
                  final double dx = details.localPosition.dx;
                  final double dy = details.localPosition.dy;
                  if (dy > screenHeight * 3 / (3.7.h)) {
                    return;
                  }
                  debugPrint(dx.toString());
                  _videoController?.dispose();
                  _videoController = null;
                  init = null;
                  if (LanguageService.rtl) {
                    devLog("rtlfffffffffffffffffffffffffffff ");
                    if (dx < screenWidth * 1 / 2) {
                      devLog("rtlfffffffffff54");
                      widget.animatedController.stop();
                      widget.animatedController.reset();
                      if ((state.currentStoryInEachCollection[widget
                                  .collectionIndex]! +
                              1) >=
                          state
                              .storiesCollections[widget.collectionIndex]
                              .stories!
                              .length) {
                        GetIt.I<StoryBloc>().add(
                          StorySelectedEvent(
                            collectionIndex: widget.collectionIndex,
                            selectedStoryIndexInCollection: 0,
                            currentPage: -1,
                          ),
                        );
                        Navigator.of(context).pop();
                      } else {
                        GetIt.I<StoryBloc>().add(
                          StorySelectedEvent(
                            collectionIndex: widget.collectionIndex,
                            currentPage: -1,
                            selectedStoryIndexInCollection:
                                state.currentStoryInEachCollection[widget
                                    .collectionIndex]! +
                                1,
                          ),
                        );
                      }
                    } else if (dx > screenWidth * 1 / 2) {
                      widget.animatedController.stop();
                      widget.animatedController.reset();
                      if ((state.currentStoryInEachCollection[widget
                                  .collectionIndex]! -
                              1) >
                          0) {
                        context.read<StoryBloc>().add(
                          StorySelectedEvent(
                            selectedStoryIndexInCollection:
                                state.currentStoryInEachCollection[widget
                                    .collectionIndex]! -
                                1,
                            currentPage: -1,
                            collectionIndex: widget.collectionIndex,
                          ),
                        );
                      } else {
                        context.read<StoryBloc>().add(
                          StorySelectedEvent(
                            currentPage: -1,
                            selectedStoryIndexInCollection: 0,
                            collectionIndex: widget.collectionIndex,
                          ),
                        );
                      }
                    }
                  } else {
                    if (dx > screenWidth * 1 / 2) {
                      widget.animatedController.stop();
                      widget.animatedController.reset();
                      if ((state.currentStoryInEachCollection[widget
                                  .collectionIndex]! +
                              1) >=
                          state
                              .storiesCollections[widget.collectionIndex]
                              .stories!
                              .length) {
                        widget.onReachStoryAtEdge.call(
                          widget.collectionIndex,
                          false,
                        );
                      } else {
                        GetIt.I<StoryBloc>().add(
                          StorySelectedEvent(
                            collectionIndex: widget.collectionIndex,
                            currentPage: -1,
                            selectedStoryIndexInCollection:
                                state.currentStoryInEachCollection[widget
                                    .collectionIndex]! +
                                1,
                          ),
                        );
                        FirebaseAnalyticsService.logEventForSession(
                          executedEventName:
                              AnalyticsButtonsEventNameConst.VIEW_STORY_BUTTON,
                          eventName: AnalyticsEventsConst.VIEW_STORY,
                          extraParams: {
                            "link":
                                state
                                    .storiesCollections[widget.collectionIndex]
                                    .stories![state
                                        .currentStoryInEachCollection[widget
                                        .collectionIndex]!]
                                    .oneLink ??
                                "",
                            "link_product":
                                (state
                                            .storiesCollections[widget
                                                .collectionIndex]
                                            .stories![state
                                                .currentStoryInEachCollection[widget
                                                .collectionIndex]!]
                                            .oneLink ??
                                        "") !=
                                    ""
                                ? 'true'
                                : 'false',
                            "story_id": state
                                .storiesCollections[widget.collectionIndex]
                                .stories![state
                                    .currentStoryInEachCollection[widget
                                    .collectionIndex]!]
                                .id
                                .toString(),
                            'screen_name': GlobalScreenConst.STORY_SCREEN,
                          },
                        );
                      }
                    } else if (dx < screenWidth * 1 / 2) {
                      widget.animatedController.stop();

                      widget.animatedController.reset();
                      if ((state.currentStoryInEachCollection[widget
                                  .collectionIndex]! -
                              1) >
                          0) {
                        context.read<StoryBloc>().add(
                          StorySelectedEvent(
                            currentPage: -1,
                            selectedStoryIndexInCollection:
                                state.currentStoryInEachCollection[widget
                                    .collectionIndex]! -
                                1,
                            collectionIndex: widget.collectionIndex,
                          ),
                        );
                      } else {
                        widget.onReachStoryAtEdge.call(
                          widget.collectionIndex,
                          true,
                        );
                      }
                    }
                  }
                },
                child: PageView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  controller: pageController,
                  itemBuilder: (context, index) {
                    //todo check whether photo or video and start processing
                    if (state
                            .storiesCollections[widget.collectionIndex]
                            .selectedStoriesStatusForCollection ==
                        SelectedStoriesStatus.failure)
                      return Center(
                        child: ElevatedButton(
                          onPressed: () {
                            GetIt.I<StoryBloc>().add(
                              StorySelectedEvent(
                                currentPage: -1,
                                selectedStoryIndexInCollection:
                                    state.currentStoryInEachCollection[widget
                                        .collectionIndex]!,
                                collectionIndex: widget.collectionIndex,
                              ),
                            );
                          },
                          child: MyTextWidget(LocaleKeys.try_again.tr()),
                        ),
                      );
                    else if (state
                            .storiesCollections[widget.collectionIndex]
                            .stories![state.currentStoryInEachCollection[widget
                                .collectionIndex]!]
                            .isPhoto ==
                        1) {
                      widget.animatedController.duration = const Duration(
                        seconds: 4,
                      );
                      widget.animatedController.forward();
                      if (state
                              .storiesCollections[widget.collectionIndex]
                              .selectedStoriesStatusForCollection ==
                          SelectedStoriesStatus.loading) {
                        widget.animatedController.stop();
                        return TrydosShimmerLoading(
                          width: 60.w,
                          height: 60.h,
                          logoTextHeight: 14.h,
                          logoTextWidth: 20.w,
                        );
                      }
                      if (state
                                  .storiesCollections[widget.collectionIndex]
                                  .selectedStoriesStatusForCollection ==
                              SelectedStoriesStatus.success ||
                          state
                                  .storiesCollections[widget.collectionIndex]
                                  .selectedStoriesStatusForCollection ==
                              SelectedStoriesStatus.init) {
                        widget.animatedController.forward();
                        if (widget.stopAnimationAndVideo) {
                          devLog("111111111111111111111111");
                          widget.animatedController.stop();
                        } else {
                          devLog("112222222222222211111111111");
                          widget.animatedController.forward();
                        }
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            MyCachedNetworkImage(
                              fromStory: true,
                              imageUrl: state
                                  .storiesCollections[widget.collectionIndex]
                                  .stories![state
                                      .currentStoryInEachCollection[widget
                                      .collectionIndex]!]
                                  .photoPath
                                  .asMediaUrlOrEmpty,
                              callWhenDisplayImage: () {
                                Story story =
                                    state
                                        .storiesCollections[widget
                                            .collectionIndex]
                                        .stories![state
                                        .currentStoryInEachCollection[widget
                                        .collectionIndex]!];

                                if (!(story.isSeen ?? false)) {
                                  GetIt.I<StoryBloc>().add(
                                    IncreaseViewersEvent(
                                      collectionId: state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .id
                                          .toString(),
                                      storyId: story.id.toString(),
                                    ),
                                  );
                                }
                                if (widget.stopAnimationAndVideo) {
                                  widget.animatedController.stop();
                                } else {
                                  Future.delayed(
                                    const Duration(milliseconds: 300),
                                    () => widget.animatedController.forward(),
                                  );
                                }
                              },
                              callWhenLoadingImage: () {
                                widget.animatedController.stop();
                              },
                              width:
                                  state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .imageDetail ==
                                      null
                                  ? 1.sw
                                  : state
                                        .storiesCollections[widget
                                            .collectionIndex]
                                        .imageDetail!
                                        .width
                                        .toDouble(),
                              height:
                                  state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .imageDetail ==
                                      null
                                  ? (1.sh - 50)
                                  : state
                                        .storiesCollections[widget
                                            .collectionIndex]
                                        .imageDetail!
                                        .height
                                        .toDouble(),
                              imageFit: BoxFit.contain,
                            ),
                            state
                                    .storiesCollections[widget.collectionIndex]
                                    .stories![state
                                        .currentStoryInEachCollection[widget
                                        .collectionIndex]!]
                                    .productSlug
                                    .isNullOrEmpty
                                ? state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .stories![state
                                              .currentStoryInEachCollection[widget
                                              .collectionIndex]!]
                                          .oneLink
                                          .isNullOrEmpty
                                      ? const SizedBox.shrink()
                                      : positioned.Positioned(
                                          bottom: 25,
                                          child: _handleWithUrlWidget(
                                            (state
                                                    .storiesCollections[widget
                                                        .collectionIndex]
                                                    .stories![state
                                                        .currentStoryInEachCollection[widget
                                                        .collectionIndex]!]
                                                    .oneLink ??
                                                ""),
                                          ),
                                        )
                                : positioned.Positioned(
                                    bottom: 25,
                                    child: _handleWithProductWidget(
                                      state
                                              .storiesCollections[widget
                                                  .collectionIndex]
                                              .stories![state
                                                  .currentStoryInEachCollection[widget
                                                  .collectionIndex]!]
                                              .productId ??
                                          "",
                                      state
                                              .storiesCollections[widget
                                                  .collectionIndex]
                                              .stories![state
                                                  .currentStoryInEachCollection[widget
                                                  .collectionIndex]!]
                                              .productSlug ??
                                          "",
                                    ),
                                  ),
                          ],
                        );
                      } else {
                        widget.animatedController.stop();
                        return Container();
                      }
                    } else {
                      if (_videoController == null) {
                        /* if (!mediaServerIsS3) {
                          _videoController = VideoPlayerController.networkUrl(
                            Uri.parse(
                              state
                                  .storiesCollections[widget.collectionIndex]
                                  .stories![state
                                      .currentStoryInEachCollection[widget
                                      .collectionIndex]!]
                                  .fullVideoPath
                                  .asMediaUrlOrEmpty,
                            ),
                          );
                        } else {*/
                        final String rawVideoUrl =
                            state
                                .storiesCollections[widget.collectionIndex]
                                .stories![state
                                    .currentStoryInEachCollection[widget
                                    .collectionIndex]!]
                                .fullVideoPath
                                .asMediaUrl ??
                            '';

                        Uri videoUri = Uri.parse(rawVideoUrl);

                        if (!videoUri.queryParameters.containsKey('target')) {
                          videoUri = videoUri.replace(
                            queryParameters: {
                              ...videoUri.queryParameters,
                              'target': 'story',
                            },
                          );
                        }

                        // Android TLS rejects underscore hostnames with HTTPS (media_server...).
                        if (!kIsWeb &&
                            Platform.isAndroid &&
                            videoUri.scheme == 'https' &&
                            videoUri.host == 'media_server.ramaaz.dev') {
                          videoUri = videoUri.replace(scheme: 'http');
                        }

                        _videoController = VideoPlayerController.networkUrl(
                          httpHeaders: {'x-api-key': MediaServerUrls.apiKey},
                          videoUri,
                        );
                        // }

                        init = _videoController!.initialize().then(
                          (_) {
                            widget.animatedController.duration =
                                _videoController!.value.duration;
                            if (widget.stopAnimationAndVideo) {
                              _videoController?.pause();
                              widget.animatedController.stop();
                            } else {
                              _videoController?.play();
                              widget.animatedController.forward();
                            }
                            _videoController!.addListener(() {
                              final value = _videoController!.value;
                              // If the video is playing, keep the animation running
                              if (value.isPlaying) {
                                widget.animatedController.forward();
                                return;
                              }

                              // If video is not playing, check whether it reached the end.
                              // When the video finishes, advance the animated controller to
                              // completion so the status listener will move to the next story.
                              final position = value.position;
                              final duration = value.duration;
                              final isEnded =
                                  !value.isPlaying &&
                                  (position >= duration ||
                                      duration - position <=
                                          const Duration(milliseconds: 200));
                              if (isEnded) {
                                // animate to completion quickly to trigger status listener
                                try {
                                  widget.animatedController.animateTo(
                                    1.0,
                                    duration: const Duration(milliseconds: 120),
                                  );
                                } catch (_) {
                                  // ignore if controller disposed
                                }
                                return;
                              }

                              // Otherwise, just stop the animation (paused mid-video)
                              widget.animatedController.stop();
                            });
                          },
                          onError: (e) {
                            if (kDebugMode)
                              devLog(
                                "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG$e",
                              );
                            GetIt.I<StoryBloc>().add(
                              LoadFailureEvent(
                                collectionId: widget.collectionIndex,
                              ),
                            );
                          },
                        );
                      }
                      if (widget.collectionIndex != state.currentPage) {
                        _videoController?.pause();
                        widget.animatedController.stop();
                      } else {
                        if (widget.stopAnimationAndVideo) {
                          _videoController?.pause();
                          widget.animatedController.stop();
                        } else {
                          _videoController?.play();
                          if (_videoController != null) {
                            if (_videoController!.value.isInitialized) {
                              widget.animatedController.forward();
                            }
                          }
                        }
                      }
                      return FutureBuilder(
                        future: init,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.done) {
                            Story story =
                                state
                                    .storiesCollections[widget.collectionIndex]
                                    .stories![state
                                    .currentStoryInEachCollection[widget
                                    .collectionIndex]!];
                            if (!(story.isSeen ?? false)) {
                              GetIt.I<StoryBloc>().add(
                                IncreaseViewersEvent(
                                  collectionId: state
                                      .storiesCollections[widget
                                          .collectionIndex]
                                      .toString(),
                                  storyId: story.id.toString(),
                                ),
                              );
                            }
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                FittedBox(
                                  child: SizedBox(
                                    width: _videoController!.value.size.width,
                                    height: _videoController!.value.size.height,
                                    child: VideoPlayer(_videoController!),
                                  ),
                                ),
                                state
                                        .storiesCollections[widget
                                            .collectionIndex]
                                        .stories![state
                                            .currentStoryInEachCollection[widget
                                            .collectionIndex]!]
                                        .productSlug
                                        .isNullOrEmpty
                                    ? state
                                              .storiesCollections[widget
                                                  .collectionIndex]
                                              .stories![state
                                                  .currentStoryInEachCollection[widget
                                                  .collectionIndex]!]
                                              .oneLink
                                              .isNullOrEmpty
                                          ? const SizedBox.shrink()
                                          : positioned.Positioned(
                                              bottom: 25,
                                              child: _handleWithUrlWidget(
                                                state
                                                        .storiesCollections[widget
                                                            .collectionIndex]
                                                        .stories![state
                                                            .currentStoryInEachCollection[widget
                                                            .collectionIndex]!]
                                                        .oneLink ??
                                                    "",
                                              ),
                                            )
                                    : positioned.Positioned(
                                        bottom: 25,
                                        child: _handleWithProductWidget(
                                          state
                                                  .storiesCollections[widget
                                                      .collectionIndex]
                                                  .stories![state
                                                      .currentStoryInEachCollection[widget
                                                      .collectionIndex]!]
                                                  .productId ??
                                              "",
                                          state
                                                  .storiesCollections[widget
                                                      .collectionIndex]
                                                  .stories![state
                                                      .currentStoryInEachCollection[widget
                                                      .collectionIndex]!]
                                                  .productSlug ??
                                              "",
                                        ),
                                      ),
                              ],
                            );
                          } else if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(child: TrydosLoader());
                          } else if (snapshot.hasError)
                            return Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Container(
                                color: Colors.white,
                                child: Center(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      GetIt.I<StoryBloc>().add(
                                        StorySelectedEvent(
                                          selectedStoryIndexInCollection:
                                              state
                                                  .currentStoryInEachCollection[widget
                                                  .collectionIndex]!,
                                          currentPage: -1,
                                          collectionIndex:
                                              widget.collectionIndex,
                                        ),
                                      );
                                    },
                                    child: MyTextWidget(LocaleKeys.trye.tr()),
                                  ),
                                ),
                              ),
                            );
                          return Container(
                            color: Colors.amberAccent,
                            width: 200.w,
                            height: 200.h,
                          );
                        },
                      );
                    }
                  },
                  itemCount: state
                      .storiesCollections[widget.collectionIndex]
                      .stories!
                      .length,
                ),
              ),
              positioned.Positioned(
                top: 40.h,
                left: 10.w,
                right: 10.w,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: state
                          .storiesCollections[widget.collectionIndex]
                          .stories!
                          .map(
                            (e) => AnimatedBar(
                              animController: widget.animatedController,
                              collectionIndex: widget.collectionIndex,
                              position: state
                                  .storiesCollections[widget.collectionIndex]
                                  .stories!
                                  .indexOf(e),
                            ),
                          )
                          .toList(),
                    ),
                    Align(
                      alignment: Alignment.topLeft,
                      child: Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back,
                                  size: 30.0,
                                  color: Colors.white,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              Container(
                                width: 40.w,
                                height: 40.h,
                                clipBehavior: Clip.hardEdge,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child:
                                    state
                                            .storiesCollections[widget
                                                .collectionIndex]
                                            .photoPath ==
                                        null
                                    ? NoImageWidget(
                                        height: 40.h,
                                        width: 40.w,
                                        textStyle: context
                                            .textTheme
                                            .bodyMedium
                                            ?.bq
                                            .copyWith(
                                              color: const Color(0xff6638FF),
                                              letterSpacing: 0.18,
                                              height: 1.33,
                                            ),
                                        name:
                                            state
                                                    .storiesCollections[widget
                                                        .collectionIndex]
                                                    .name ==
                                                null
                                            ? LocaleKeys.uk.tr()
                                            : HelperFunctions.getTheFirstTwoLettersOfName(
                                                state
                                                    .storiesCollections[widget
                                                        .collectionIndex]
                                                    .name!,
                                              ),
                                      )
                                    : MyCachedNetworkImage(
                                        width: 40.w,
                                        height: 40.h,
                                        imageFit: BoxFit.cover,
                                        imageUrl:
                                            ((state
                                                    .storiesCollections[widget
                                                        .collectionIndex]
                                                    .photoPath
                                                    .toString()
                                                    .contains("media_server"))
                                                ? ""
                                                : "${dotenv.env['Media_S3_Server']}") +
                                            state
                                                .storiesCollections[widget
                                                    .collectionIndex]
                                                .photoPath,
                                      ),
                              ),
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  start: 10.w,
                                ),
                                child: MyTextWidget(
                                  style: textTheme.bodyLarge?.rq.copyWith(
                                    color: Colors.white,
                                  ),
                                  state
                                              .storiesCollections[widget
                                                  .collectionIndex]
                                              .name ==
                                          null
                                      ? LocaleKeys.uk.tr()
                                      : state
                                            .storiesCollections[widget
                                                .collectionIndex]
                                            .name!,
                                ),
                              ),
                              const Spacer(),
                              state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .stories![state
                                              .currentStoryInEachCollection[widget
                                              .collectionIndex]!]
                                          .userId ==
                                      prefsRepository.myStoriesId
                                  ? const SizedBox.shrink()
                                  : !prefsRepository.isVerifiedPhone!
                                  ? const SizedBox.shrink()
                                  : Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          widget.animatedController.stop();
                                          widget.animatedController.reset();
                                          Future.delayed(
                                            const Duration(milliseconds: 600),
                                            () {
                                              _videoController?.pause();
                                              showReportStorySheet(
                                                context,
                                                state
                                                    .storiesCollections[widget
                                                        .collectionIndex]
                                                    .stories![state
                                                        .currentStoryInEachCollection[widget
                                                        .collectionIndex]!]
                                                    .id
                                                    .toString(),
                                              );
                                            },
                                          );
                                        },
                                        child: Icon(
                                          Icons.flag,
                                          size: 26.h,
                                          color: const Color.fromARGB(
                                            255,
                                            187,
                                            184,
                                            184,
                                          ),
                                        ),
                                      ),
                                    ),
                              state
                                          .storiesCollections[widget
                                              .collectionIndex]
                                          .stories![state
                                              .currentStoryInEachCollection[widget
                                              .collectionIndex]!]
                                          .userId !=
                                      prefsRepository.myStoriesId
                                  ? const SizedBox.shrink()
                                  : Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () async {
                                          if (state.deleteStoryStatus ==
                                              DeleteStoryStatus.loading) {
                                            return;
                                          }
                                          // مُعرّف الستوري يُقرأ قبل الانتظار،
                                          // فحالة البلوك قد تتغيّر أثناء فتح
                                          // النافذة.
                                          final String storyId = state
                                              .storiesCollections[widget
                                                  .collectionIndex]
                                              .stories![state
                                                  .currentStoryInEachCollection[widget
                                                  .collectionIndex]!]
                                              .id
                                              .toString();
                                          // يُوقف العدّاد والفيديو بلا `reset`
                                          // حتى يُكمل الستوري من موضعه إن ألغى
                                          // المستخدم الحذف.
                                          widget.animatedController.stop();
                                          _videoController?.pause();
                                          final bool confirmed =
                                              await showDeleteStoryConfirmDialog(
                                                context,
                                              );
                                          if (!mounted) return;
                                          if (!confirmed) {
                                            widget.animatedController.forward();
                                            _videoController?.play();
                                            return;
                                          }
                                          widget.animatedController.reset();
                                          GetIt.I<StoryBloc>().add(
                                            DeleteStoryEvent(storyId: storyId),
                                          );
                                        },
                                        child:
                                            BlocBuilder<StoryBloc, StoryState>(
                                              buildWhen: (previous, current) =>
                                                  previous.deleteStoryStatus !=
                                                  current.deleteStoryStatus,
                                              builder: (context, state) {
                                                return state.deleteStoryStatus ==
                                                        DeleteStoryStatus
                                                            .loading
                                                    ? TrydosLoader(
                                                        size: 30,
                                                        color: Colors.white,
                                                      )
                                                    : SvgPicture.asset(
                                                        AppAssets.removeIconSvg,
                                                        width: 30,
                                                      );
                                              },
                                            ),
                                      ),
                                    ),
                            ],
                          ),
                          Container(
                            width: 200.w,
                            height: 20.h,
                            child: Text(
                              "${(HelperFunctions.getZonedDateWithoutUtcForm(state.storiesCollections[widget.collectionIndex].stories![state.currentStoryInEachCollection[widget.collectionIndex]!].createdAt ?? "")).toString().split(".").first}",
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: context.textTheme.bodyMedium?.bq.copyWith(
                                fontSize: 12.sp,
                                color: Colors.blue,
                                letterSpacing: 0.18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void showReportStorySheet(BuildContext context, String storyId) {
    // `context` here is the story page context; keep a reference to it because
    // inside the bottom-sheet builder `context` refers to the sheet itself.

    // Colors from the web design (.claude/web_design/reportstory.html).
    const primary = Color(0xff5B3FE0);
    const textDark = Color(0xff3C3C3C);
    const textMuted = Color(0xff707070);
    const borderColor = Color(0xffE6E6E6);

    final reasons = <ReportReason>[
      ReportReason(
        key: "inappropriate_content",
        title: LocaleKeys.inappropriate_content.tr(),
      ),
      ReportReason(key: "harassment", title: LocaleKeys.harassment.tr()),
      ReportReason(key: "spam", title: LocaleKeys.spam.tr()),
      ReportReason(
        key: "intellectual_property",
        title: LocaleKeys.intellectual_property.tr(),
      ),
      ReportReason(key: "violence", title: LocaleKeys.violence.tr()),
      ReportReason(key: "other", title: LocaleKeys.other_gender.tr()),
    ];

    final selectedReasons = <String>{};
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            final hasOther = selectedReasons.contains("other");

            final enableButton =
                selectedReasons.isNotEmpty &&
                (!hasOther || controller.text.trim().isNotEmpty);
            final fieldBorder = OutlineInputBorder(
              borderRadius: BorderRadius.circular(15.r),
              borderSide: const BorderSide(color: borderColor),
            );
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(context).size.height,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(20.r),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A000000),
                      offset: Offset(0, 3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      /// Header
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.w,
                          vertical: 12.h,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Text(
                              LocaleKeys.report_story.tr(),
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w500,
                                color: textDark,
                              ),
                            ),
                            PositionedDirectional(
                              end: -150.w,
                              child: Material(
                                color: Colors.transparent,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.pop(context);
                                    _videoController?.play();
                                  },
                                  child: Padding(
                                    padding: EdgeInsets.all(6.r),
                                    child: Icon(
                                      Icons.close,
                                      size: 20.r,
                                      color: textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// Body
                      Flexible(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            left: 24.w,
                            right: 24.w,
                            bottom: 8.h,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                LocaleKeys.report_reason.tr(),
                                style: TextStyle(
                                  color: textMuted,
                                  fontSize: 13.sp,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              ...reasons.map((reason) {
                                final selected = selectedReasons.contains(
                                  reason.key,
                                );

                                return Padding(
                                  padding: EdgeInsets.only(bottom: 8.h),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(15.r),
                                    onTap: () {
                                      setState(() {
                                        if (selected) {
                                          selectedReasons.remove(reason.key);
                                        } else {
                                          selectedReasons.add(reason.key);
                                        }
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 150,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16.w,
                                        vertical: 12.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? primary.withValues(alpha: 0.06)
                                            : const Color(0xffF2F2F2),
                                        borderRadius: BorderRadius.circular(
                                          15.r,
                                        ),
                                        border: Border.all(
                                          color: selected
                                              ? primary
                                              : borderColor,
                                        ),
                                      ),
                                      child: Text(
                                        reason.title,
                                        textAlign: TextAlign.start,
                                        style: TextStyle(
                                          color: textDark,
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              SizedBox(height: 8.h),
                              Text(
                                LocaleKeys.details_optional.tr(),
                                style: TextStyle(
                                  color: const Color(0xff505050),
                                  fontSize: 13.sp,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              SizedBox(
                                height: 150.h,
                                child: TextField(
                                  controller: controller,
                                  maxLength: 500,
                                  maxLines: null,
                                  expands: true,
                                  textAlignVertical: TextAlignVertical.top,
                                  cursorColor: primary,
                                  style: TextStyle(
                                    color: textDark,
                                    fontSize: 14.sp,
                                  ),
                                  onChanged: (_) => setState(() {
                                    if (controller.text.isNotEmpty) {
                                      if (!selectedReasons.contains("other")) {
                                        selectedReasons.add("other");
                                      }
                                    } else {
                                      selectedReasons.remove("other");
                                    }
                                  }),
                                  decoration: InputDecoration(
                                    hintText: LocaleKeys.write_details_here
                                        .tr(),
                                    hintStyle: TextStyle(
                                      color: const Color(0xff929191),
                                      fontSize: 14.sp,
                                    ),
                                    counterText: "",
                                    isDense: true,
                                    contentPadding: EdgeInsets.all(12.r),
                                    border: fieldBorder,
                                    enabledBorder: fieldBorder,
                                    focusedBorder: fieldBorder.copyWith(
                                      borderSide: const BorderSide(
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                "${controller.text.length}/500",
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  color: const Color(0xff929191),
                                  fontSize: 11.sp,
                                ),
                              ),
                              SizedBox(height: 8.h),
                            ],
                          ),
                        ),
                      ),

                      /// Footer
                      Container(
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: borderColor)),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.w,
                          vertical: 16.h,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  _videoController?.play();
                                  Navigator.pop(context);
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: textDark,
                                  side: const BorderSide(color: borderColor),
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  minimumSize: Size.fromHeight(40.h),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  LocaleKeys.cancel.tr(),
                                  style: TextStyle(
                                    color: textDark,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: BlocConsumer<HomeBloc, HomeState>(
                                bloc: homeBloc,
                                listenWhen: (previous, current) =>
                                    previous.reportingAboutStory !=
                                    current.reportingAboutStory,
                                listener: (context, homeState) {
                                  if (homeState.reportingAboutStory ==
                                      ReportingAboutStory.success) {
                                    final storyBloc = GetIt.I<StoryBloc>();
                                    final int collectionIndex =
                                        widget.collectionIndex;
                                    final stories =
                                        storyBloc
                                            .state
                                            .storiesCollections[collectionIndex]
                                            .stories ??
                                        const [];
                                    final int currentIndex =
                                        storyBloc
                                            .state
                                            .currentStoryInEachCollection[collectionIndex] ??
                                        0;
                                    // Is there another story after the reported one
                                    // in this same collection?
                                    final bool hasNextInCollection =
                                        currentIndex < stories.length - 1;

                                    // Close the report sheet.
                                    Navigator.pop(context);
                                    // Drop the reported story from the collection.

                                    // The old video belongs to the removed story.
                                    _videoController?.dispose();
                                    _videoController = null;
                                    init = null;

                                    if (hasNextInCollection) {
                                      // After removal the next story now sits at the
                                      // same index -> (re)select it so its content
                                      // (image dimensions / video) gets loaded.
                                      storyBloc.add(
                                        StorySelectedEvent(
                                          collectionIndex: collectionIndex,
                                          selectedStoryIndexInCollection:
                                              currentIndex,
                                          currentPage: -1,
                                        ),
                                      );
                                      widget.animatedController.reset();
                                      widget.animatedController.forward();
                                    } else {
                                      // No next story in this collection -> close the
                                      // viewer (or advance to the next collection via
                                      // onReachStoryAtEdge if you prefer).
                                      Navigator.of(context).pop();
                                    }

                                    showMessage(
                                      LocaleKeys.report_sent_successfully.tr(),
                                      context: context,
                                    );
                                  } else if (homeState.reportingAboutStory ==
                                      ReportingAboutStory.failure) {
                                    showMessage(
                                      LocaleKeys.report_failed.tr(),
                                      context: context,
                                      hasError: true,
                                    );
                                  }
                                },
                                buildWhen: (previous, current) =>
                                    previous.reportingAboutStory !=
                                    current.reportingAboutStory,
                                builder: (context, homeState) {
                                  final loading =
                                      homeState.reportingAboutStory ==
                                      ReportingAboutStory.loading;

                                  return ElevatedButton(
                                    onPressed: (!enableButton || loading)
                                        ? null
                                        : () {
                                            // المستخدم موثق
                                            if (prefsRepository
                                                    .isVerifiedPhone ??
                                                false) {
                                              homeBloc.add(
                                                homeEvent.ReportAboutStoryEvent(
                                                  userId: prefsRepository
                                                      .myMarketId
                                                      .toString(),
                                                  storyId: storyId,
                                                  reasons: selectedReasons
                                                      .toList(),
                                                  notes: controller.text.trim(),
                                                ),
                                              );
                                            } else {
                                              GuestPhoneVerificationDialog.show(
                                                context,
                                                onVerified: () {
                                                  homeBloc.add(
                                                    homeEvent.ReportAboutStoryEvent(
                                                      userId: prefsRepository
                                                          .myMarketId
                                                          .toString(),
                                                      storyId: storyId,
                                                      reasons: selectedReasons
                                                          .toList(),
                                                      notes: controller.text
                                                          .trim(),
                                                    ),
                                                  );
                                                },
                                              );
                                            }
                                          },
                                    style: ElevatedButton.styleFrom(
                                      elevation: 0,
                                      backgroundColor: primary,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor: const Color(
                                        0xffD9D9DE,
                                      ),
                                      disabledForegroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(
                                        vertical: 10.h,
                                      ),
                                      minimumSize: Size.fromHeight(40.h),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      shape: const StadiumBorder(),
                                    ),
                                    child: loading
                                        ? TrydosLoader(
                                            size: 20,
                                            color: Colors.white,
                                          )
                                        : Text(
                                            LocaleKeys.send_report.tr(),
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void parseUrl(String url) {
    fromBoutiqueListing = false;
    final uri = Uri.parse(url);

    // دالة لفك التشفير المزدوج للمعاملات

    // دالة لتحويل النص المشفر إلى قائمة نصوص
    /* List<String> parseListParam(String? param) {
      final decoded = decodeParam(param);
      if (decoded == null) return [];
      try {
        final list = jsonDecode(decoded);
        if (list is List) {
          return list.map((e) => e.toString()).toList();
        } else {
          devLog('المعطى ليس قائمة JSON');
          return [];
        }
      } catch (e) {
        devLog('خطأ في تحويل JSON: $e');
        return [];
      }
    }

    //
    // استخراج وتحليل المعاملات
    final categories = parseListParam(uri.queryParameters['categories']);
    final brands = parseListParam(uri.queryParameters['brands']);
    final tagsNames = parseListParam(uri.queryParameters['tags_names']);
    final sizes = parseListParam(uri.queryParameters['sizes']);
    final colors = parseListParam(uri.queryParameters['colors']);
    final boutiques = parseListParam(uri.queryParameters['boutiques']);
    final coupon = decodeParam(uri.queryParameters['coupon']);*/
    List<String> _extractSection(Uri uri, String section) {
      final reg = RegExp('$section/([^/]+)');
      final match = reg.firstMatch(uri.path);
      if (match != null) {
        return match.group(1)!.split(',');
      }
      return [];
    }

    final boutiques = _extractSection(uri, 'boutiques');
    final sizes = _extractSection(uri, 'sizes');
    final brands = _extractSection(uri, 'brands');
    final colors = _extractSection(uri, 'colors');
    final categories = _extractSection(uri, 'categories');
    final coupon = _extractSection(uri, 'coupon');
    final tagsNames = _extractSection(uri, 'tags_names');

    devLog('boutiques: $boutiques');
    devLog('sizes: $sizes');
    devLog('brands: $brands');
    devLog('colors: $colors');
    devLog('categories: $categories');
    if (coupon.isNotEmpty) {
      prefsRepository.setOrderCoupon(coupon.first);
    }

    List<Boutique>? boutiquesFilter = [];
    boutiques.forEach(
      (element) =>
          boutiquesFilter.add(Boutique(id: 0, name: "null", slug: element)),
    );
    List<Brand>? brandFilter = [];
    brands.forEach(
      (element) => brandFilter.add(Brand(id: 0, name: "null", slug: element)),
    );
    List<filter.Category>? categoriesFilter = [];
    categories.forEach(
      (element) => categoriesFilter.add(
        filter.Category(id: 0, name: "null", slug: element),
      ),
    );

    prefsRepository.setTagsInUrlToFilter(tagsNames);
    if (boutiques.length == 1) {
      fromBoutiqueListing = true;
      BlocProvider.of<BoutiqueBloc>(context).add(
        GetFiltersForNavigatorFromLinkToListingPageEvent(
          boutiqueSlug: boutiques.first,
          filtersChoosedByUser: GetProductFiltersModel(
            filters: Filter(
              attributes: sizes.isNullOrEmpty
                  ? []
                  : [Attribute(id: 0, name: "size", options: sizes)],
              brands: brandFilter,
              categories: categoriesFilter,
              colors: colors,
            ),
          ),
        ),
      );
    } else {
      BlocProvider.of<BoutiqueBloc>(context).add(
        GetFiltersForNavigatorFromLinkToListingPageEvent(
          fromHomePageSearch: true,
          boutiqueSlug: "search",
          filtersChoosedByUser: GetProductFiltersModel(
            filters: Filter(
              attributes: sizes.isNullOrEmpty
                  ? []
                  : [Attribute(id: 0, name: "size", options: sizes)],
              brands: brandFilter,
              categories: categoriesFilter,
              boutiques: boutiquesFilter,
              colors: colors,
            ),
          ),
        ),
      );
    }
  }

  void tapOnProduct(String productId, String productSlug) async {
    BlocProvider.of<HomeBloc>(context).add(
      const homeEvent.ChangeStatusOFGetProductsDetailsToSuccessEvent(
        isStatusInitaial: true,
      ),
    );
    BlocProvider.of<HomeBloc>(
      context,
    ).add(homeEvent.GetFullProductDetailsEvent(productSlug: productSlug));

    Future.delayed(
      const Duration(milliseconds: 300),
      () => Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              ProductDetailsPageNew(
                productSlugForOpeningChatDirectly: productSlug,
                productIdForOpeningChatDirectly: productId,
              ),
        ),
      ),
    );
  }

  void tapOnUrl(String uri) async {
    try {
      if (uri.contains("trydos")) {
        if (uri.contains("products")) {
          String? uriWithFilter;
          String? colorName;
          String uriWithoutFilter = uri.split("?").toList().first;
          if (uri.split("?").toList().length > 1) {
            uriWithFilter = uri.split("?").toList()[1];
          }
          if (uriWithFilter != null) {
            colorName = uriWithFilter
                .split("&")
                .firstWhere(
                  (element) => element.contains("color"),
                  orElse: () => "",
                );
            if (colorName != "") {
              colorName = colorName.split("=").toList().last;
            }
          }
          BlocProvider.of<HomeBloc>(context).add(
            const homeEvent.ChangeStatusOFGetProductsDetailsToSuccessEvent(
              isStatusInitaial: true,
            ),
          );
          BlocProvider.of<HomeBloc>(context).add(
            homeEvent.GetFullProductDetailsEvent(
              currentColorName: colorName == "" ? null : colorName,
              productSlug: uriWithoutFilter.split("/").toList().last,
            ),
          );

          Future.delayed(
            const Duration(milliseconds: 300),
            () => Navigator.of(context).push(
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) =>
                    ProductDetailsPageNew(
                      productSlugForOpeningChatDirectly: uriWithoutFilter
                          .split("/")
                          .toList()
                          .last,
                    ),
              ),
            ),
          );
          return;
        }
        if (uri.contains("filters")) {
          BlocProvider.of<BoutiqueBloc>(context).add(
            ChangeAppliedFiltersEvent(
              boutiqueSlug: "search",
              resetAppliedFilters: true,
            ),
          );
          BlocProvider.of<BoutiqueBloc>(context).add(
            ChangeSelectedFiltersEvent(
              boutiqueSlug: "search",
              fromHomePageSearch: true,
              resetChoosedFilters: true,
              requestToUpdateFilters: false,
            ),
          );
          parseUrl(uri);

          return;
        }
      } else {
        await launchUrl(Uri.parse(uri));
      }
      // Navigator.of(context).pop();
    } catch (e) {
      devLog('story_collection.dart: ignored error', e);
    }
  }

  Widget _handleWithProductWidget(String productId, String productSlug) {
    return Material(
      color: const Color.fromRGBO(0, 0, 0, 0),
      child: Container(
        width: 150.w,
        height: 35.h,
        child: InkWell(
          onTap: () {
            _videoController?.pause();
            widget.animatedController.stop();
            tapOnProduct(productId, productSlug);
          },
          child: Center(
            child: Container(
              width: 150.w,
              height: 35.h,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15.r),
              ),
              child: Center(
                child: Text(
                  LocaleKeys.view_product.tr(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: context.textTheme.bodyMedium?.rq.copyWith(
                    color: const Color(0xff1D1D1D),
                    fontSize: 10.sp,
                    letterSpacing: 0.18,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _handleWithUrlWidget(String url) {
    return Material(
      color: const Color.fromRGBO(0, 0, 0, 0),
      child: BlocListener<BoutiqueBloc, BoutiqueState>(
        listenWhen: (previous, current) =>
            previous.getFiltersForNavigatorFromLinkToListingPageStatus !=
            current.getFiltersForNavigatorFromLinkToListingPageStatus,
        listener: (context, boutiqueState) async {
          if (boutiqueState.getFiltersForNavigatorFromLinkToListingPageStatus ==
              GetFiltersForNavigatorFromLinkToListingPageStatus.success) {
            homeBloc.add(
              const homeEvent.IsChangedVariationWhenQtyZeroEvent(
                isChangedVariationWhenQtyZero: false,
              ),
            );
            homeBloc.add(
              const homeEvent.IsChangedVariationWhenQtyZeroEvent(
                isChangedVariationWhenQtyZero: false,
              ),
            );

            boutiqueBloc.add(
              AddSizeAndColorFilterinTextToSearchEvent(
                sizeAndColorFilterinTextToSearch: const {},
              ),
            );
            appBloc.add(HideBottomNavigationBar(false));
            appBloc.add(ShowOrHideBars(true));
            appBloc.add(ChangeIndexForSearch(0));

            if (fromBoutiqueListing) {
              BlocProvider.of<BoutiqueBloc>(context).add(
                ChangeAppliedFiltersEvent(
                  boutiqueSlug:
                      boutiqueState.boutiquesToNavigatorFromLink?[0].slug ?? "",
                  filtersAppliedByUser: boutiqueState
                      .appliedFiltersByUser["link"]
                      ?.copyWith(
                        filters: boutiqueState
                            .appliedFiltersByUser["link"]
                            ?.filters
                            ?.copyWithSaveOtherField(boutiques: []),
                      ),
                ),
              );

              BlocProvider.of<BoutiqueBloc>(context).add(
                GetProductsWithFiltersEvent(
                  getWithoutFilter: true,
                  boutiqueSlug:
                      boutiqueState.boutiquesToNavigatorFromLink?[0].slug ?? "",
                  fromSearch: false,

                  offset: 1,
                ),
              );

              await Future.delayed(
                const Duration(milliseconds: 300),
                () => Navigator.of(context).push(
                  PageRouteBuilder(
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        ProductListingPage(
                          boutiqueSlug:
                              boutiqueState
                                  .boutiquesToNavigatorFromLink?[0]
                                  .slug ??
                              "",
                          banner: [
                            (boutiqueState
                                .boutiquesToNavigatorFromLink?[0]
                                .banner)!,
                          ],
                          boutiqueFirstBanner: boutiqueState
                              .boutiquesToNavigatorFromLink?[0]
                              .banner
                              ?.filePath,
                        ),
                  ),
                ),
              );
              return;
            }

            await Future.delayed(
              const Duration(milliseconds: 300),
              () => Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      ProductListingPage(
                        getProductFiltersModel:
                            boutiqueState.appliedFiltersByUser["link"],
                        fromNotificationCategory: true,
                        fromSearch: true,
                        boutiqueSlug: "search",
                      ),
                ),
              ),
            );
          }
        },
        child: BlocBuilder<BoutiqueBloc, BoutiqueState>(
          buildWhen: (previous, current) =>
              previous.getFiltersForNavigatorFromLinkToListingPageStatus !=
              current.getFiltersForNavigatorFromLinkToListingPageStatus,
          builder: (context, boutiqueState) {
            if (boutiqueState
                    .getFiltersForNavigatorFromLinkToListingPageStatus ==
                GetFiltersForNavigatorFromLinkToListingPageStatus.loading) {}
            return Container(
              width: 150.w,
              height: 35.h,
              child: InkWell(
                onTap: () {
                  devLog("FFFFFFFFFFFFFFFFFFF$url");
                  _videoController?.pause();
                  widget.animatedController.stop();
                  tapOnUrl(url);
                },
                child: Center(
                  child:
                      boutiqueState
                              .getFiltersForNavigatorFromLinkToListingPageStatus ==
                          GetFiltersForNavigatorFromLinkToListingPageStatus
                              .loading
                      ? Container(
                          height: 30.h,
                          width: 30.w,
                          color: Colors.white,
                          child: TrydosLoader(size: 28, color: Colors.black),
                        )
                      : Container(
                          width: 150.w,
                          height: 35.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15.r),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.link_off_outlined,
                                  size: 16.sp,
                                  color: const Color(0xff1D1D1D),
                                ),
                                SizedBox(width: 3.w),
                                Text(
                                  LocaleKeys.press_here_for_more.tr(),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  style: context.textTheme.bodyMedium?.rq
                                      .copyWith(
                                        color: const Color(0xff1D1D1D),
                                        fontSize: 10.sp,
                                        letterSpacing: 0.18,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HeroAnimationAsset {
  static Tween<Rect?> customTweenRect(Rect? begin, Rect? end) =>
      CustomRectTween(end: end, begin: begin);
}

//////////////////////////////////////////////////////////////////////////////

class CustomRectTween extends RectTween {
  CustomRectTween({Rect? begin, Rect? end}) : super(begin: begin, end: end);

  @override
  Rect lerp(double t) {
    final elasticCurveValue = Curves.fastEaseInToSlowEaseOut.transform(t);
    return Rect.fromLTRB(
      lerpDouble(begin!.left, end!.left, elasticCurveValue)!,
      lerpDouble(begin!.top, end!.top, elasticCurveValue)!,
      lerpDouble(begin!.right, end!.right, elasticCurveValue)!,
      lerpDouble(begin!.bottom, end!.bottom, elasticCurveValue)!,
    );
  }
}

class ReportReason {
  final String key;
  final String title;

  const ReportReason({required this.key, required this.title});
}
