import 'package:flutter/foundation.dart' hide Category;
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:get_it/get_it.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:stream_transform/stream_transform.dart';
import 'package:trydos/common/helper/show_message.dart';

import 'package:trydos/features/app/blocs/pre_caching_image_bloc/pre_caching_image_bloc.dart';
import 'package:trydos/features/app/my_cached_network_image.dart';

import 'package:trydos/features/authentication/presentation/manager/auth_bloc.dart';

import 'package:trydos/features/home/data/models/get_home_boutiqes_model.dart';
import 'package:trydos/features/home/data/models/main_categories_response_model.dart';
import 'package:trydos/features/home/data/parsers/heavy_response_parsers.dart';

import 'package:trydos/features/home/domain/use_cases/get_home_boutiqes_usecase.dart';
import 'package:trydos/features/home/domain/use_cases/get_main_categories_usecase.dart';
import 'package:trydos/features/home/domain/use_cases/search_by_images_usecase.dart';
import 'package:trydos/features/home/presentation/manager/BoutiqueBloc/boutique_bloc.dart';
import 'package:trydos/features/home/presentation/manager/BoutiqueBloc/boutique_event.dart';

import 'package:trydos/features/home/presentation/manager/categoryBloc/category_event.dart';
import 'package:trydos/features/home/presentation/manager/categoryBloc/category_state.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_bloc.dart';
import 'package:trydos/features/home/presentation/manager/homeBloc/home_event.dart';

import '../../../../../core/data/model/pagination_model.dart';
import '../../../../../core/domin/repositories/prefs_repository.dart';
import '../../../../../main.dart';
import '../../../../../core/error/error_manager.dart';

import '../../../../chat/presentation/manager/chat_bloc.dart';
import '../../../../chat/presentation/manager/chat_event.dart';
import 'package:trydos/common/helper/dev_log.dart';
import 'package:trydos/common/constant/design/image_fetch_size.dart';

const throttleDuration = Duration(minutes: 2);

EventTransformer<E> throttleDroppable<E>(Duration duration) {
  return (events, mapper) {
    return droppable<E>().call(events.throttle(duration), mapper);
  };
}

@LazySingleton()
class CategoryBloc extends Bloc<CategoryEvent, CategoryState> {
  CategoryBloc(
    this.searchByImageFromGeminiUseCase,
    this.getMainCategoriesUseCase,
    this.getHomeBoutiqesUseCase,
  ) : super(const CategoryState()) {
    on<CategoryEvent>((event, emit) {});
    on<GetHomeBoutiqesEvent>(_onGetHomeBoutiquesEvent);
    on<ReplyFromGeminiEvent>(_onReplyFromGeminiEvent);
    on<ChangeCurrentIndexForMainCategoryEvent>(
      _onChangeCurrentIndexForMainCategoryEvent,
    );

    on<GetMainCategoriesEvent>(_onGetMainCategoriesEvent);
  }
  final PrefsRepository prefsRepository = GetIt.I<PrefsRepository>();
  final GetMainCategoriesUseCase getMainCategoriesUseCase;

  final GetHomeBoutiqesUseCase getHomeBoutiqesUseCase;
  final SearchByImageFromGeminiUseCase searchByImageFromGeminiUseCase;

  FutureOr<void> _onGetHomeBoutiquesEvent(
    GetHomeBoutiqesEvent event,
    Emitter<CategoryState> emit,
  ) async {
    devLog(event.categorySlug);
    Map<String, PaginationModel<HomeBoutiques>>
    getHomeBoutiquesPaginationObjectByMainCategory = !event.getWithPagination
        ? {}
        : Map.of(state.getHomeBoutiquesPaginationObjectByMainCategory);

    if (event.getWithPrefetchToStoreInMemory) {
      if ((prefsRepository
                  .getPrefechOfBoutiquesForEachMainCategoryInHomePage(
                    event.categorySlug,
                  )
                  ?.length ??
              0) >
          10) {
        return;
      }
    }
    if (!event.getWithPrefetchToStoreInMemory) {
      if (!event.getWithPagination) {
        getHomeBoutiquesPaginationObjectByMainCategory = {};
        GetHomeBoutiquesModel getHomeBoutiquesModel = GetHomeBoutiquesModel();
        try {
          final responseFromSharedPrefrence = jsonDecode(
            prefsRepository.getPrefechOfBoutiquesForEachMainCategoryInHomePage(
                  event.categorySlug,
                ) ??
                "{}",
          );
          getHomeBoutiquesModel = responseFromSharedPrefrence == {}
              ? GetHomeBoutiquesModel()
              : GetHomeBoutiquesModel.fromJson(responseFromSharedPrefrence);
        } catch (e) {
          devLog('category_bloc.dart: ignored error', e);
        }
        getHomeBoutiquesPaginationObjectByMainCategory.addAll({
          event.categorySlug: PaginationModel<HomeBoutiques>(
            hasReachedMax:
                (getHomeBoutiquesModel.data?.boutiques?.length ?? 0) < 10,
            items: getHomeBoutiquesModel.data?.boutiques ?? [],
            offset: getHomeBoutiquesModel.data?.offset,
            page: 1,
            paginationStatus: PaginationStatus.loading,
          ),
        });
      }

      if (getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug] ==
          null) {
        getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug] =
            const PaginationModel<HomeBoutiques>.init();
      }

      if (event.getWithPagination &&
          (getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug]!
                  .hasReachedMax ||
              getHomeBoutiquesPaginationObjectByMainCategory[event
                          .categorySlug]!
                      .paginationStatus ==
                  PaginationStatus.loading) &&
          !event.forRefresh) {
        return;
      }
      getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug] =
          getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug]!
              .copyWith(paginationStatus: PaginationStatus.loading);

      Map<String, bool> boutiquesForEveryMainCategoryThatDidPrefetch = Map.of(
        state.boutiquesForEveryMainCategoryThatDidPrefetch,
      );
      if (!event.getWithOutPrefetchForEachBoutiques) {
        if (boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] ==
            null) {
          boutiquesForEveryMainCategoryThatDidPrefetch.addAll({
            event.categorySlug: false,
          });
        }
        if (boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] ==
                true &&
            event.offset == '1' &&
            !event.forRefresh) {
          return;
        }
        boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] = true;
      }
      emit(
        state.copyWith(
          boutiquesForEveryMainCategoryThatDidPrefetch: Map.of(
            boutiquesForEveryMainCategoryThatDidPrefetch,
          ),
          getHomeBoutiquesPaginationObjectByMainCategory:
              getHomeBoutiquesPaginationObjectByMainCategory,
        ),
      );
    } else {
      Map<String, bool> boutiquesForEveryMainCategoryThatDidPrefetch = Map.of(
        state.boutiquesForEveryMainCategoryThatDidPrefetch,
      );
      if (!event.getWithOutPrefetchForEachBoutiques) {
        if (boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] ==
            null) {
          boutiquesForEveryMainCategoryThatDidPrefetch.addAll({
            event.categorySlug: false,
          });
        }
        if (boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] ==
                true &&
            event.offset == '1' &&
            !event.forRefresh) {
          return;
        }
        boutiquesForEveryMainCategoryThatDidPrefetch[event.categorySlug] = true;
      }
      emit(
        state.copyWith(
          boutiquesForEveryMainCategoryThatDidPrefetch: Map.of(
            boutiquesForEveryMainCategoryThatDidPrefetch,
          ),
        ),
      );
    }
    /*if (event.withSemaphore ?? false) {
      await prefechMainCategory.acquire();
    }*/
    final response = await getHomeBoutiqesUseCase(
      GetHomeBoutiqesParams(
        page: event.getWithPagination
            ? (getHomeBoutiquesPaginationObjectByMainCategory[event
                          .categorySlug]
                      ?.page ??
                  1)
            : 1,
        offset: event.offset == '1' ? null : event.offset,
        categorySlug: event.categorySlug == "Empty" ? null : event.categorySlug,
      ),
    );

    response.fold(
      (l) {
        if (!event.getWithPrefetchToStoreInMemory) {
          Map<String, PaginationModel<HomeBoutiques>>
          getHomeBoutiquesPaginationObjectByMainCategory = Map.of(
            state.getHomeBoutiquesPaginationObjectByMainCategory,
          );

          if (ErrorManager.shouldRetry('GetHomeBoutiqesEvent', l.statusCode)) {
            ErrorManager.incrementRetry('GetHomeBoutiqesEvent');
            add(
              GetHomeBoutiqesEvent(
                getWithPrefetchToStoreInMemory:
                    event.getWithPrefetchToStoreInMemory,
                getWithOutPrefetchForEachBoutiques:
                    event.getWithOutPrefetchForEachBoutiques,
                offset: event.offset,

                categorySlug: event.categorySlug,
                getWithPagination: event.getWithPagination,
              ),
            );
            return; // لا تحدث الحالة
          }

          emit(
            state.copyWith(
              getHomeBoutiquesPaginationObjectByMainCategory:
                  getHomeBoutiquesPaginationObjectByMainCategory.map((
                    key,
                    value,
                  ) {
                    if (key == event.categorySlug)
                      return MapEntry(
                        key,
                        value.copyWith(
                          paginationStatus: PaginationStatus.failure,
                        ),
                      );
                    return MapEntry(key, value);
                  }),
            ),
          );
        }
      },
      (r) {
        r.data?.boutiques?.forEach((element) {
          // `?.` only guards a null list, and a missing `banners` parses to an
          // empty one — `[].first` threw and took the whole tab's answer with
          // it, including the boutiques that did have a banner. Nothing to warm
          // is a normal card, not a failure.
          if (element.banners?.isEmpty ?? true) return;
          String url = addSuitableWidthAndHeightToImage(
            imageUrl: element.banners!.first.filePath ?? "",
            fromBoutique: true,

            width: 1.sw,
            // the width of the image in the ui
            height: ImageFetch.boutiqueBannerH.h,
          );

          prefetchImages(url, "home_page_boutique_card", 0);
        });
        if (!event.getWithPagination) {
          encodeBoutiquesPrefetchInBackground(r).then(
            (encoded) => prefsRepository
                .setPrefechOfBoutiquesForEachMainCategoryInHomePage(
                  event.categorySlug,
                  encoded,
                ),
          );
        }

        if (!event.getWithPrefetchToStoreInMemory) {
          ErrorManager.resetRetry('GetHomeBoutiqesEvent');

          getHomeBoutiquesPaginationObjectByMainCategory = Map.of(
            state.getHomeBoutiquesPaginationObjectByMainCategory,
          );

          List<HomeBoutiques> boutiques = List.of(
            getHomeBoutiquesPaginationObjectByMainCategory[event.categorySlug]!
                .items,
          );

          emit(
            state.copyWith(
              getHomeBoutiquesPaginationObjectByMainCategory:
                  getHomeBoutiquesPaginationObjectByMainCategory.map((
                    key,
                    value,
                  ) {
                    if (key == event.categorySlug) {
                      return MapEntry(
                        key,
                        value.copyWith(
                          hasReachedMax:
                              (r.data!.boutiques?.length ?? kPageSize) <
                                  kPageSize ||
                              r.data?.offset == null ||
                              r.data?.offset == "null",
                          paginationStatus: PaginationStatus.success,
                          page: event.getWithPagination
                              ? getHomeBoutiquesPaginationObjectByMainCategory[event
                                            .categorySlug]!
                                        .page +
                                    1
                              : 2,
                          offset: r.data?.offset,
                          items: !event.getWithPagination
                              ? [...r.data!.boutiques ?? []]
                              : [...boutiques, ...r.data!.boutiques ?? []],
                        ),
                      );
                    } else {
                      return MapEntry(key, value);
                    }
                  }),
            ),
          );

          if (!event.getWithPagination &&
              event.getWithOutPrefetchForEachBoutiques) {
            prefetchBoutiques(event.categorySlug, 0);
          }
        }
      },
    );
  }

  prefetchImages(String url, String type, int priority) async {
    devLog("CCCCCCCCCCCCCCCCCCCCCCC");
    List<String> urlHasPredeched =
        prefsRepository.getImageUrlHasPrefeched ?? [];
    if (urlHasPredeched.contains(url) || url == "") {
      return;
    }
    GetIt.I<PreCachingImageBloc>().add(
      CacheImageEvent(imageUrl: url, type: type, priority: priority),
    );
  }

  prefetchBoutiques(String currentSlug, int boutiqueItemsCountWithScroll) {
    int boutiqueItemsCount =
        state
            .getHomeBoutiquesPaginationObjectByMainCategory[currentSlug]
            ?.items
            .length ??
        -1;

    int itemsToPrefetch = min(10, boutiqueItemsCount);

    debugPrint(
      '///////// Boutique items To Prefetch : $itemsToPrefetch /////////',
    );
    try {
      for (int i = 0; i < itemsToPrefetch; i++) {
        String slug = state
            .getHomeBoutiquesPaginationObjectByMainCategory[currentSlug]!
            .items[i]
            .slug
            .toString();
        List<String> categorySlugs = [];
        // state.getHomeBoutiquesPaginationObjectByMainCategory[currentSlug]!
        //     .items[i].childCategoriesForProductIds
        //     ?.forEach(
        //   (element) {
        //     categorySlugs.add(element.categorySlug ?? "");
        //   },
        // );

        GetIt.I<BoutiqueBloc>().add(
          GetProductWithFiltersWithoutCancelingPreviousEvents(
            categorySlugs: categorySlugs,
            cashedOrginalBoutique: true,
            boutiqueSlug: slug,
          ),
        );
      }
    } catch (e, st) {
      devLog(e);
      devLog(st);
    }
  }

  FutureOr<void> _onReplyFromGeminiEvent(
    ReplyFromGeminiEvent event,
    Emitter<CategoryState> emit,
  ) async {
    emit(
      state.copyWith(
        theReplyFromGemini: "",
        sendRequestToGeminiStatus: SendRequestToGeminiStatus.loading,
        fromSearchForSearchWithGemini: event.fromSearch,
      ),
    );
    if (kDebugMode)
      devLog(
        "###########################################################*****${state.sendRequestToGeminiStatus}",
      );

    await Future.delayed(const Duration(milliseconds: 300));
    if (event.resetTheReply) {
      emit(
        state.copyWith(
          theReplyFromGemini: "",
          sendRequestToGeminiStatus: SendRequestToGeminiStatus.success,
          fromSearchForSearchWithGemini: event.fromSearch,
        ),
      );
      return;
    }

    final response = await searchByImageFromGeminiUseCase(
      SearchByImagesParams(image: event.image!),
    );

    response.fold(
      (l) {
        showMessage(l.message, hasError: true);
        // فقط بعد انتهاء المحاولات
        emit(
          state.copyWith(
            theReplyFromGemini: "",
            sendRequestToGeminiStatus: SendRequestToGeminiStatus.failure,
          ),
        );
        if (kDebugMode)
          devLog(
            "###########################################################${state.sendRequestToGeminiStatus}",
          );
      },
      (r) async {
        emit(
          state.copyWith(
            sendRequestToGeminiStatus: SendRequestToGeminiStatus.success,
            theReplyFromGemini: !event.resetTheReply ? r.response : "",
            fromSearchForSearchWithGemini: event.fromSearch,
          ),
        );
      },
    );
  }

  FutureOr<void> _onGetMainCategoriesEvent(
    GetMainCategoriesEvent event,
    Emitter<CategoryState> emit,
  ) async {
    MainCategoriesResponseModel? mainCategoriesResponseModel;

    try {
      final responseFromSharedPrefrence = jsonDecode(
        prefsRepository.getPrefechOfMainCategoryInHomePage() ?? "{}",
      );

      mainCategoriesResponseModel = responseFromSharedPrefrence == {}
          ? MainCategoriesResponseModel()
          : MainCategoriesResponseModel.fromJson(responseFromSharedPrefrence);
    } catch (e) {
      devLog('category_bloc.dart: ignored error', e);
    }

    emit(
      state.copyWith(
        mainCategoriesResponseModel: mainCategoriesResponseModel,
        getMainCategoriesStatus: GetMainCategoriesStatus.loading,
      ),
    );
    add(
      GetHomeBoutiqesEvent(
        getWithPrefetchToStoreInMemory: false,
        getWithOutPrefetchForEachBoutiques: true,

        categorySlug: 'Empty',
        offset: "1",
      ),
    );
    /* Future.delayed(
      Duration(seconds: 50),
      () {
        if (state.getMainCategoriesStatus == GetMainCategoriesStatus.loading) {
          emit(state.copyWith(moveUrlFromElasticToMarketServer: true));

          add(GetMainCategoriesEvent(getWithPrefech: event.getWithPrefech));
        }
      },
    );
*/
    final response = await getMainCategoriesUseCase(GetMainCategoryParams());

    response.fold(
      (l) {
        if (ErrorManager.shouldRetry('GetMainCategoriesEvent', l.statusCode)) {
          ErrorManager.incrementRetry('GetMainCategoriesEvent');
          add(const GetMainCategoriesEvent());
          return; // لا تحدث الحالة
        }
        requestAPIAfterHome();
        // فقط بعد انتهاء المحاولات
        emit(
          state.copyWith(
            getMainCategoriesStatus: GetMainCategoriesStatus.failure,
          ),
        );
      },
      (r) async {
        encodeMainCategoriesPrefetchInBackground(r).then(
          (encoded) =>
              prefsRepository.setPrefechOfMainCategoryInHomePage(encoded),
        );

        requestAPIAfterHome();

        apisMustNotToRequest.add('GetMainCategoriesEvent');
        ErrorManager.resetRetry('GetMainCategoriesEvent');

        emit(
          state.copyWith(
            mainCategoriesResponseModel: r,
            getMainCategoriesStatus: GetMainCategoriesStatus.success,
          ),
        );
        List<String> categorySlugs = [];
        for (var i = 0; i < r.data!.mainCategories!.length; i++) {
          categorySlugs.add(r.data!.mainCategories![i].slug ?? "");
        }
        /* if (event.getWithPrefech) {
          Future.delayed(const Duration(seconds: 10), () {
            for (
              var i = 0;
              i < min(categorySlugs.length, (1.sw - 55) ~/ 40);
              i++
            ) {
              if (state
                      .boutiquesForEveryMainCategoryThatDidPrefetch[categorySlugs[i]] !=
                  true) {
                add(
                  GetHomeBoutiqesEvent(
                    withSemaphore: true,
                    getWithPrefetchToStoreInMemory: true,
                    context: event.context ?? navigatorKey.currentContext!,
                    categorySlug: categorySlugs[i],
                    offset: "1",
                  ),
                );
              }
            }
          });
        }*/
      },
    );
  }

  FutureOr<void> _onChangeCurrentIndexForMainCategoryEvent(
    ChangeCurrentIndexForMainCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    emit(state.copyWith(currentIndexForMainCategory: event.index));
  }

  void requestAPIAfterHome() {
    if (prefsRepository.marketToken != null &&
        prefsRepository.marketToken != "") {
      Future.delayed(
        const Duration(seconds: 3),
        () => GetIt.I<AuthBloc>().add(GetCustomerInfoEvent()),
      );
    }
    GetIt.I<HomeBloc>().add(const GetStartingSettingsEvent());
    GetIt.I<HomeBloc>().add(GetCurrencyForCountryEvent());
    // عملات المحفظة (سيرفر RDB) كانت تُطلب مع كل إقلاع. أُلغي الطلب.
    // GetIt.I<HomeBloc>().add(GetCurrenciesForWalletEvent());
    if (GetIt.I<ChatBloc>().state.firstRequestForGetChats) {
      if (prefsRepository.chatToken != null) {
        GetIt.I<ChatBloc>().add(const GetChatsEvent(limit: 10));
      }
    }
  }
}
